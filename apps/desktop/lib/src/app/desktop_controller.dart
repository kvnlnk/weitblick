import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/desktop_break_presenter.dart';
import 'package:weitblick_desktop/src/app/pause_store.dart';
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
    required this._systemLocales,
    this.diagnostics,
    this.version = '',
    this._deviceId = 'desktop',
    this._platformBrightness = Brightness.light,
    this._pauseStore,
    this._drainStats,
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
  final PauseStore? _pauseStore;

  /// Completes once every queued statistics write is on disk.
  final Future<void> Function()? _drainStats;
  final Future<void> Function()? _onQuit;

  /// Settings and pause writes that [shutdown] waits for.
  final Set<Future<void>> _writes = {};
  Future<void>? _shutdown;
  DateTime? _storedPause;

  List<Locale> _systemLocales;
  late Locale _locale;
  late AppLocalizations _l10n;
  bool _finishingWelcome = false;
  bool _saveFailed = false;
  bool _trayFailed = false;
  bool _openingPopover = false;

  /// Whether the initial preferences are being applied.
  bool get finishingWelcome => _finishingWelcome;

  /// A failed first write leaves the draft intact for another attempt.
  bool get welcomeSaveFailed => _saveFailed;

  /// The same resolved language drives the native tray and Flutter widgets.
  Locale get locale => _locale;

  /// Whether to direct the user to the tray or to a second launch.
  bool get traySupported => !_trayFailed && _tray.isSupported;

  /// Called when Flutter reports a new ordered list of preferred languages.
  void updateSystemLocales(List<Locale> locales) {
    _systemLocales = locales;
    if (_syncLanguage()) notifyListeners();
  }

  Locale _resolveLanguage() {
    switch (_settings.language) {
      case LanguagePreference.de:
        return const Locale('de');
      case LanguagePreference.en:
        return const Locale('en');
      case LanguagePreference.system:
        for (final preferred in _systemLocales) {
          if (AppLocalizations.delegate.isSupported(preferred)) {
            return Locale(preferred.languageCode);
          }
        }
        return const Locale('en');
    }
  }

  bool _syncLanguage() {
    final next = _resolveLanguage();
    if (next == _locale) return false;
    _locale = next;
    _l10n = lookupAppLocalizations(next);
    if (_mode.framed) _window.updateTitle(_title);
    _menuVariant = null;
    unawaited(_updateTray());
    return true;
  }

  String get _title => switch (_mode) {
    WindowMode.welcome => _l10n.welcomeTitle,
    WindowMode.settings => _l10n.settingsTitle,
    _ => _l10n.appTitle,
  };

  /// Which idle, lock and fullscreen backends are in use (for "Über Weitblick").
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
  bool _hadRunningCard = false;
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

  /// Load preferences before deciding whether to show setup or start reminders.
  Future<void> start() async {
    _settings = (await _settingsRepository.load()).clamped();
    _locale = _resolveLanguage();
    _l10n = lookupAppLocalizations(_locale);
    _subscriptions.add(_runner.events.listen(_onRunnerEvent));
    if (!_settings.onboardingCompleted) {
      await _show(WindowMode.welcome);
      return;
    }
    await _startReminders();
    if (!traySupported) await openPopover();
  }

  /// Preview the language immediately. Autostart and storage wait for confirmation.
  void editWelcome(WeitblickSettings draft) {
    if (_mode != WindowMode.welcome || _finishingWelcome) return;
    _settings = draft.clamped();
    _syncLanguage();
    notifyListeners();
  }

  /// Confirm both choices together, then optionally start the first real break.
  Future<void> finishWelcome({bool tryBreak = false}) async {
    if (_mode != WindowMode.welcome || _finishingWelcome) return;
    _finishingWelcome = true;
    _saveFailed = false;
    notifyListeners();
    try {
      final confirmed = _settings.copyWith(onboardingCompleted: true);
      try {
        await _track(_settingsRepository.save(confirmed));
      } on Exception catch (error) {
        debugPrint('Could not save Weitblick settings: $error');
        _saveFailed = true;
        return;
      }
      if (_disposed) return;
      _settings = confirmed;
      await _startReminders();
      if (_disposed) return;
      if (tryBreak) {
        startBreakNow();
      } else if (traySupported) {
        await _hide();
      } else {
        await openPopover();
      }
    } finally {
      _finishingWelcome = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _startReminders() async {
    if (_engine != null) return;
    _storedPause = await _pauseStore?.load();
    if (_disposed) return;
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
      ..add(_tray.clicks.listen((_) => _onTrayClick()));
    presenter.card.addListener(_onCard);
    _restorePause(engine);
    await _source.start();
    if (_disposed) return;
    await _syncAutostart();
    await _updateTray();
    await refreshToday();
  }

  /// Continues a stored "Bis morgen aus", or forgets it once it is over.
  void _restorePause(BreakEngine engine) {
    final until = _storedPause;
    if (until == null) return;
    final now = _clock.now();
    // Later than tomorrow 04:00 means the clock was wrong when it was stored.
    final latest = DateTime(now.year, now.month, now.day + 1, 4);
    if (now.isBefore(until) && !until.isAfter(latest)) {
      engine.pauseUntilTomorrow();
      _storePause(engine.current.pausedUntil);
    } else {
      _storePause(null);
    }
  }

  void _storePause(DateTime? until) {
    if (_disposed || until == _storedPause) return;
    _storedPause = until;
    final store = _pauseStore;
    if (store == null) return;
    unawaited(
      _track(store.save(until))
          .onError<Object>((error, _) => debugPrint('Could not store the Weitblick pause: $error')),
    );
  }

  /// Forgets the stored pause once the engine is no longer paused.
  void _forgetEndedPause() {
    if (_engine?.current.phase != EnginePhase.paused) _storePause(null);
  }

  /// Makes [shutdown] wait for [write]. Errors still reach the caller.
  Future<void> _track(Future<void> write) {
    late final Future<void> settled;
    settled = write.then<void>((_) {}, onError: (Object _) {}).whenComplete(() {
      _writes.remove(settled);
    });
    _writes.add(settled);
    return write;
  }

  void _onState(EngineState state) {
    _forgetEndedPause();
    unawaited(_updateTray());
    notifyListeners();
  }

  void _onSettings(WeitblickSettings settings) {
    final autostartChanged = settings.launchAtStartup != _settings.launchAtStartup;
    _settings = settings.clamped();
    _syncLanguage();
    if (autostartChanged) unawaited(_syncAutostart());
    notifyListeners();
  }

  void _onRunnerEvent(RunnerEvent event) {
    if (_mode == WindowMode.welcome) {
      if (event == RunnerEvent.activated) unawaited(_show(WindowMode.welcome));
      // The Windows installer waits until the app has ended, also during setup.
      if (event == RunnerEvent.closeRequested || event == RunnerEvent.quitRequested) {
        unawaited(quit());
      }
      return;
    }
    switch (event) {
      case RunnerEvent.activated:
        unawaited(openPopover());
      case RunnerEvent.focusLost:
        if (_mode == WindowMode.popover && !_openingPopover) {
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
    // A break may start while the previous card still says "Gut gemacht".
    final running = card != null && !card.done;
    final isNew = running && !_hadRunningCard;
    _hadRunningCard = running;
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
    // Unmapping the previous framed window can emit focusLost synchronously.
    _openingPopover = mode == WindowMode.popover;
    final PanelEdge edge;
    try {
      edge = await _window.show(mode, title: _title);
    } finally {
      _openingPopover = false;
    }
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
  void startBreakNow() {
    _engine?.startBreakNow();
    _forgetEndedPause();
  }

  /// Switches the reminders off for an hour (the engine pauses counting).
  void pauseOneHour() {
    _engine?.pauseFor(pauseLength);
    _storePause(null);
  }

  /// Switches the reminders off until the next 04:00, also across restarts.
  void pauseUntilTomorrow() {
    final engine = _engine;
    if (engine == null) return;
    engine.pauseUntilTomorrow();
    _storePause(engine.current.pausedUntil);
  }

  /// Switches the reminders back on.
  void resume() {
    _engine?.resume();
    _forgetEndedPause();
  }

  /// Skips the running break (the card's "Überspringen").
  void skip() => presenter.skip();

  /// Postpones the running break by 5 minutes (the card's "In 5 Min. erinnern").
  void snooze() => presenter.snooze();

  /// Stores [settings]; the engine and the UI pick them up via `watch()`.
  Future<void> updateSettings(WeitblickSettings settings) =>
      _track(_settingsRepository.save(settings.clamped()));

  /// Reloads today's statistics.
  Future<void> refreshToday() async {
    final day = _dayOf(_clock.now());
    final days = await _stats.range(day, day);
    if (_disposed || days.isEmpty) return;
    _today = days.single;
    notifyListeners();
  }

  /// Stops everything, waits for pending writes and quits the app.
  Future<void> quit() async {
    try {
      await shutdown();
    } finally {
      await _onQuit?.call();
    }
  }

  /// Stops the engine and the activity source, removes the tray icon and
  /// completes once everything is stored. Repeated calls share one shutdown,
  /// so a second "Beenden" cannot end the process before the last write.
  Future<void> shutdown() => _shutdown ??= _shutDown();

  Future<void> _shutDown() async {
    // The event that ended the pause may still be on its way.
    _forgetEndedPause();
    _disposed = true;
    presenter.card.removeListener(_onCard);
    // Hands the screen time counted so far to the repository.
    _engine?.dispose();
    await _finishWrites();
    for (final s in _subscriptions) {
      await s.cancel();
    }
    await _source.stop();
    await _tray.dispose();
    await presenter.dispose();
  }

  Future<void> _finishWrites() async {
    try {
      await _drainStats?.call();
    } on Exception catch (error) {
      debugPrint('Could not store the Weitblick statistics: $error');
    }
    await Future.wait(_writes.toList());
  }

  @override
  void dispose() {
    unawaited(shutdown());
    super.dispose();
  }

  Future<void> _syncAutostart() async {
    final wanted = _settings.launchAtStartup;
    try {
      if (await _autostart.isEnabled() != wanted) await _autostart.setEnabled(enabled: wanted);
    } on Exception catch (error) {
      // A read-only session configuration must not disable reminders.
      debugPrint('Could not change Weitblick autostart: $error');
    }
  }

  Future<void> _updateTray() async {
    final engine = _engine;
    if (engine == null || _disposed || _trayFailed) return;
    try {
      await _renderTray(engine.current);
    } on Object catch (error) {
      // The native tray can throw StateError when it cannot create an icon.
      _trayFailed = true;
      debugPrint('Could not set up the Weitblick tray: $error');
    }
  }

  Future<void> _renderTray(EngineState state) async {
    final view = TrayView.of(
      state,
      brightness: _tray.panelBrightness ?? _platformBrightness,
      l10n: _l10n,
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
    TrayMenuEntry(_l10n.trayOpen, () => unawaited(openPopover())),
    const TrayMenuEntry.separator(),
    ...switch (variant) {
      _MenuVariant.focus => [TrayMenuEntry(_l10n.trayBreakNow, startBreakNow)],
      _MenuVariant.inBreak => [
        TrayMenuEntry(_l10n.skip, skip),
        TrayMenuEntry(_l10n.snooze, snooze),
      ],
      _MenuVariant.paused => [TrayMenuEntry(_l10n.trayResume, resume)],
    },
    TrayMenuEntry(_l10n.trayOffHour, pauseOneHour),
    TrayMenuEntry(_l10n.trayOffTomorrow, pauseUntilTomorrow),
    const TrayMenuEntry.separator(),
    TrayMenuEntry(_l10n.traySettings, () => unawaited(openSettings())),
    TrayMenuEntry(_l10n.trayQuit, () => unawaited(quit())),
  ];

  static DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);
}

/// Which actions the tray menu offers.
enum _MenuVariant { focus, inBreak, paused }
