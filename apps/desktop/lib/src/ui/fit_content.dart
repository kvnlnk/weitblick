import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// Lays out [child] at its natural size, independent of the window size, and
/// reports that size through [onSize] after the frame.
///
/// The popover and the break card windows follow their content: the window is
/// resized to the reported size, so larger system text never cuts the content
/// off and no transparent area is left over. Until the window has caught up,
/// [child] sits at [alignment] (the corner the window is anchored at) and may
/// be clipped by the window, but never overflows.
///
/// The window never grows past the work area: if [child] is taller (very large
/// system text on a small screen), it scrolls, so every control stays
/// reachable. The reported size is still the natural one.
class FitContent extends StatelessWidget {
  /// Creates the wrapper.
  const new({required this.alignment, required this.onSize, required this.child, super.key});

  /// Where [child] sits while the window is larger or smaller than it.
  final AlignmentGeometry alignment;

  /// Called with the size of [child] whenever it changes.
  final ValueChanged<Size> onSize;

  /// The window content.
  final Widget child;

  @override
  Widget build(BuildContext context) => OverflowBox(
    alignment: alignment,
    minWidth: 0,
    minHeight: 0,
    maxWidth: double.infinity,
    child: SingleChildScrollView(
      child: FocusRingReveal(
        child: _SizeReporter(onSize: onSize, child: child),
      ),
    ),
  );
}

class _SizeReporter extends SingleChildRenderObjectWidget {
  const new({required this.onSize, super.child});

  final ValueChanged<Size> onSize;

  @override
  _RenderSizeReporter createRenderObject(BuildContext context) => _RenderSizeReporter(onSize);

  @override
  void updateRenderObject(BuildContext context, _RenderSizeReporter renderObject) =>
      renderObject.onSize = onSize;
}

class _RenderSizeReporter extends RenderProxyBox {
  new(this.onSize);

  ValueChanged<Size> onSize;
  Size? _reported;
  bool _scheduled = false;

  @override
  void performLayout() {
    super.performLayout();
    if (size == _reported || _scheduled) return;
    _scheduled = true;
    // Not during layout: the callback may resize the window.
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!attached || !hasSize || size == _reported) return;
      _reported = size;
      onSize(size);
    });
  }
}
