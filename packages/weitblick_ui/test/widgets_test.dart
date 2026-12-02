import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import 'helpers.dart';

void main() {
  group('ProgressRing', () {
    testWidgets('has the given size, centers its child and reports the percentage', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        themed(
          const ProgressRing(
            value: 0.5,
            size: 200,
            strokeWidth: 14,
            semanticsLabel: 'Fokus',
            child: Text('07:36'),
          ),
        ),
      );

      expect(tester.getSize(find.byType(ProgressRing)), const Size(200, 200));
      expect(tester.getCenter(find.text('07:36')), tester.getCenter(find.byType(ProgressRing)));
      final ring = find.bySemanticsLabel(RegExp('^Fokus'));
      expect(ring, findsOneWidget);
      expect(tester.getSemantics(ring).value, '50 %');
      handle.dispose();
    });

    testWidgets('clamps values outside 0..1', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(themed(const ProgressRing(value: 3, semanticsLabel: 'r')));
      expect(tester.getSemantics(find.bySemanticsLabel('r')).value, '100 %');
      await tester.pumpWidget(themed(const ProgressRing(value: -1, semanticsLabel: 'r')));
      expect(tester.getSemantics(find.bySemanticsLabel('r')).value, '0 %');
      handle.dispose();
    });
  });

  group('BreakProgressBar', () {
    testWidgets('fills the fraction of its width and shows the remaining time', (tester) async {
      await tester.pumpWidget(
        themed(const SizedBox(width: 200, child: BreakProgressBar(value: 0.25))),
      );
      final fill = tester.getSize(find.byType(FractionallySizedBox));
      expect(fill.height, 8);
      final track = tester.widget<FractionallySizedBox>(find.byType(FractionallySizedBox));
      expect(track.widthFactor, 0.25);

      await tester.pumpWidget(
        themed(const SizedBox(width: 200, child: BreakProgressBar(value: 0.5, remaining: '0:14'))),
      );
      expect(find.text('0:14'), findsOneWidget);
    });

    testWidgets('uses horizon on horizon-soft by default', (tester) async {
      await tester.pumpWidget(
        themed(const SizedBox(width: 200, child: BreakProgressBar(value: 1))),
      );
      final colors = tester
          .widgetList<DecoratedBox>(
            find.descendant(of: find.byType(BreakProgressBar), matching: find.byType(DecoratedBox)),
          )
          .map((d) => (d.decoration as BoxDecoration).color)
          .toList();
      expect(colors, [WeitblickColors.light.horizonSoft, WeitblickColors.light.horizon]);
    });
  });

  group('StatTile', () {
    testWidgets('merges value and label into one semantics node', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(themed(const StatTile(value: '14', label: 'Pausen heute')));
      expect(find.bySemanticsLabel('14\nPausen heute'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('shows a unit in the label style after the mono value', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        themed(const StatTile(value: '4:52', unit: 'Std.', label: 'Bildschirmzeit')),
      );
      expect(find.bySemanticsLabel('4:52 Std.\nBildschirmzeit'), findsOneWidget);
      final rich = tester.widget<RichText>(find.textContaining('4:52', findRichText: true)).text;
      final spans = <TextSpan>[];
      rich.visitChildren((span) {
        if (span is TextSpan && span.text != null) spans.add(span);
        return true;
      });
      expect(spans.first.text, '4:52');
      expect(spans.first.style!.fontFamily, StatTile.valueStyle.fontFamily);
      expect(spans.last.text, ' Std.');
      expect(spans.last.style!.fontSize, WeitblickTextStyles.label.fontSize);
      expect(spans.last.style!.fontFamily, WeitblickTextStyles.label.fontFamily);
      handle.dispose();
    });
  });

  group('WeitblickChip', () {
    testWidgets('focus tone uses pine text on pine-soft', (tester) async {
      await tester.pumpWidget(themed(const WeitblickChip(label: 'Fokus')));
      final text = tester.widget<Text>(find.text('Fokus'));
      expect(text.style!.color, WeitblickColors.light.pine);
      final box = tester.widget<DecoratedBox>(
        find.descendant(of: find.byType(WeitblickChip), matching: find.byType(DecoratedBox)),
      );
      expect((box.decoration as BoxDecoration).color, WeitblickColors.light.pineSoft);
    });
  });

  group('DeviceCard', () {
    testWidgets('not paired: shows the pair link, at least 44 px tall, and calls onPair', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        themed(
          SizedBox(
            width: 358,
            child: DeviceCard.notPaired(
              title: 'Zählt auf diesem Handy',
              subtitle: 'Optional: PC koppeln',
              pairLabel: 'Koppeln',
              onPair: () => taps++,
            ),
          ),
        ),
      );
      expect(find.byType(WeitblickLineIcon), findsOneWidget);
      expect(
        tester.widget<WeitblickLineIcon>(find.byType(WeitblickLineIcon)).shape,
        WeitblickLineIconShape.phone,
      );
      expect(tester.getSize(find.byType(TextButton)).height, greaterThanOrEqualTo(44));
      await tester.tap(find.text('Koppeln'));
      expect(taps, 1);
    });

    testWidgets('paired: monitor icon, no button, labelled connection dot', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        themed(
          const SizedBox(
            width: 358,
            child: DeviceCard.paired(
              title: 'Mit deinem PC verbunden',
              subtitle: 'Bildschirmzeit von PC und Handy zusammen',
              connectedSemanticsLabel: 'Verbunden',
            ),
          ),
        ),
      );
      expect(find.byType(TextButton), findsNothing);
      expect(
        tester.widget<WeitblickLineIcon>(find.byType(WeitblickLineIcon)).shape,
        WeitblickLineIconShape.monitor,
      );
      expect(find.bySemanticsLabel('Verbunden'), findsOneWidget);
      handle.dispose();
    });
  });

  group('WeekBars', () {
    const labels = ['Mi', 'Do', 'Fr', 'Sa', 'So', 'Mo', 'Di'];

    Iterable<Container> bars(WidgetTester tester) => tester.widgetList<Container>(
      find.descendant(of: find.byType(WeekBars), matching: find.byType(Container)),
    );

    testWidgets('draws seven bars scaled to the maximum, today in pine', (tester) async {
      await tester.pumpWidget(
        themed(
          const SizedBox(
            width: 320,
            child: WeekBars(values: [10, 5, 0, 10, 1, 2, 4], dayLabels: labels, todayIndex: 5),
          ),
        ),
      );
      final found = bars(tester).toList();
      expect(found, hasLength(7));
      final heights = [
        for (final c
            in find
                .descendant(of: find.byType(WeekBars), matching: find.byType(Container))
                .evaluate())
          c.size!.height,
      ];
      expect(heights[0], 96);
      expect(heights[1], 48);
      expect(heights[2], WeekBars.emptyBarHeight);
      final colors = found.map((c) => (c.decoration! as BoxDecoration).color).toList();
      expect(colors.where((c) => c == WeitblickColors.light.pine), hasLength(1));
      expect(colors[5], WeitblickColors.light.pine);
      expect(colors[0], WeitblickColors.light.pineSoft);
      for (final l in labels) {
        expect(find.text(l), findsOneWidget);
      }
    });

    testWidgets('labels each day for screen readers and marks today', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        themed(
          const SizedBox(
            width: 320,
            child: WeekBars(values: [1, 2, 3, 4, 5, 6, 7], dayLabels: labels),
          ),
        ),
      );
      final today = tester.getSemantics(find.bySemanticsLabel('Di: 7'));
      expect(today, isSemantics(isSelected: true));
      expect(find.bySemanticsLabel('Mi: 1'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('rejects lists that are not seven days long', (tester) async {
      await tester.pumpWidget(themed(const WeekBars(values: [1, 2], dayLabels: labels)));
      expect(tester.takeException(), isAssertionError);
    });
  });

  group('WeitblickLineIcon', () {
    testWidgets('is 24 px by default and decorative without a label', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(themed(const WeitblickLineIcon(WeitblickLineIconShape.phone)));
      expect(tester.getSize(find.byType(WeitblickLineIcon)), const Size(24, 24));
      await tester.pumpWidget(
        themed(const WeitblickLineIcon(WeitblickLineIconShape.monitor, semanticLabel: 'PC')),
      );
      expect(find.bySemanticsLabel('PC'), findsOneWidget);
      handle.dispose();
    });
  });
}
