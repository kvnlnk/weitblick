import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/desktop_break_presenter.dart';
import 'package:weitblick_desktop/src/app/tray_view.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';

/// Wires the break engine, storage and platform glue of the desktop app and
/// decides what the single window shows.
///
/// All platform access goes through the ports in `ports.dart`, so tests run it
/// with fakes and a `FakeClock`.
final class DesktopController extends ChangeNotifier {
  /// Creates the controller; call [start] before use.
  new({
    required this._source,
    required this._settingsRepository,
    required this._stats,
    required this._picker,
    required Clock clock,
    required this._ticker,
    required this._tray,
    required this._window,
    required this._autostart,
    required this._runner,
    required this.l10n,
    this.diagnostics,
    this.version = '',
    this._deviceId = 'desktop',
    this._platformBrightness = Brightness.light,
    this._onQuit,
  }) : _clock = clock,
       _today = DayStats(day: _dayOf(clock.now()));

  /// Length of "Erinnerungen 1 Stunde aus".
  static const pauseLength = Duration(hours: 1);

  /// A click on the tray icon this soon after the popover lost the focus is
  /// the click that took the focus: it closes the popover.
  static const trayClickGrace = Duration(milliseconds: 500);

  final ActivitySource _source;
  final SettingsRepository _settingsRepository;
  final StatsRepository _stats;
  final OwlAnimationPicker _picker;
  final Clock _clock;
  final Ticker _ticker;
  final TrayPort _tray;
  final WindowPort _window;
  final AutostartPort _autostart;
  final RunnerPort _runner;
  final String _deviceId;
  final Future<void> Function()? _onQuit;

  /// German texts for the tray (the widgets read theirs from the context).
  final AppLocalizations l10n;

  /// Which idle and lock backends are in use (for "Über Weitblick").
  final ActivityDiagnostics Function()? diagnostics;

  /// App version (for "Über Weitblick").
  final String version;

  /// The break card state; the card's buttons report to it.
  final DesktopBreakPresenter presenter = DesktopBreakPresenter();

  final List<StreamSubscription<Object?>> _subscriptions = [];
  BreakEngine? _engine;
  late WeitblickSettings _settings;
  WindowMode _mode = WindowMode.hidden;
  PanelEdge _panelEdge = PanelEdge.top;
  DayStats _today;
  Brightness _platformBrightness;
  TrayView? _trayView;
  _MenuVariant? _menuVariant;
  bool _hadCard = false;
  DateTime? _popoverLostFocusAt;
  bool _disposed = false;

  /// What the window shows.
  WindowMode get mode => _mode;

  /// The panel edge the popover is attached to.
  PanelEdge get panelEdge => _panelEdge;

  /// The current engine state.
  EngineState get state => _engine!.current;

  /// The current settings.
  WeitblickSettings get settings => _settings;

  /// Today's statistics.
  DayStats get today => _today;

  /// The current time.
  DateTime now() => _clock.now();

  /// The system brightness; picks the tray icon set.
  Brightness get platformBrightness => _platformBrightness;

  set platformBrightness(Brightness value) {
    if (value == _platformBrightness) return;
    _platformBrightness = value;
    unawaited(_updateTray());
  }

  /// Loads the settings, starts the engine and the activity source, and sets
  /// up the tray icon.
  Future<void> start() async {
    _settings = (await _settingsRepository.load()).clamped();
    final engine = DefaultBreakEngine(
      source: _source,
      presenter: presenter,
      picker: _picker,
      stats: _stats,
      settings: _settings,
      clock: _clock,
      ticker: _ticker,
      deviceId: _deviceId,
      settingsChanges: _settingsRepository.watch(),
    );
    _engine = engine;
    _subscriptions
      ..add(engine.states.listen(_onState))
      ..add(engine.records.listen((_) => unawaited(refreshToday())))
      ..add(_settingsRepository.watch().listen(_onSettings))
      ..add(_runner.events.listen(_onRunnerEvent))
      ..add(_tray.clicks.listen((_) => _onTrayClick()));
    presenter.card.addListener(_onCard);
    await _source.start();
    await _syncAutostart();
    await _updateTray();
    await refreshToday();
    // Without a tray (GNOME without the AppIndicator extension) the popover is
    // the only way in, so show it once.
    if (!_tray.isSupported) await openPopover();
  }

  void _onState(EngineState state) {
    unawaited(_updateTray());
    notifyListeners();
  }

  void _onSettings(WeitblickSettings settings) {
    final autostartChanged = settings.launchAtStartup != _settings.launchAtStartup;
    _settings = settings.clamped();
    if (autostartChanged) unawaited(_syncAutostart());
    notifyListeners();
  }

  void _onRunnerEvent(RunnerEvent event) {
    switch (event) {
      case RunnerEvent.activated:
        unawaited(openPopover());
      case RunnerEvent.focusLost:
        if (_mode == WindowMode.popover) {
          _popoverLostFocusAt = _clock.now();
          unawaited(closeWindow());
        }
      case RunnerEvent.closeRequested:
        // The runner already hid the window.
        _mode = WindowMode.hidden;
        notifyListeners();
        if (presenter.card.value != null) unawaited(_show(WindowMode.card));
      case RunnerEvent.quitRequested:
        unawaited(quit());
    }
  }

  /// Opens the popover, or closes it if it is (or was until this click) open.
  void _onTrayClick() {
    final lostFocusAt = _popoverLostFocusAt;
    _popoverLostFocusAt = null;
    if (_mode == WindowMode.popover) {
      unawaited(closeWindow());
    } else if (lostFocusAt == null || _clock.now().difference(lostFocusAt) > trayClickGrace) {
      unawaited(openPopover());
    }
  }

