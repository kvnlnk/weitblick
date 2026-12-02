import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// A [TextButton] whose label lines up with the content edge it sits at,
/// instead of being indented by the button's own padding.
///
/// The button is shifted outwards by its horizontal padding (`space-3` in the
/// Weitblick theme); its hover and focus highlight reach into the card
/// padding, its touch target stays the same.
class FlushTextButton extends StatelessWidget {
  /// Creates the button at the start or the end edge.
  const new({required this.onPressed, required this.label, required this.atEnd, super.key});

  /// Called when the button is pressed.
  final VoidCallback onPressed;

  /// Visible text.
  final String label;

  /// Whether the button sits at the end edge (right in German) or the start.
  final bool atEnd;

  /// Horizontal padding of text buttons in the Weitblick theme.
  static const double inset = WeitblickSpacing.space3;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final outwards = atEnd != rtl ? inset : -inset;
    return Align(
      alignment: atEnd ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
      child: Transform.translate(
        offset: Offset(outwards, 0),
        child: TextButton(onPressed: onPressed, child: Text(label)),
      ),
    );
  }
}
