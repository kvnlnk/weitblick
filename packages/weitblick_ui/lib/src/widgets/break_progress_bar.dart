import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/src/theme.dart';
import 'package:weitblick_ui/src/tokens.g.dart';

/// The linear progress bar of a running break, with the remaining time on the right.
///
/// Part of the break UI, so it defaults to `horizon` on `horizon-soft`.
class BreakProgressBar extends StatelessWidget {
  /// Creates a bar showing [value] between 0 and 1.
  const new({
    required this.value,
    super.key,
    this.remaining,
    this.height = 8,
    this.color,
    this.trackColor,
    this.semanticsLabel,
  });

  /// Progress from 0 to 1; values outside are clamped.
  final double value;

  /// Remaining time shown next to the bar in mono, e.g. "0:14". Hidden when null.
  final String? remaining;

  /// Bar thickness in logical pixels.
  final double height;

  /// Fill color; defaults to `horizon`.
  final Color? color;

  /// Track color; defaults to `horizon-soft`.
  final Color? trackColor;

  /// Label for screen readers, e.g. "Break".
  final String? semanticsLabel;

  /// Text style of the remaining time: `timer-sm` (mono) at 16 px, per design/screens.md D3.
  static final TextStyle remainingStyle = WeitblickTextStyles.timerSm.copyWith(
    fontSize: 16,
    height: 20 / 16,
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.weitblickColors;
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    final radius = BorderRadius.circular(WeitblickRadii.full);
    final bar = SizedBox(
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(color: trackColor ?? colors.horizonSoft, borderRadius: radius),
        child: FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: v,
          child: DecoratedBox(
            decoration: BoxDecoration(color: color ?? colors.horizon, borderRadius: radius),
          ),
        ),
      ),
    );

    return Semantics(
      label: semanticsLabel,
      value: remaining ?? '${(v * 100).round()} %',
      child: ExcludeSemantics(
        child: Row(
          children: [
            Expanded(child: bar),
            if (remaining != null) ...[
              const SizedBox(width: WeitblickSpacing.space3),
              Text(remaining!, style: remainingStyle.copyWith(color: colors.ink)),
            ],
          ],
        ),
      ),
    );
  }
}