  void _onCard() {
    final card = presenter.card.value;
    final isNew = card != null && !_hadCard;
    _hadCard = card != null;
    if (isNew) {
      if (_settings.sound) unawaited(_runner.beep());
      unawaited(_show(WindowMode.card));
    } else if (card == null && _mode == WindowMode.card) {
      unawaited(_hide());
    }
    notifyListeners();
  }

  /// Shows the popover (D2) next to the tray.
  Future<void> openPopover() async {
    unawaited(refreshToday());
    await _show(WindowMode.popover);
  }

  /// Shows the settings (D4).
  Future<void> openSettings() => _show(WindowMode.settings);

  /// Closes the popover or the settings; a running break card comes back.
  Future<void> closeWindow() async {
    if (presenter.card.value != null) {
      await _show(WindowMode.card);
    } else {
      await _hide();
    }
  }

  Future<void> _show(WindowMode mode) async {
    if (_disposed) return;
    _mode = mode;
    notifyListeners();
    final edge = await _window.show(
      mode,
      title: mode == WindowMode.settings ? l10n.settingsTitle : l10n.appTitle,
    );
    if (_disposed || _mode != mode) return;
    if (edge != _panelEdge) {
      _panelEdge = edge;
      notifyListeners();
    }
  }

  /// The popover or card content of [mode] was laid out at [size]; the
  /// window follows it (larger system text, card done, paused popover).
  void contentSized(WindowMode mode, Size size) {
    if (_disposed) return;
    unawaited(_window.fitContent(mode, size));
  }

  Future<void> _hide() async {
    if (_disposed) return;
    _mode = WindowMode.hidden;
    notifyListeners();
    await _window.hide();
  }

  /// Starts a break now.
  void startBreakNow() => _engine?.startBreakNow();

  /// Switches the reminders off for an hour (the engine pauses counting).
  void pauseOneHour() => _engine?.pauseFor(pauseLength);

  /// Switches the reminders off until 04:00 tomorrow.
  void pauseUntilTomorrow() => _engine?.pauseUntilTomorrow();

  /// Switches the reminders back on.
  void resume() => _engine?.resume();

  /// Skips the running break (the card's "Überspringen").
  void skip() => presenter.skip();

  /// Postpones the running break by 5 minutes (the card's "In 5 Min. erinnern").
  void snooze() => presenter.snooze();

  /// Stores [settings]; the engine and the UI pick them up via `watch()`.
  Future<void> updateSettings(WeitblickSettings settings) =>
      _settingsRepository.save(settings.clamped());

  /// Reloads today's statistics.
  Future<void> refreshToday() async {
    final day = _dayOf(_clock.now());
    final days = await _stats.range(day, day);
    if (_disposed || days.isEmpty) return;
    _today = days.single;
    notifyListeners();
  }

  /// Stops everything and quits the app.
  Future<void> quit() async {
    await shutdown();
    await _onQuit?.call();
  }

  /// Stops the engine and the activity source and removes the tray icon.
  Future<void> shutdown() async {
    if (_disposed) return;
    _disposed = true;
    presenter.card.removeListener(_onCard);
    _engine?.dispose();
    for (final s in _subscriptions) {
      await s.cancel();
    }
    await _source.stop();
    await _tray.dispose();
    await presenter.dispose();
  }

  @override
  void dispose() {
    unawaited(shutdown());
    super.dispose();
  }

  Future<void> _syncAutostart() async {
    final wanted = _settings.launchAtStartup;
    if (await _autostart.isEnabled() != wanted) await _autostart.setEnabled(enabled: wanted);
  }

  Future<void> _updateTray() async {
    final engine = _engine;
    if (engine == null || _disposed) return;
    final state = engine.current;
    final view = TrayView.of(
      state,
      brightness: _tray.panelBrightness ?? _platformBrightness,
      l10n: l10n,
      iconSize: _tray.iconSize,
    );
    if (view != _trayView) {
      _trayView = view;
      await _tray.update(iconAsset: view.iconAsset, tooltip: view.tooltip);
    }
    final variant = switch (state.phase) {
      EnginePhase.inBreak => _MenuVariant.inBreak,
      EnginePhase.paused => _MenuVariant.paused,
      EnginePhase.focusing || EnginePhase.resting || EnginePhase.quietHours => _MenuVariant.focus,
    };
    if (variant != _menuVariant) {
      _menuVariant = variant;
      await _tray.setMenu(_menu(variant));
    }
  }

  /// The context menu. During a break it carries the card's actions, because
  /// the card never takes the keyboard focus: the menu is the way to skip or
  /// snooze without the mouse.
  List<TrayMenuEntry> _menu(_MenuVariant variant) => [
    TrayMenuEntry(l10n.trayOpen, () => unawaited(openPopover())),
    const TrayMenuEntry.separator(),
    ...switch (variant) {
      _MenuVariant.focus => [TrayMenuEntry(l10n.trayBreakNow, startBreakNow)],
      _MenuVariant.inBreak => [TrayMenuEntry(l10n.skip, skip), TrayMenuEntry(l10n.snooze, snooze)],
      _MenuVariant.paused => [TrayMenuEntry(l10n.trayResume, resume)],
    },
    TrayMenuEntry(l10n.trayOffHour, pauseOneHour),
    TrayMenuEntry(l10n.trayOffTomorrow, pauseUntilTomorrow),
    const TrayMenuEntry.separator(),
    TrayMenuEntry(l10n.traySettings, () => unawaited(openSettings())),
    TrayMenuEntry(l10n.trayQuit, () => unawaited(quit())),
  ];

  static DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);
}

/// Which actions the tray menu offers.
enum _MenuVariant { focus, inBreak, paused }
