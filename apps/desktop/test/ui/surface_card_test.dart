import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_desktop/src/ui/surface_card.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import '../helpers/host.dart';

void main() {
  BoxDecoration decoration(WidgetTester tester) {
    final box = tester.widget<Container>(
      find.descendant(of: find.byType(SurfaceCard), matching: find.byType(Container)),
    );
    return box.decoration! as BoxDecoration;
  }

  Future<void> pump(WidgetTester tester, Brightness brightness) => tester.pumpWidget(
    host(const SurfaceCard(width: 100, child: SizedBox(height: 40)), brightness: brightness),
  );

  for (final brightness in Brightness.values) {
    final colors = brightness == Brightness.light ? WeitblickColors.light : WeitblickColors.dark;

    testWidgets(
      'Linux: no translucent shadow, a stronger border carries the edge (${brightness.name})',
      (tester) async {
        await pump(tester, brightness);
        final d = decoration(tester);
        expect(d.boxShadow, anyOf(isNull, isEmpty));
        final border = (d.border! as Border).top;
        expect(border.color, colors.inkMuted.withValues(alpha: SurfaceCard.edgeAlpha));
      },
      variant: TargetPlatformVariant.only(TargetPlatform.linux),
    );

    testWidgets('elsewhere: a dark shadow in both themes (${brightness.name})', (tester) async {
      await pump(tester, brightness);
      final shadow = decoration(tester).boxShadow!.single;
      expect(shadow.color.withValues(alpha: 1), colors.shadow);
      expect(colors.shadow.computeLuminance(), lessThan(0.05), reason: 'never a light glow');
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
  }
}
