import 'dart:ui';

import 'package:weitblick_desktop/src/platform/ports.dart';

/// Where a window of a given mode goes on a display.
typedef Placement = ({Rect bounds, PanelEdge edge});

/// Computes window positions from a display's bounds and work area.
///
/// Linux panels do not report the tray icon's position, so the popover goes
/// to the right corner on the side where the work area is cut off by a panel.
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

  /// The popover of [size] in the right corner next to the panel.
  static Placement popover(Size size, Rect display, Rect workArea, {required PanelEdge fallback}) {
    final edge = panelEdge(display, workArea, fallback: fallback);
    final left = workArea.right - size.width - margin;
    final top = edge == PanelEdge.top
        ? workArea.top + margin
        : workArea.bottom - size.height - margin;
    return (bounds: _fit(Offset(left, top) & size, workArea), edge: edge);
  }

  /// The break card of [size] in the bottom right corner, above the taskbar.
  static Rect card(Size size, Rect workArea) => _fit(
    Offset(workArea.right - size.width - margin, workArea.bottom - size.height - margin) & size,
    workArea,
  );

  /// The settings window of [size], centered in the work area.
  static Rect centered(Size size, Rect workArea) => _fit(
    Rect.fromCenter(center: workArea.center, width: size.width, height: size.height),
    workArea,
  );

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
