import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/src/theme.dart';

/// Shapes available as [WeitblickLineIcon].
enum WeitblickLineIconShape {
  /// A smartphone.
  phone,

  /// A desktop monitor.
  monitor,

  /// A chevron pointing down (expand; rotate it by half a turn for collapse).
  chevronDown,
}

/// A 24 px line icon in the brand style: 1.75 px stroke, round caps, current icon color.
///
/// Painted in code, so no icon font is needed and the look matches the brand book.
class WeitblickLineIcon extends StatelessWidget {
  /// Creates an icon.
  const new(this.shape, {super.key, this.size = 24, this.color, this.semanticLabel});

  /// What to draw.
  final WeitblickLineIconShape shape;

  /// Edge length in logical pixels; strokes scale with it.
  final double size;

  /// Stroke color; defaults to the ambient [IconTheme] color.
  final Color? color;

  /// Label for screen readers; the icon is decorative when null.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final paintColor = color ?? IconTheme.of(context).color ?? context.weitblickColors.ink;
    final icon = SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _LineIconPainter(shape, paintColor)),
    );
    if (semanticLabel == null) return ExcludeSemantics(child: icon);
    return Semantics(label: semanticLabel, image: true, child: icon);
  }
}

class _LineIconPainter extends CustomPainter {
  new(this.shape, this.color);

  final WeitblickLineIconShape shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    // Drawn on a 24x24 grid like Lucide, then scaled.
    final s = size.shortestSide / 24;
    canvas.scale(s);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    switch (shape) {
      case WeitblickLineIconShape.phone:
        canvas
          ..drawRRect(RRect.fromLTRBR(6, 2.5, 18, 21.5, const Radius.circular(2.5)), paint)
          ..drawLine(const Offset(11, 18), const Offset(13, 18), paint);
      case WeitblickLineIconShape.monitor:
        canvas
          ..drawRRect(RRect.fromLTRBR(2.5, 3.5, 21.5, 16, const Radius.circular(2)), paint)
          ..drawLine(const Offset(8, 20.5), const Offset(16, 20.5), paint)
          ..drawLine(const Offset(12, 16), const Offset(12, 20.5), paint);
      case WeitblickLineIconShape.chevronDown:
        canvas.drawPath(
          Path()
            ..moveTo(6, 9)
            ..lineTo(12, 15)
            ..lineTo(18, 9),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(_LineIconPainter old) => old.shape != shape || old.color != color;
}
