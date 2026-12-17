import 'dart:math' as math;
import 'dart:ui';

import 'package:weitblick_desktop/src/platform/ports.dart';

/// Where a window of a given mode goes on a display.
typedef Placement = ({Rect bounds, PanelEdge edge});

/// Computes window positions from a display's bounds and work area.
///
/// Linux panels do not report the tray icon's position, so the popover goes
/// to the right corner on the side where the work area is cut off by a panel.
/// On Windows the icon's position is known and the popover opens next to it.
abstract final class WindowPlacement {
  /// Gap between the window and the screen edge or panel.
  static const double margin = 8;

  /// Which edge a panel occupies: the side where the work area is smaller
  /// than the display. Falls back to [fallback] if both or neither are.
  static PanelEdge panelEdge(Rect display, Rect workArea, {required PanelEdge fallback}) {
    final top = workArea.top > display.top;
    final bottom = workArea.bottom < display.bottom;
    if (top && !bottom) return PanelEdge.top;
    if (bottom && !top) return PanelEdge.bottom;
    return fallback;
  }

  /// The popover of [size] next to the panel, no larger than [workArea] (the
  /// content scrolls then, see `FitContent`): centered on the tray icon at
  /// [anchor] as far as the margin allows, in the right corner without one.
  static Placement popover(
    Size size,
    Rect display,
    Rect workArea, {
    required PanelEdge fallback,
    Rect? anchor,
  }) {
    final capped = _cap(size, workArea);
    final edge = panelEdge(display, workArea, fallback: fallback);
    final right = workArea.right - capped.width - margin;
    // An icon on another display is no help.
    final left = anchor == null || !display.overlaps(anchor)
        ? right
        : math.max(workArea.left + margin, math.min(anchor.center.dx - capped.width / 2, right));
    final top = edge == PanelEdge.top
        ? workArea.top + margin
        : workArea.bottom - capped.height - margin;
    return (bounds: _fit(Offset(left, top) & capped, workArea), edge: edge);
  }

  /// The break card of [size] in the bottom right corner, above the taskbar,
  /// no larger than [workArea] (the content scrolls then, see `FitContent`).
  static Rect card(Size size, Rect workArea) {
    final capped = _cap(size, workArea);
    return _fit(
      Offset(workArea.right - capped.width - margin, workArea.bottom - capped.height - margin) &
          capped,
      workArea,
    );
  }

  /// The settings window of [size], centered in the work area.
  static Rect centered(Size size, Rect workArea) => _fit(
    Rect.fromCenter(center: workArea.center, width: size.width, height: size.height),
    workArea,
  );

  /// [size], shrunk to fit into [area].
  static Size _cap(Size size, Rect area) =>
      Size(math.min(size.width, area.width), math.min(size.height, area.height));

  /// Moves [r] into [area] where possible (the top left wins if it is too big).
  static Rect _fit(Rect r, Rect area) {
    final dx = r.right > area.right ? area.right - r.right : 0.0;
    final dy = r.bottom > area.bottom ? area.bottom - r.bottom : 0.0;
    var moved = r.shift(Offset(dx, dy));
    if (moved.left < area.left) moved = moved.shift(Offset(area.left - moved.left, 0));
    if (moved.top < area.top) moved = moved.shift(Offset(0, area.top - moved.top));
    return moved;
  }
}
