import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// The raised card the popover and the break card are drawn on:
/// `surface-raised`, border `line`, `radius-lg`, padding `space-4`, soft shadow.
class SurfaceCard extends StatelessWidget {
  /// Creates the card with a fixed content [width].
  const new({required this.width, required this.child, super.key});

  /// Room around the card for its shadow; the window is this much larger on
  /// every side and transparent there.
  static const double shadowMargin = WeitblickSpacing.space4;

  /// Width of the card itself.
  final double width;

  /// Content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.weitblickColors;
    return Padding(
      padding: const EdgeInsets.all(shadowMargin),
      child: Material(
        type: MaterialType.transparency,
        child: Container(
          width: width,
          padding: const EdgeInsets.all(WeitblickSpacing.space4),
          decoration: BoxDecoration(
            color: colors.surfaceRaised,
            border: Border.all(color: colors.line),
            borderRadius: BorderRadius.circular(WeitblickRadii.lg),
            boxShadow: [
              BoxShadow(
                color: colors.ink.withValues(alpha: 0.12),
                blurRadius: WeitblickSpacing.space3,
                offset: const Offset(0, WeitblickSpacing.space1),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
