import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// The raised card the popover and the break card are drawn on:
/// `surface-raised`, `radius-lg`, padding `space-4`.
///
/// Its edge depends on the platform. On Linux the card sits on a transparent
/// X11 window, where translucent pixels reached the screen as an opaque dark
/// band (dark theme) or not at all (light theme), so there is no shadow and a
/// stronger border carries the edge. Elsewhere a soft shadow in the `shadow`
/// token, dark in both themes, lifts the card, with a `line` border.
class SurfaceCard extends StatelessWidget {
  /// Creates the card with a fixed content [width].
  const new({required this.width, required this.child, super.key});

  /// Room around the card for its shadow; the window is this much larger on
  /// every side and transparent there (and lets clicks through).
  static const double shadowMargin = WeitblickSpacing.space4;

  /// Opacity of the `ink-muted` border that carries the edge without a shadow.
  static const double edgeAlpha = 0.5;

  /// Opacity of the soft shadow.
  static const double shadowAlpha = 0.16;

  /// Width of the card itself.
  final double width;

  /// Content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.weitblickColors;
    final softShadow = defaultTargetPlatform != TargetPlatform.linux;
    return Padding(
      padding: const EdgeInsets.all(shadowMargin),
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          width: width,
          padding: const EdgeInsets.all(WeitblickSpacing.space4),
          decoration: BoxDecoration(
            color: colors.surfaceRaised,
            border: Border.all(
              color: softShadow ? colors.line : colors.inkMuted.withValues(alpha: edgeAlpha),
            ),
            borderRadius: BorderRadius.circular(WeitblickRadii.lg),
            boxShadow: softShadow
                ? [
                    BoxShadow(
                      color: colors.shadow.withValues(alpha: shadowAlpha),
                      blurRadius: WeitblickSpacing.space3,
                      offset: const Offset(0, WeitblickSpacing.space1),
                    ),
                  ]
                : null,
          ),
          child: child,
        ),
      ),
    );
  }
}
