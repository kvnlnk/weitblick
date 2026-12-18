import 'dart:ui';

import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/ui/break_card.dart';
import 'package:weitblick_desktop/src/ui/desktop_app.dart';
import 'package:weitblick_desktop/src/ui/window_sizes.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import '../helpers/fakes.dart';
import '../helpers/host.dart';

// The wired app (controller, engine, presenter, widgets) with fake platform
// glue and a FakeClock: the interval runs out, the card appears, skip and
// snooze work.
void main() {
  late OwlAssets owl;

  /// Builds the card and plays its entrance to the end.
  Future<void> pumpCardIn(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(BreakCard.entrance);
  }

  setUpAll(() async => owl = await loadOwlAssetsForTest());

  Future<Harness> startApp(WidgetTester tester) async {
    useView(tester, WindowSizes.card);
    final h = Harness();
    await h.start();
    await tester.pumpWidget(WeitblickDesktopApp(controller: h.controller, owlAssets: owl));
    addTearDown(h.controller.shutdown);
    return h;
  }

  testWidgets('interval runs out: the card appears, counts down and closes itself', (tester) async {
    final h = await startApp(tester);
    expect(find.text('Zeit für Weitblick'), findsNothing);

    await h.work(const Duration(minutes: 19, seconds: 55));
    await tester.pump();
    expect(h.window.visible, WindowMode.hidden);

    await h.work(const Duration(seconds: 5));
    await pumpCardIn(tester);
    expect(h.window.visible, WindowMode.card);
    expect(find.text('Zeit für Weitblick'), findsOneWidget);
    expect(find.text('0:20'), findsOneWidget);

    await h.work(const Duration(seconds: 5));
    await tester.pump();
    expect(find.text('0:15'), findsOneWidget);

    await h.work(const Duration(seconds: 15));
    await tester.pump();
    expect(find.text('Gut gemacht'), findsOneWidget);

    await h.work(const Duration(seconds: 4));
    await tester.pump();
    expect(find.text('Gut gemacht'), findsNothing);
    expect(h.window.visible, WindowMode.hidden);
    expect(h.stats.breaks.single.outcome, BreakOutcome.done);
  });

  testWidgets('"Überspringen" closes the card and starts a new interval', (tester) async {
    final h = await startApp(tester);
    await h.work(const Duration(minutes: 20));
    await pumpCardIn(tester);

    await tester.tap(find.text('Überspringen'));
    await h.settle();
    await tester.pump();

    expect(find.text('Zeit für Weitblick'), findsNothing);
    expect(h.window.visible, WindowMode.hidden);
    expect(h.stats.breaks.single.outcome, BreakOutcome.skipped);
    expect(h.controller.state.worked, Duration.zero);
  });

  testWidgets('"In 5 Min. erinnern" brings the card back 5 minutes later', (tester) async {
    final h = await startApp(tester);
    await h.work(const Duration(minutes: 20));
    await pumpCardIn(tester);

    await tester.tap(find.text('In 5 Min. erinnern'));
    await h.settle();
    await tester.pump();
    expect(find.text('Zeit für Weitblick'), findsNothing);
    expect(h.stats.breaks.single.outcome, BreakOutcome.snoozed);

    await h.work(const Duration(minutes: 4, seconds: 55));
    await tester.pump();
    expect(find.text('Zeit für Weitblick'), findsNothing);

    await h.work(const Duration(seconds: 5));
    await pumpCardIn(tester);
    expect(find.text('Zeit für Weitblick'), findsOneWidget);
    expect(h.window.visible, WindowMode.card);
  });

  testWidgets('popover shows the live countdown and starts a break', (tester) async {
    final h = await startApp(tester);
    useView(tester, WindowSizes.popover);
    await h.work(const Duration(minutes: 5));
    await h.controller.openPopover();
    await tester.pump();

    expect(find.text('15:00'), findsOneWidget);
    await tester.tap(find.text('Pause jetzt starten'));
    await h.settle();
    await pumpCardIn(tester);
    expect(h.window.visible, WindowMode.card);
    expect(find.text('Zeit für Weitblick'), findsOneWidget);
  });

  testWidgets('the settings picker changes the widgets and the native menu together', (
    tester,
  ) async {
    final h = await startApp(tester);
    useView(tester, const Size(560, 1800));
    await h.controller.openSettings();
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(h.tray.labels, contains('Settings'));
    expect(h.settingsRepository.current.language, LanguagePreference.en);
    await tester.tap(find.text('Automatic'));
    await tester.pumpAndSettle();
    expect(find.text('Sprache'), findsOneWidget);
    expect(h.tray.labels, contains('Einstellungen'));
  });

  testWidgets('a first run can switch language and try a real break', (tester) async {
    useView(tester, WindowSizes.settings);
    final h = Harness(settings: const WeitblickSettings());
    await h.start();
    addTearDown(h.controller.shutdown);
    await tester.pumpWidget(WeitblickDesktopApp(controller: h.controller, owlAssets: owl));
    expect(find.text('Willkommen bei Weitblick'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Weitblick'), findsOneWidget);
    await tester.ensureVisible(find.text('Try a break'));
    await tester.tap(find.text('Try a break'));
    await h.settle();
    await pumpCardIn(tester);
    expect(h.window.visible, WindowMode.card);
    expect(h.settingsRepository.current.onboardingCompleted, isTrue);
    expect(h.settingsRepository.current.language, LanguagePreference.en);
    expect(h.autostart.enabled, isTrue);
    expect(find.text('Skip'), findsOneWidget);
    expect(h.tray.labels, contains('Skip'));
    await h.work(const Duration(seconds: 20));
    await tester.pump();
    expect(find.text('Well done'), findsOneWidget);
    expect(h.stats.breaks.single.outcome, BreakOutcome.done);
  });
}
