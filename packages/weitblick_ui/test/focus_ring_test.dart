import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import 'helpers.dart';

void main() {
  for (final brightness in Brightness.values) {
    final colors = brightness == Brightness.light ? WeitblickColors.light : WeitblickColors.dark;

    for (final (name, control) in <(String, Widget)>[
      ('filled button', FilledButton(onPressed: () {}, child: const Text('A'))),
      ('elevated button', ElevatedButton(onPressed: () {}, child: const Text('A'))),
      ('outlined button', OutlinedButton(onPressed: () {}, child: const Text('A'))),
      ('text button', TextButton(onPressed: () {}, child: const Text('A'))),
      ('icon button', IconButton(onPressed: () {}, icon: const Icon(Icons.close))),
      ('chip', FilterChip(label: const Text('A'), onSelected: (_) {})),
    ]) {
      testWidgets('$name shows the ring only with keyboard focus (${brightness.name})', (
        tester,
      ) async {
        await tester.pumpWidget(themed(control, brightness: brightness));
        final finder = find.byWidget(control);
        ShapeBorder? shape() => tester
            .widget<Material>(find.descendant(of: finder, matching: find.byType(Material)).first)
            .shape;
        final size = tester.getSize(finder);
        expect(shape(), isNot(isA<FocusRingBorder>()));

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(
          shape(),
          isA<FocusRingBorder>()
              .having((s) => s.ringColor, 'ring', colors.focusRing)
              .having((s) => s.gapColor, 'gap', colors.surface),
        );
        expect(tester.getSize(finder), size, reason: 'the ring takes no space');

        FocusManager.instance.primaryFocus!.unfocus();
        await tester.pumpAndSettle();
        expect(shape(), isNot(isA<FocusRingBorder>()));
      });
    }

    testWidgets('KeyboardFocusRing: 2 px ring, 2 px gap (${brightness.name})', (tester) async {
      await tester.pumpWidget(
        themed(
          SizedBox(
            width: 200,
            child: KeyboardFocusRing(child: Slider(value: 0.5, onChanged: (_) {})),
          ),
          brightness: brightness,
        ),
      );
      final ring = find.byType(KeyboardFocusRing);
      final row = RRect.fromRectAndRadius(
        Offset.zero & tester.getSize(ring),
        const Radius.circular(WeitblickRadii.md),
      );
      // The slider itself draws no stroked rounded rectangles.
      List<(RRect, Color, double)> strokes() {
        final canvas = TestRecordingCanvas();
        tester.renderObject(ring).paint(TestRecordingPaintingContext(canvas), Offset.zero);
        return [
          for (final RecordedInvocation(:invocation) in canvas.invocations)
            if (invocation.memberName == #drawRRect)
              if (invocation.positionalArguments case [final RRect rrect, final Paint paint]
                  when paint.style == PaintingStyle.stroke)
                (rrect, paint.color, paint.strokeWidth),
        ];
      }

      expect(strokes(), isEmpty);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      // The recorded paint is shared, so only the geometry of the gap is comparable.
      expect(strokes().map((s) => s.$1), [row.inflate(1), row.inflate(3)]);
      expect(strokes().last.$2, isSameColorAs(colors.focusRing));
      expect(strokes().last.$3, 2);
    });
  }

  testWidgets('touch input shows no ring', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await tester.pumpWidget(
      themed(FilledButton(focusNode: node, onPressed: () {}, child: const Text('A'))),
    );
    FocusManager.instance.highlightStrategy = FocusHighlightStrategy.alwaysTouch;
    addTearDown(() => FocusManager.instance.highlightStrategy = FocusHighlightStrategy.automatic);
    node.requestFocus();
    await tester.pumpAndSettle();
    final material = find.descendant(
      of: find.byType(FilledButton),
      matching: find.byType(Material),
    );
    expect(tester.widget<Material>(material).shape, isNot(isA<FocusRingBorder>()));
  });
}
