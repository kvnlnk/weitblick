import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_desktop/src/app/desktop_break_presenter.dart';
import 'package:weitblick_desktop/src/ui/break_card.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import '../helpers/host.dart';
import '../helpers/samples.dart';

void main() {
  late OwlAssets owl;
  setUpAll(() async => owl = await loadOwlAssetsForTest());

  Future<List<String>> pumpCard(
    WidgetTester tester,
    BreakCardState state, {
    bool disableAnimations = false,
  }) async {
    useView(tester, const Size(500, 300));
    final log = <String>[];
    await tester.pumpWidget(
      host(sampleCard(state, owl, log: log), disableAnimations: disableAnimations),
    );
    return log;
  }

  testWidgets('running: title, hint, amber progress, remaining time and buttons', (tester) async {
    final log = await pumpCard(tester, runningCard);
    await tester.pump(BreakCard.entrance);

    expect(find.text('Zeit für Weitblick'), findsOneWidget);
    expect(
      find.text('Schau 20 Sekunden auf etwas, das mindestens 6 Meter weg ist.'),
      findsOneWidget,
    );
    expect(find.text('0:14'), findsOneWidget);
    final bar = tester.widget<BreakProgressBar>(find.byType(BreakProgressBar));
    expect(bar.value, closeTo(0.3, 1e-9));
    expect(bar.color, isNull, reason: 'the bar defaults to horizon on horizon-soft');
    final owlSprite = tester.widget<OwlSprite>(find.byType(OwlSprite));
    expect(owlSprite.animation, 'lookAround');
    expect(owlSprite.loop, isTrue);
    expect(_fieldColor(tester), WeitblickColors.light.horizonSoft);

    await tester.tap(find.text('Überspringen'));
    await tester.tap(find.text('In 5 Min. erinnern'));
    expect(log, ['skip', 'snooze']);
  });

  testWidgets('done: "Gut gemacht", celebrate once on pine-soft, no buttons', (tester) async {
    await pumpCard(tester, doneCard);

    expect(find.text('Gut gemacht'), findsOneWidget);
    expect(find.text("Weiter geht's in 20 Minuten."), findsOneWidget);
    expect(find.byType(BreakProgressBar), findsNothing);
    expect(find.text('Überspringen'), findsNothing);
    final owlSprite = tester.widget<OwlSprite>(find.byType(OwlSprite));
    expect(owlSprite.animation, 'celebrate');
    expect(owlSprite.loop, isFalse);
    expect(_fieldColor(tester), WeitblickColors.light.pineSoft);
  });

  testWidgets('slides in from below in 200 ms', (tester) async {
    await pumpCard(tester, runningCard);
    final start = tester.getTopLeft(find.text('Zeit für Weitblick')).dy;
    await tester.pump(BreakCard.entrance);
    final end = tester.getTopLeft(find.text('Zeit für Weitblick')).dy;
    expect(start, greaterThan(end));
  });

  testWidgets('appears without motion when the system reduces motion', (tester) async {
    await pumpCard(tester, runningCard, disableAnimations: true);
    final start = tester.getTopLeft(find.text('Zeit für Weitblick')).dy;
    await tester.pump(BreakCard.entrance);
    expect(tester.getTopLeft(find.text('Zeit für Weitblick')).dy, start);
  });

  testWidgets('buttons are at least 44 px high, owl and progress are labelled', (tester) async {
    await pumpCard(tester, runningCard);
    await tester.pump(BreakCard.entrance);
    for (final label in ['Überspringen', 'In 5 Min. erinnern']) {
      final button = find.ancestor(
        of: find.text(label),
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
      );
      expect(tester.getSize(button).height, greaterThanOrEqualTo(minTouchTarget));
    }
    expect(find.bySemanticsLabel('Die Weitblick-Eule'), findsOneWidget);
    expect(find.bySemanticsLabel('Restzeit der Pause'), findsOneWidget);
  });
}

Color? _fieldColor(WidgetTester tester) {
  final field = tester.widget<Container>(
    find.ancestor(of: find.byType(OwlSprite), matching: find.byType(Container)).first,
  );
  return (field.decoration as BoxDecoration?)?.color;
}
