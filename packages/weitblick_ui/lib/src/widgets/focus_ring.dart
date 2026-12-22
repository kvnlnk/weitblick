import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/src/theme.dart';
import 'package:weitblick_ui/src/tokens.g.dart';

/// Metrics of the keyboard focus ring (`focus-ring` in design/tokens.json).
abstract final class FocusRingMetrics {
  /// Stroke width of the ring.
  static const double width = 2;

  /// Gap in `surface` between the control and the ring.
  static const double gap = 2;

  /// How far the ring reaches beyond the control.
  static const double extent = width + gap;
}

/// Whether focus is shown at all: after key or mouse input, not after touch.
bool get _showsFocus => FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

void _paintFocusRing(Canvas canvas, RRect control, {required Color ring, required Color gap}) {
  final paint = Paint()..style = PaintingStyle.stroke;
  canvas
    ..drawRRect(
      control.inflate(FocusRingMetrics.gap / 2),
      paint
        ..color = gap
        ..strokeWidth = FocusRingMetrics.gap,
    )
    ..drawRRect(
      control.inflate(FocusRingMetrics.gap + FocusRingMetrics.width / 2),
      paint
        ..color = ring
        ..strokeWidth = FocusRingMetrics.width,
    );
}

/// The shape of a keyboard-focused button or chip: a rounded rectangle with
/// the focus ring around it. The ring takes no space in the layout.
class FocusRingBorder extends RoundedRectangleBorder {
  /// Creates the shape with the ring in [ringColor] and the gap in [gapColor].
  const new({required this.ringColor, required this.gapColor, super.borderRadius, super.side});

  /// This shape while a control has keyboard focus, otherwise [unfocused]
  /// (`null` keeps the Material default).
  static OutlinedBorder? resolve(
    Set<WidgetState> states,
    WeitblickColors colors, {
    required double radius,
    OutlinedBorder? unfocused,
  }) => states.contains(WidgetState.focused) && _showsFocus
      ? FocusRingBorder(
          ringColor: colors.focusRing,
          gapColor: colors.surface,
          borderRadius: BorderRadius.circular(radius),
        )
      : unfocused;

  /// Color of the ring.
  final Color ringColor;

  /// Color of the gap.
  final Color gapColor;

  @override
  FocusRingBorder copyWith({BorderSide? side, BorderRadiusGeometry? borderRadius}) =>
      FocusRingBorder(
        ringColor: ringColor,
        gapColor: gapColor,
        side: side ?? this.side,
        borderRadius: borderRadius ?? this.borderRadius,
      );

  @override
  FocusRingBorder scale(double t) => copyWith(side: side.scale(t), borderRadius: borderRadius * t);

  // Focus shows at once instead of fading in with the shape animation.
  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => this;

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    super.paint(canvas, rect, textDirection: textDirection);
    final control = borderRadius.resolve(textDirection).toRRect(rect).scaleRadii();
    _paintFocusRing(canvas, control, ring: ringColor, gap: gapColor);
  }

  @override
  bool operator ==(Object other) =>
      super == other &&
      other is FocusRingBorder &&
      other.ringColor == ringColor &&
      other.gapColor == gapColor;

  @override
  int get hashCode => Object.hash(super.hashCode, ringColor, gapColor);
}

/// Draws the keyboard focus ring around the focused control inside [child].
///
/// For controls whose theme has no focus shape: sliders, list tiles and the
/// segments of a `SegmentedButton`. Buttons and chips get their ring from the
/// theme. The ring is painted over [child] and takes no space in the layout.
class KeyboardFocusRing extends SingleChildRenderObjectWidget {
  /// Creates the ring for the control(s) in [child].
  const new({required Widget super.child, super.key, this.inset = EdgeInsets.zero});

  /// Empty touch area of the control that the ring leaves out, so it does not
  /// cover a label right next to it.
  final EdgeInsets inset;

  @override
  RenderObject createRenderObject(BuildContext context) {
    final colors = context.weitblickColors;
    return _RenderFocusRing(colors.focusRing, colors.surface, inset);
  }

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) {
    final colors = context.weitblickColors;
    (renderObject as _RenderFocusRing).update(colors.focusRing, colors.surface, inset);
  }
}

class _RenderFocusRing extends RenderProxyBox {
  new(this._ring, this._gap, this._inset);

  Color _ring;
  Color _gap;
  EdgeInsets _inset;

  void update(Color ring, Color gap, EdgeInsets inset) {
    if (ring == _ring && gap == _gap && inset == _inset) return;
    _ring = ring;
    _gap = gap;
    _inset = inset;
    markNeedsPaint();
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    FocusManager.instance
      ..addListener(markNeedsPaint)
      ..addHighlightModeListener(_highlightModeChanged);
  }

  @override
  void detach() {
    FocusManager.instance
      ..removeListener(markNeedsPaint)
      ..removeHighlightModeListener(_highlightModeChanged);
    super.detach();
  }

  void _highlightModeChanged(FocusHighlightMode _) => markNeedsPaint();

  /// The focused control, if it is inside this widget.
  RenderBox? get _focusedControl {
    if (!_showsFocus) return null;
    final focused = FocusManager.instance.primaryFocus?.context?.findRenderObject();
    if (focused is! RenderBox || !focused.hasSize) return null;
    for (var node = focused.parent; node != null; node = node.parent) {
      if (node == this) return focused;
    }
    return null;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    super.paint(context, offset);
    final control = _focusedControl;
    if (control == null) return;
    final rect = MatrixUtils.transformRect(
      control.getTransformTo(this),
      Offset.zero & control.size,
    );
    _paintFocusRing(
      context.canvas,
      RRect.fromRectAndRadius(
        _inset.deflateRect(rect).shift(offset),
        const Radius.circular(WeitblickRadii.md),
      ),
      ring: _ring,
      gap: _gap,
    );
  }
}

/// Keeps the whole focus ring visible when keyboard focus moves inside a
/// scroll view, which by itself only reveals the control and cuts the ring off.
///
/// Place it around the scroll view or its content.
class FocusRingReveal extends StatefulWidget {
  /// Creates the wrapper.
  const new({required this.child, super.key});

  /// The scroll view or its content.
  final Widget child;

  @override
  State<FocusRingReveal> createState() => _FocusRingRevealState();
}

class _FocusRingRevealState extends State<FocusRingReveal> {
  final FocusNode _node = FocusNode(
    debugLabel: 'FocusRingReveal',
    canRequestFocus: false,
    skipTraversal: true,
  );

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addListener(_focusMoved);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_focusMoved);
    _node.dispose();
    super.dispose();
  }

  void _focusMoved() {
    if (!_node.hasFocus || !_showsFocus) return;
    // After layout, so the position is current.
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        if (!mounted || !_node.hasFocus) return;
        final control = FocusManager.instance.primaryFocus?.context?.findRenderObject();
        if (control is! RenderBox || !control.hasSize) return;
        control.showOnScreen(rect: (Offset.zero & control.size).inflate(FocusRingMetrics.extent));
      })
      ..ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _node, includeSemantics: false, child: widget.child);
}
