import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_ui/src/owl/owl_assets.dart';

/// The pixel owl, drawn pixel-exact from the sprite sheet.
///
/// Shows either a still [pose] ([OwlSprite.pose]) or plays an [animation] by
/// name ([OwlSprite.animation]), in a loop or once with [onComplete] at the end.
///
/// The edge length is [size] rounded down to a whole multiple of the 20 px
/// frame in physical pixels (at least one), so every sprite pixel becomes an
/// equal square; frames are drawn with [FilterQuality.none].
///
/// When the platform asks to reduce motion ([MediaQuery.disableAnimationsOf]),
/// animations show the still frame "far" instead. A one-shot animation still
/// calls [onComplete] after its full duration, so sequences keep their timing.
///
/// Pass a localized [semanticLabel] (the owl is announced as an image);
/// without one it is treated as decoration and hidden from screen readers.
class OwlSprite extends StatefulWidget {
  /// Shows the still [pose].
  const new pose(OwlPose this.pose, {super.key, this.size = 80, this.semanticLabel, this.assets})
    : animation = null,
      loop = false,
      onComplete = null;

  /// Plays the animation called [animation] (e.g. `lookAround`, `celebrate`).
  ///
  /// With [loop] it repeats until the widget is removed; otherwise it plays
  /// once, holds the last frame and then calls [onComplete].
  const new animation(
    String this.animation, {
    super.key,
    this.loop = true,
    this.onComplete,
    this.size = 80,
    this.semanticLabel,
    this.assets,
  }) : pose = null;

  /// The still pose, or `null` when an animation plays.
  final OwlPose? pose;

  /// The animation name, or `null` for a still pose.
  final String? animation;

  /// Repeat the animation.
  final bool loop;

  /// Called once when a non-looping animation has played to its end.
  final VoidCallback? onComplete;

  /// Requested edge length in logical pixels, see [edgeFor].
  final double size;

  /// Localized description for screen readers.
  final String? semanticLabel;

  /// Preloaded assets; loaded from the asset bundle if `null`.
  final OwlAssets? assets;

  /// The edge length in logical pixels for a requested [size] at
  /// [devicePixelRatio]: a whole multiple of the frame size in physical pixels.
  static double edgeFor(double size, double devicePixelRatio, {int frameSize = 20}) {
    final scale = math.max(1, (size * devicePixelRatio / frameSize + 1e-9).floor());
    return scale * frameSize / devicePixelRatio;
  }

  @override
  State<OwlSprite> createState() => _OwlSpriteState();
}

class _OwlSpriteState extends State<OwlSprite> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    // Keep the real duration even when animations are disabled, so a one-shot
    // animation reports its end on time; reduced motion is handled below.
    animationBehavior: AnimationBehavior.preserve,
  )..addStatusListener(_onStatus);
  final ValueNotifier<int> _frame = ValueNotifier(0);

  OwlAssets? _loaded;
  bool _loading = false;
  bool _reduceMotion = false;
  bool _started = false;

  OwlAssets? get _assets => widget.assets ?? _loaded;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_showCurrentFrame);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final first = !_started;
    _started = true;
    if (widget.assets == null && _loaded == null && !_loading) unawaited(_load());
    // Other dependency changes (window size, theme) must not restart the owl.
    if (first || reduceMotion != _reduceMotion) {
      _reduceMotion = reduceMotion;
      _restart();
    }
  }

  @override
  void didUpdateWidget(OwlSprite oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.assets == null && _loaded == null && !_loading) unawaited(_load());
    if (oldWidget.animation != widget.animation ||
        oldWidget.loop != widget.loop ||
        oldWidget.pose != widget.pose ||
        oldWidget.assets != widget.assets) {
      _restart();
    }
  }

  Future<void> _load() async {
    _loading = true;
    try {
      final assets = await OwlAssets.load(DefaultAssetBundle.of(context));
      if (!mounted) return;
      setState(() => _loaded = assets);
      _restart();
    } finally {
      _loading = false;
    }
  }

  /// Starts the current animation from its beginning, or shows the pose.
  void _restart() {
    final set = _assets?.animations;
    if (set == null) return;
    _controller.stop();
    final name = widget.animation;
    if (name == null) {
      _frame.value = set.frameOf(widget.pose!);
      return;
    }
    final animation = set.animation(name);
    _controller
      ..duration = animation.totalDuration
      ..value = 0;
    _showCurrentFrame();
    if (widget.loop) {
      if (!_reduceMotion) _controller.repeat();
    } else {
      _controller.forward();
    }
  }

  void _showCurrentFrame() {
    final set = _assets?.animations;
    final name = widget.animation;
    if (set == null || name == null) return;
    if (_reduceMotion) {
      _frame.value = set.frameOf(OwlPose.far);
      return;
    }
    final animation = set.animation(name);
    final micros = (_controller.value * animation.totalDuration.inMicroseconds).round();
    _frame.value = animation.frameAt(Duration(microseconds: micros));
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !widget.loop) widget.onComplete?.call();
  }

  @override
  void dispose() {
    _controller.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final assets = _assets;
    final frameSize = assets?.animations.frameSize ?? 20;
    final dpr = MediaQuery.maybeDevicePixelRatioOf(context) ?? View.of(context).devicePixelRatio;
    // A parent that allows less than the requested size gets a smaller whole
    // multiple, centered, instead of a stretched owl.
    final Widget owl = LayoutBuilder(
      builder: (context, constraints) {
        final available = math.min(
          widget.size,
          math.min(constraints.maxWidth, constraints.maxHeight),
        );
        return Align(
          widthFactor: 1,
          heightFactor: 1,
          child: SizedBox.square(
            dimension: OwlSprite.edgeFor(available, dpr, frameSize: frameSize),
            child: assets == null
                ? null
                : CustomPaint(painter: OwlFramePainter(assets.sheet, _frame, frameSize)),
          ),
        );
      },
    );
    final label = widget.semanticLabel;
    if (label == null) return ExcludeSemantics(child: owl);
    return Semantics(label: label, image: true, child: owl);
  }
}

/// Paints one frame of the sprite sheet scaled to the canvas, pixel-exact.
///
/// Not exported from the package; public only so tests can read [frame].
@visibleForTesting
final class OwlFramePainter extends CustomPainter {
  /// Creates the painter; it repaints whenever [frameIndex] changes.
  new(this.sheet, this.frameIndex, this.frameSize) : super(repaint: frameIndex);

  /// The sprite sheet.
  final ui.Image sheet;

  /// Sprite index to paint.
  final ValueNotifier<int> frameIndex;

  /// Edge length of one frame in sheet pixels.
  final int frameSize;

  /// The sprite index currently painted.
  int get frame => frameIndex.value;

  @override
  void paint(Canvas canvas, Size size) {
    final s = frameSize.toDouble();
    final source = Rect.fromLTWH(frame * s, 0, s, s);
    final paint = Paint()
      ..filterQuality = FilterQuality.none
      ..isAntiAlias = false;
    canvas.drawImageRect(sheet, source, Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(OwlFramePainter oldDelegate) =>
      oldDelegate.sheet != sheet ||
      oldDelegate.frameIndex != frameIndex ||
      oldDelegate.frameSize != frameSize;
}
