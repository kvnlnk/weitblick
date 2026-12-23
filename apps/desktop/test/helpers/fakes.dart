import 'dart:async';
import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:weitblick_core/testing.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/desktop_controller.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';

/// German texts outside a widget tree.
final AppLocalizations l10nDe = lookupAppLocalizations(const Locale('de'));

/// [TrayPort] that records what it was told.
final class FakeTray implements TrayPort {
  /// Creates the fake; [isSupported] simulates GNOME without AppIndicator.
  new({this.isSupported = true});

  @override
  final bool isSupported;

  @override
  int iconSize = 24;

  @override
  Brightness? panelBrightness;

  final _clicks = StreamController<void>.broadcast(sync: true);

  @override
  Stream<void> get clicks => _clicks.stream;

  /// Simulates a click on the icon itself.
  void clickIcon() => _clicks.add(null);

  /// Simulates a tray implementation that fails to create the icon.
  bool fail = false;

  /// Icon of the last update.
  String? icon;

  /// Tooltip of the last update.
  String? tooltip;

  /// Number of updates.
  int updates = 0;

  /// The current menu.
  List<TrayMenuEntry> menu = const [];

  /// Whether [dispose] was called.
  bool disposed = false;

  @override
  Future<void> update({required String iconAsset, required String tooltip}) async {
    if (fail) throw StateError('tray failed');
    icon = iconAsset;
    this.tooltip = tooltip;
    updates++;
  }

  @override
  Future<void> setMenu(List<TrayMenuEntry> entries) async => menu = entries;

  @override
  Future<void> dispose() async => disposed = true;

  /// Labels of the menu (separators as `---`).
  List<String> get labels => [for (final e in menu) e.label ?? '---'];

  /// Clicks the entry labelled [label].
  void click(String label) => menu.firstWhere((e) => e.label == label).onSelected!();
}

/// [WindowPort] that records the modes it was shown in.
final class FakeWindow implements WindowPort {
  /// Simulate native events while a window is being reconfigured.
  VoidCallback? onShow;

  /// Edge returned for the popover.
  PanelEdge edge = PanelEdge.top;

  /// The visible mode, [WindowMode.hidden] when hidden.
  WindowMode visible = WindowMode.hidden;

  /// Every call in order, e.g. `show(card)`, `hide`.
  final List<String> calls = [];

  /// Title of the last [show].
  String? title;

  @override
  void updateTitle(String value) => title = value;

  @override
  Future<PanelEdge> show(WindowMode mode, {required String title}) async {
    onShow?.call();
    visible = mode;
    this.title = title;
    calls.add('show(${mode.name})');
    return edge;
  }

  @override
  Future<void> hide() async {
    visible = WindowMode.hidden;
    calls.add('hide');
  }

  /// The last content size per mode.
  final Map<WindowMode, Size> contentSizes = {};

  @override
  Future<void> fitContent(WindowMode mode, Size size) async {
    contentSizes[mode] = size;
    calls.add('fitContent(${mode.name}, ${size.width}x${size.height})');
  }
}

/// In-memory [AutostartPort].
final class FakeAutostart implements AutostartPort {
  /// Simulates an unwritable session configuration.
  bool fail = false;

  /// Whether autostart is on.
  bool enabled = false;

  /// Number of changes.
  int changes = 0;

  @override
  Future<bool> isEnabled() async => enabled;

  @override
  Future<void> setEnabled({required bool enabled}) async {
    if (fail) throw Exception('autostart failed');
    this.enabled = enabled;
    changes++;
  }
}

/// [RunnerPort] whose events the test emits.
final class FakeRunner implements RunnerPort {
  final _events = StreamController<RunnerEvent>.broadcast(sync: true);

  /// Number of beeps.
  int beeps = 0;

  @override
  Stream<RunnerEvent> get events => _events.stream;

  /// Simulates a runner event.
  void emit(RunnerEvent event) => _events.add(event);

  @override
  Future<void> beep() async => beeps++;
}

/// A controller wired with fakes, plus the fakes.
final class Harness {
  /// Creates the harness; [settings] are the stored settings.
  new({
    WeitblickSettings settings = const WeitblickSettings(onboardingCompleted: true),
    List<Locale> systemLocales = const [Locale('de', 'DE')],
    bool traySupported = true,
    SettingsRepository? repository,
    DateTime? start,
  }) : clock = FakeClock(start),
       settingsRepository = InMemorySettingsRepository(settings),
       tray = FakeTray(isSupported: traySupported) {
    source = FakeActivitySource(clock: clock);
    controller = DesktopController(
      source: source,
      settingsRepository: repository ?? settingsRepository,
      stats: stats,
      picker: picker,
      clock: clock,
      ticker: clock,
      tray: tray,
      window: window,
      autostart: autostart,
      runner: runner,
      systemLocales: systemLocales,
      version: '0.1.0',
      diagnostics: () => const ActivityDiagnostics(
        idleBackend: 'GNOME Mutter',
        lockBackend: 'logind',
        fullscreenBackend: 'x11',
      ),
    );
  }

  /// Time and ticker.
  final FakeClock clock;

  /// Activity samples.
  late final FakeActivitySource source;

  /// Stored settings.
  final InMemorySettingsRepository settingsRepository;

  /// Stored statistics.
  final InMemoryStatsRepository stats = InMemoryStatsRepository();

  /// Owl animations in a fixed order.
  final FakeOwlAnimationPicker picker = FakeOwlAnimationPicker(['hop', 'wink']);

  /// The tray icon.
  final FakeTray tray;

  /// The window.
  final FakeWindow window = FakeWindow();

  /// Autostart.
  final FakeAutostart autostart = FakeAutostart();

  /// The native runner.
  final FakeRunner runner = FakeRunner();

  /// The controller under test.
  late final DesktopController controller;

  /// Starts the controller and reports the user as present.
  Future<void> start() async {
    await controller.start();
    source.emitState(ActivityState.active);
    await settle();
  }

  /// Lets [d] pass while the user works (a sample every 5 s, like the real source).
  Future<void> work(Duration d) async {
    clock.advanceInSteps(
      d,
      const Duration(seconds: 5),
      () => source.emitState(ActivityState.active),
    );
    await settle();
  }

  /// Delivers pending stream events (the engine reports asynchronously).
  ///
  /// Uses microtasks only, so it also works inside the fake async zone of
  /// widget tests.
  Future<void> settle() async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.microtask(() {});
    }
  }
}
