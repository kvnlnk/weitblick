import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/ui/break_card.dart';
import 'package:weitblick_desktop/src/ui/fit_content.dart';
import 'package:weitblick_desktop/src/ui/popover.dart';
import 'package:weitblick_desktop/src/ui/surface_card.dart';
import 'package:weitblick_desktop/src/ui/window_sizes.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import '../helpers/host.dart';
import '../helpers/samples.dart';

// The popover and card windows take the size their content reports, so every
// state must fit into the window it asks for, also with a larger system text.
void main() {
  late OwlAssets owl;
  setUpAll(() async => owl = await loadOwlAssetsForTest());

  /// Measures [content] in a large view, then shows it in a view of exactly
  /// the reported size; returns that size.
  Future<Size> fitWindow(
    WidgetTester tester,
    Widget content, {
    required Alignment alignment,
    required double textScale,
  }) async {
    Size? reported;
    Widget app() => host(
      FitContent(alignment: alignment, onSize: (s) => reported = s, child: content),
      textScale: textScale,
    );

    useView(tester, const Size(1000, 1200));
    await tester.pumpWidget(app());
    await tester.pump(BreakCard.entrance);
    expect(reported, isNotNull, reason: 'the content reports its size');
    final size = reported!;

    useView(tester, size);
    await tester.pumpWidget(app());
    await tester.pump(BreakCard.entrance);
    expect(tester.takeException(), isNull, reason: 'no overflow');
    expect(reported, size, reason: 'the size is stable once the window follows it');
    final card = tester.getRect(find.byType(SurfaceCard));
    expect(card, Offset.zero & size, reason: 'the card fills the window, no dead area');
    return size;
  }

  for (final scale in [1.0, 1.25, 1.5]) {
    for (final phase in EnginePhase.values) {
      testWidgets('popover window fits its content: ${phase.name}, text x$scale', (tester) async {
        final size = await fitWindow(
          tester,
          samplePopover(phase, owl),
          alignment: Alignment.topRight,
          textScale: scale,
        );
        expect(size.width, WindowSizes.popover.width);
      });
    }

    for (final card in [runningCard, doneCard]) {
      testWidgets('card window fits its content: done ${card.done}, text x$scale', (tester) async {
        final size = await fitWindow(
          tester,
          sampleCard(card, owl),
          alignment: Alignment.bottomRight,
          textScale: scale,
        );
        expect(size.width, WindowSizes.card.width);
      });
    }
  }

  testWidgets('larger text makes the card window taller', (tester) async {
    Future<double> height(double scale) async {
      Size? reported;
      useView(tester, const Size(1000, 1200));
      await tester.pumpWidget(
        host(
          FitContent(
            alignment: Alignment.bottomRight,
            onSize: (s) => reported = s,
            child: sampleCard(runningCard, owl),
          ),
          textScale: scale,
        ),
      );
      await tester.pump();
      return reported!.height;
    }

    expect(await height(1.5), greaterThan(await height(1)));
  });

  test('popover and card start with an estimate as wide as their content', () {
    expect(WindowSizes.popover.width, TrayPopover.width + 2 * SurfaceCard.shadowMargin);
    expect(WindowSizes.card.width, BreakCard.width + 2 * SurfaceCard.shadowMargin);
  });

  test('only the card itself takes clicks, not the transparent margin around it', () {
    const window = Size(432, 162);
    for (final anchor in PanelEdge.values) {
      expect(
        WindowSizes.inputRegion(window, content: window, anchor: anchor),
        const Rect.fromLTWH(16, 16, 400, 130),
      );
    }
  });

  test('a window taller than its content passes clicks through next to the card', () {
    const window = Size(432, 226);
    const content = Size(432, 162);
    expect(
      WindowSizes.inputRegion(window, content: content, anchor: PanelEdge.bottom),
      const Rect.fromLTWH(16, 80, 400, 130),
    );
    expect(
      WindowSizes.inputRegion(window, content: content, anchor: PanelEdge.top),
      const Rect.fromLTWH(16, 16, 400, 130),
    );
  });

  test('content larger than the window (it scrolls) takes clicks on the whole card', () {
    const window = Size(432, 200);
    expect(
      WindowSizes.inputRegion(window, content: const Size(432, 400), anchor: PanelEdge.bottom),
      const Rect.fromLTWH(16, 16, 400, 168),
    );
  });

  // An exact guess spares the window a resize right after it was shown.
  testWidgets(
    'the first guess is the height at the default text size',
    (tester) async {
      final popover = await fitWindow(
        tester,
        samplePopover(EnginePhase.focusing, owl),
        alignment: Alignment.topRight,
        textScale: 1,
      );
      expect(popover.height.ceil(), WindowSizes.popover.height);
      final card = await fitWindow(
        tester,
        sampleCard(runningCard, owl),
        alignment: Alignment.bottomRight,
        textScale: 1,
      );
      expect(card.height.ceil(), WindowSizes.card.height);
    },
    // Buttons are less tall on desktop platforms.
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  test('settings window is 560x640 as in D4', () {
    expect(WindowSizes.of(WindowMode.settings), const Size(560, 640));
  });
}
