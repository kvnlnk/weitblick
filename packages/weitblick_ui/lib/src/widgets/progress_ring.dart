import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/src/theme.dart';

/// A circular progress ring with round caps and an optional [child] in the center.
///
/// Fills clockwise from the top. Defaults: `pine` on `pine-soft`.
class ProgressRing extends StatelessWidget {
  /// Creates a ring showing [value] between 0 and 1.
  const new({
    required this.value,
    super.key,
    this.size = 112,
    this.strokeWidth = 10,
    this.color,
    this.trackColor,
    this.child,
    this.semanticsLabel,
    this.semanticsValue,
  });

  /// Progress from 0 (empty) to 1 (full); values outside are clamped.
  final double value;

  /// Outer diameter in logical pixels.
  final double size;

  /// Thickness of track and arc.
  final double strokeWidth;

  /// Color of the filled arc; defaults to `pine`.
  final Color? color;

  /// Color of the track; defaults to `pine-soft`.
  final Color? trackColor;

  /// Widget in the center, e.g. the remaining time or the owl.
  final Widget? child;

  /// Label for screen readers, e.g. "Time until the next break".
  final String? semanticsLabel;

  /// Value for screen readers; defaults to the percentage.
  final String? semanticsValue;

  @override
  Widget build(BuildContext context) {
    final colors = context.weitblickColors;
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return Semantics(
      label: semanticsLabel,
      value: semanticsValue ?? '${(v * 100).round()} %',
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(
            value: v,
            strokeWidth: strokeWidth,
            color: color ?? colors.pine,
            trackColor: trackColor ?? colors.pineSoft,
          ),
          child: child == null ? null : Center(child: child),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  new({
    required this.value,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  final double value;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - strokeWidth) / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..isAntiAlias = true;

    canvas.drawCircle(center, radius, paint..color = trackColor);
    if (value <= 0) return;
    paint
      ..color = color
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromCircle(center: center, radius: radius);
    if (value >= 1) {
      canvas.drawCircle(center, radius, paint);
    } else {
      canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * value, false, paint);
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.strokeWidth != strokeWidth ||
      old.color != color ||
      old.trackColor != trackColor;
}
