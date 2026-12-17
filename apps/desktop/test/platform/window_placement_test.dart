import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/platform/window_placement.dart';

void main() {
  const display = Rect.fromLTWH(0, 0, 1920, 1080);
  const popover = Size(372, 560);
  const card = Size(432, 232);
  const m = WindowPlacement.margin;

  group('popover', () {
    test('GNOME: top panel, top right corner below it', () {
      const work = Rect.fromLTRB(0, 32, 1920, 1080);
      final p = WindowPlacement.popover(popover, display, work, fallback: PanelEdge.bottom);
      expect(p.edge, PanelEdge.top);
      expect(p.bounds, const Rect.fromLTWH(1920 - 372 - m, 32 + m, 372, 560));
    });

    test('KDE: bottom panel, bottom right corner above it', () {
      const work = Rect.fromLTRB(0, 0, 1920, 1036);
      final p = WindowPlacement.popover(popover, display, work, fallback: PanelEdge.top);
      expect(p.edge, PanelEdge.bottom);
      expect(p.bounds, const Rect.fromLTWH(1920 - 372 - m, 1036 - 560 - m, 372, 560));
    });

    test('no or two panels: the fallback edge decides', () {
      expect(
        WindowPlacement.popover(popover, display, display, fallback: PanelEdge.top).edge,
        PanelEdge.top,
      );
      const both = Rect.fromLTRB(0, 32, 1920, 1040);
      expect(
        WindowPlacement.popover(popover, display, both, fallback: PanelEdge.bottom).edge,
        PanelEdge.bottom,
      );
    });

    group('Windows: next to the tray icon', () {
      const work = Rect.fromLTRB(0, 0, 1920, 1032);
      Rect at(double x, {double y = 1044}) => WindowPlacement.popover(
        popover,
        display,
        work,
        fallback: PanelEdge.bottom,
        anchor: Rect.fromLTWH(x, y, 24, 24),
      ).bounds;

      test('centered on the icon where there is room', () {
        expect(at(1400).center.dx, 1412);
        expect(at(1400).bottom, 1032 - m);
      });

      test('kept on the screen at both ends', () {
        expect(at(1860).right, 1920 - m);
        expect(at(20).left, m);
      });

      test('an icon on another display is ignored', () {
        expect(at(2400).right, 1920 - m);
      });
    });

    test('on a second display to the left of the primary one', () {
      const left = Rect.fromLTWH(-1280, 0, 1280, 1024);
      const work = Rect.fromLTRB(-1280, 28, 0, 1024);
      final p = WindowPlacement.popover(popover, left, work, fallback: PanelEdge.top);
      expect(p.bounds.right, -m);
      expect(p.bounds.top, 28 + m);
    });
  });

  test('card: bottom right above the taskbar', () {
    const work = Rect.fromLTRB(0, 0, 1920, 1036);
    expect(
      WindowPlacement.card(card, work),
      const Rect.fromLTWH(1920 - 432 - m, 1036 - 232 - m, 432, 232),
    );
  });

  test('settings: centered', () {
    const work = Rect.fromLTRB(0, 32, 1920, 1080);
    final r = WindowPlacement.centered(const Size(560, 640), work);
    expect(r.center, work.center);
  });

  test('a window larger than the work area keeps its top left corner visible', () {
    const work = Rect.fromLTWH(0, 0, 300, 200);
    final r = WindowPlacement.centered(const Size(560, 640), work);
    expect(r.topLeft, Offset.zero);
  });

  group('content taller than the work area is capped to it', () {
    const work = Rect.fromLTRB(0, 32, 1366, 768);
    const tall = Size(372, 900);

    test('popover', () {
      final p = WindowPlacement.popover(tall, display, work, fallback: PanelEdge.bottom);
      expect(p.bounds, const Rect.fromLTRB(1366 - 372 - m, 32, 1366 - m, 768));
    });

    test('card', () {
      final r = WindowPlacement.card(const Size(432, 900), work);
      expect(r, const Rect.fromLTRB(1366 - 432 - m, 32, 1366 - m, 768));
    });

    test('wider than the work area too', () {
      const small = Rect.fromLTWH(0, 0, 300, 200);
      expect(WindowPlacement.card(card, small), small);
    });
  });
}
