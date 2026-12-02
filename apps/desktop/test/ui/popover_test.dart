import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import '../helpers/host.dart';
import '../helpers/samples.dart';

void main() {
  late OwlAssets owl;
  setUpAll(() async => owl = await loadOwlAssetsForTest());

  Future<List<String>> pumpPopover(WidgetTester tester, EnginePhase phase) async {
    useView(tester, const Size(400, 600));
    final log = <String>[];
    await tester.pumpWidget(host(samplePopover(phase, owl, log: log)));
    return log;
  }

  testWidgets('focus: countdown, next break time, actions and stats', (tester) async {
    final log = await pumpPopover(tester, EnginePhase.focusing);

    expect(find.text('Weitblick'), findsOneWidget);
    expect(find.text('Du bist im Fokus'), findsOneWidget);
    expect(find.text('Fokus'), findsOneWidget);
    expect(find.text('07:36'), findsOneWidget);
    expect(find.text('bis zur nächsten Pause'), findsOneWidget);
    expect(find.text('um 14:20 Uhr schaust du 20 Sekunden in die Ferne.'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    expect(find.text('Pausen heute'), findsOneWidget);
    expect(find.text('4:52 Std.', findRichText: true), findsOneWidget);
    expect(find.text('Bildschirmzeit'), findsOneWidget);
    expect(find.text('Handy verbunden'), findsNothing, reason: 'only shown when paired');

    await tester.tap(find.text('Pause jetzt starten'));
    await tester.tap(find.text('Erinnerungen 1 Stunde aus'));
    await tester.tap(find.text('Einstellungen'));
    expect(log, ['start', 'pause', 'settings']);
  });

  testWidgets('paused: the resume time once, in the ring; resume', (tester) async {
    final log = await pumpPopover(tester, EnginePhase.paused);

    expect(find.text('Aus'), findsOneWidget, reason: 'the chip');
    expect(find.textContaining('15:12'), findsOneWidget, reason: 'said once, not three times');
    final ring = tester.widget<ProgressRing>(find.byType(ProgressRing));
    expect(ring.value, 0);
    expect(find.descendant(of: find.byType(ProgressRing), matching: find.text('15:12')), findsOne);
    expect(find.text('bis dahin keine Erinnerungen'), findsOneWidget);
    expect(find.text('–'), findsNothing);
    expect(find.text('Pause jetzt starten'), findsNothing);

    await tester.tap(find.text('Fortsetzen'));
    expect(log, ['resume']);
  });

  testWidgets('break running: remaining seconds in amber, animated owl, skip', (tester) async {
    final log = await pumpPopover(tester, EnginePhase.inBreak);
    const colors = WeitblickColors.light;

    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Zeit für Weitblick'), findsNothing, reason: 'no "Weitblick" twice');
    expect(find.text('Die Eule schaut schon raus.'), findsOneWidget);
    expect(find.text('Pause läuft'), findsOneWidget);
    expect(find.text('0:14'), findsOneWidget);
    final ring = tester.widget<ProgressRing>(find.byType(ProgressRing));
    expect(ring.color, colors.horizon);
    expect(ring.value, closeTo(6 / 20, 1e-9));
    expect(tester.widget<OwlSprite>(find.byType(OwlSprite)).animation, 'hop');

    // Like the card (D3): skip is a quiet text button, the countdown leads.
    expect(find.widgetWithText(TextButton, 'Überspringen'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    await tester.tap(find.text('Überspringen'));
    expect(log, ['skip']);
  });

  testWidgets('resting and quiet hours: sleeping owl, no countdown', (tester) async {
    await pumpPopover(tester, EnginePhase.resting);
    expect(find.text('Erholung'), findsOneWidget);
    expect(find.text('Deine Augen ruhen'), findsOneWidget);
    expect(tester.widget<OwlSprite>(find.byType(OwlSprite)).pose, OwlPose.blink);

    await pumpPopover(tester, EnginePhase.quietHours);
    expect(find.text('Ruhezeit'), findsNWidgets(2));
    expect(find.text('Ruhezeit, keine Erinnerungen'), findsOneWidget);
    expect(find.text('–'), findsOneWidget);
  });

  testWidgets('amber is used only during the break', (tester) async {
    final horizon = WeitblickColors.light.horizon;
    for (final phase in EnginePhase.values.where((p) => p != EnginePhase.inBreak)) {
      await pumpPopover(tester, phase);
      final ring = tester.widget<ProgressRing>(find.byType(ProgressRing));
      expect(ring.color, isNot(horizon), reason: '$phase');
      final chip = tester.widget<WeitblickChip>(find.byType(WeitblickChip));
      expect(chip.tone, isNot(WeitblickChipTone.breakTime), reason: '$phase');
    }
  });

  testWidgets('buttons are at least 44 px high and the owl has a label', (tester) async {
    await pumpPopover(tester, EnginePhase.focusing);
    for (final button in [
      find.text('Pause jetzt starten'),
      find.text('Erinnerungen 1 Stunde aus'),
      find.text('Einstellungen'),
    ]) {
      final box = find.ancestor(
        of: button,
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      );
      expect(tester.getSize(box.first).height, greaterThanOrEqualTo(minTouchTarget));
    }
    expect(find.bySemanticsLabel('Die Weitblick-Eule'), findsOneWidget);
  });

  testWidgets('the settings link ends flush with the content edge', (tester) async {
    await pumpPopover(tester, EnginePhase.focusing);
    final content = tester.getRect(find.widgetWithText(FilledButton, 'Pause jetzt starten'));
    final link = tester.getRect(find.text('Einstellungen'));
    expect(link.right, moreOrLessEquals(content.right, epsilon: 0.5));
  });
}
