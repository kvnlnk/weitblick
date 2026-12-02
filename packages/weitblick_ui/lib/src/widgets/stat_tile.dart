import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/src/theme.dart';
import 'package:weitblick_ui/src/tokens.g.dart';

/// A small tile with a number in mono and a label below, e.g. "14" / "Pausen heute".
class StatTile extends StatelessWidget {
  /// Creates a tile.
  const new({required this.value, required this.label, super.key, this.unit});

  /// The number, already formatted (e.g. "14" or "4:52").
  final String value;

  /// Optional unit after the number (e.g. "Std."), in the `label` style, so
  /// only the digits are mono.
  final String? unit;

  /// The caption below the number.
  final String label;

  /// Text style of the number: `timer-sm` (mono) at 22 px, per design/screens.md D2.
  static final TextStyle valueStyle = WeitblickTextStyles.timerSm.copyWith(
    fontSize: 22,
    height: 28 / 22,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.weitblickColors;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.line),
          borderRadius: BorderRadius.circular(WeitblickRadii.md),
        ),
        child: Padding(
          padding: const EdgeInsets.all(WeitblickSpacing.space3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: value,
                      style: valueStyle.copyWith(color: colors.ink),
                    ),
                    if (unit case final unit?)
                      TextSpan(
                        text: ' $unit',
                        style: WeitblickTextStyles.label.copyWith(color: colors.ink),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: WeitblickSpacing.space1),
              Text(label, style: WeitblickTextStyles.label.copyWith(color: colors.inkMuted)),
            ],
          ),
        ),
      ),
    );
  }
}
