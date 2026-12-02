import 'dart:ui';

import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/ui/break_card.dart';
import 'package:weitblick_desktop/src/ui/surface_card.dart';
import 'package:weitblick_desktop/src/ui/window_sizes.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import '../helpers/host.dart';
import '../helpers/samples.dart';

// The windows have a fixed size, so every state must fit into it.
void main() {
  late OwlAssets owl;
  setUpAll(() async => owl = await loadOwlAssetsForTest());

  for (final phase in EnginePhase.values) {
    testWidgets('popover fits its window: ${phase.name}', (tester) async {
      useView(tester, WindowSizes.popover);
      await tester.pumpWidget(host(samplePopover(phase, owl)));
      final size = tester.getSize(find.byType(SurfaceCard));
      expect(size.width, WindowSizes.popover.width);
      expect(size.height, lessThanOrEqualTo(WindowSizes.popover.height));
      expect(tester.takeException(), isNull, reason: 'no overflow');
    });
  }

  for (final card in [runningCard, doneCard]) {
    testWidgets('card fits its window: done ${card.done}', (tester) async {
      useView(tester, WindowSizes.card);
      await tester.pumpWidget(host(sampleCard(card, owl)));
      await tester.pump(BreakCard.entrance);
      final size = tester.getSize(find.byType(SurfaceCard));
      expect(size.width, WindowSizes.card.width);
      expect(size.height, lessThanOrEqualTo(WindowSizes.card.height));
      expect(tester.takeException(), isNull, reason: 'no overflow');
    });
  }

  test('settings window is 560x640 as in D4', () {
    expect(WindowSizes.of(WindowMode.settings), const Size(560, 640));
  });
}
