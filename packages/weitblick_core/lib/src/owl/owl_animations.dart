import 'dart:convert';

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

/// The owl's still poses, each a single frame of the sprite sheet.
///
/// The names match the `eyes` values in `weitblick-owl-animations.json`.
enum OwlPose {
  /// Looks down at the screen: the focus phase.
  focus,

  /// Looks sideways into the distance: the reminder and the break.
  far,

  /// Eyes closed: paused, quiet hours, empty states.
  blink,

  /// Looks straight ahead.
  center,

  /// Looks to the left.
  left,

  /// Looks up.
  up,
}

/// One 20x20 frame of the sprite sheet, as described in the animations JSON.
@immutable
final class OwlFrame {
  /// Creates a frame description.
  const new({
    required this.index,
    required this.eyes,
    this.dy = 0,
    this.wings = false,
    this.ears = false,
    this.sparkle = false,
  });

  /// Position in the sprite sheet (0-based, left to right).
  final int index;

  /// Eye state, e.g. `focus`, `far`, `blink`, `wink`, `back`.
  final String eyes;

  /// Vertical offset of the body in sprite pixels (negative is up).
  final int dy;

  /// Wings spread.
  final bool wings;

  /// Ear tufts raised.
  final bool ears;

  /// Sparkles around the owl.
  final bool sparkle;

  /// True if the frame shows only an eye state, without movement or extras.
  bool get isPlain => dy == 0 && !wings && !ears && !sparkle;
}

/// One step of an animation: show [frame] for [duration].
@immutable
final class OwlFrameStep {
  /// Creates a step.
  const new(this.frame, this.duration);

  /// Sprite sheet index.
  final int frame;

  /// How long the frame is shown.
  final Duration duration;

  @override
  bool operator ==(Object other) =>
      other is OwlFrameStep && other.frame == frame && other.duration == duration;

  @override
  int get hashCode => Object.hash(frame, duration);

  @override
  String toString() => 'OwlFrameStep($frame, ${duration.inMilliseconds} ms)';
}

/// A named owl animation: a sequence of frames with durations.
@immutable
final class OwlAnimation {
  /// Creates an animation from a non-empty list of [steps].
  new(this.name, List<OwlFrameStep> steps)
    : assert(steps.isNotEmpty, 'an animation needs at least one step'),
      steps = List.unmodifiable(steps),
      totalDuration = steps.fold(Duration.zero, (sum, s) => sum + s.duration);

  /// Code identifier, e.g. `lookAround`.
  final String name;

  /// The frames in playback order.
  final List<OwlFrameStep> steps;

  /// Sum of all step durations.
  final Duration totalDuration;

  /// Sprite index of the first step.
  int get firstFrame => steps.first.frame;

  /// Sprite index of the last step.
  int get lastFrame => steps.last.frame;

  /// Sprite index shown [elapsed] after the start of a single run.
  ///
  /// Before the start this is the first frame; at or after [totalDuration] it
  /// stays on the last frame (a finished one-shot animation holds its end).
  int frameAt(Duration elapsed) {
    var end = Duration.zero;
    for (final step in steps) {
      end += step.duration;
      if (elapsed < end) return step.frame;
    }
    return lastFrame;
  }

  /// Sprite index shown [elapsed] after the start when playing in a loop.
  int loopFrameAt(Duration elapsed) {
    final total = totalDuration.inMicroseconds;
    if (total == 0) return firstFrame;
    return frameAt(Duration(microseconds: elapsed.inMicroseconds % total));
  }
}

/// Everything in `weitblick-owl-animations.json`: frames, animations and the
/// selection weights for breaks.
@immutable
final class OwlAnimationSet {
  /// Creates the set. Use [parse] to read the JSON.
  new({
    required this.frameSize,
    required this.sprite,
    required List<OwlFrame> frames,
    required Map<String, OwlAnimation> animations,
    required Map<String, int> weights,
  }) : frames = List.unmodifiable(frames),
       animations = Map.unmodifiable(animations),
       weights = Map.unmodifiable(weights);

  /// Name of the animation played after a completed break.
  static const celebrate = 'celebrate';

  /// Edge length of one square frame in sprite pixels.
  final int frameSize;

  /// File name of the sprite sheet.
  final String sprite;

  /// All frames, indexed by their position in the sprite sheet.
  final List<OwlFrame> frames;

  /// All animations by name.
  final Map<String, OwlAnimation> animations;

  /// Selection weights for break animations by name.
  final Map<String, int> weights;

  /// Number of frames in the sprite sheet.
  int get frameCount => frames.length;

  /// The animation called [name]. Throws [ArgumentError] if there is none.
  OwlAnimation animation(String name) =>
      animations[name] ?? (throw ArgumentError.value(name, 'name', 'unknown owl animation'));

  /// Sprite index of the still [pose]: the first plain frame with those eyes.
  int frameOf(OwlPose pose) {
    final frame = frames.firstWhereOrNull((f) => f.eyes == pose.name && f.isPlain);
    if (frame == null) throw StateError('no plain frame for pose ${pose.name}');
    return frame.index;
  }

  /// Parses the contents of `weitblick-owl-animations.json`.
  ///
  /// Throws [FormatException] if the JSON is malformed or inconsistent (frame
  /// indices out of range, weights for unknown animations, missing poses).
  static OwlAnimationSet parse(String source) => _fromJson(_map(jsonDecode(source), 'root'));

  static OwlAnimationSet _fromJson(Map<String, Object?> json) {
    final frameSize = _int(json['frameSize'], 'frameSize');
    final sprite = json['sprite'];
    if (sprite is! String) throw const FormatException('sprite must be a string');

    final rawFrames = _list(json['frames'], 'frames');
    final frames = [for (final (i, raw) in rawFrames.indexed) _frame(i, _map(raw, 'frames[$i]'))];
    final frameCount = json['frameCount'];
    if (frameCount != null && frameCount != frames.length) {
      throw FormatException('frameCount $frameCount does not match ${frames.length} frames');
    }

    final rawAnimations = _map(json['animations'], 'animations');
    final animations = <String, OwlAnimation>{
      for (final MapEntry(:key, :value) in rawAnimations.entries)
        key: OwlAnimation(key, [
          for (final (i, raw) in _nonEmptyList(value, key).indexed)
            _step(_map(raw, '$key[$i]'), frames.length, '$key[$i]'),
        ]),
    };

    final selection = _map(json['selection'], 'selection');
    final rawWeights = _map(selection['weights'], 'selection.weights');
    final weights = <String, int>{
      for (final MapEntry(:key, :value) in rawWeights.entries) key: _int(value, 'weight of $key'),
    };
    for (final MapEntry(:key, :value) in weights.entries) {
      if (!animations.containsKey(key)) throw FormatException('weight for unknown animation $key');
      if (value < 0) throw FormatException('negative weight for $key');
    }

    final set = OwlAnimationSet(
      frameSize: frameSize,
      sprite: sprite,
      frames: frames,
      animations: animations,
      weights: weights,
    );
    for (final pose in OwlPose.values) {
      if (!frames.any((f) => f.eyes == pose.name && f.isPlain)) {
        throw FormatException('no plain frame for pose ${pose.name}');
      }
    }
    return set;
  }

  static OwlFrame _frame(int index, Map<String, Object?> json) {
    final eyes = json['eyes'];
    if (eyes is! String) throw FormatException('frames[$index].eyes must be a string');
    return OwlFrame(
      index: index,
      eyes: eyes,
      dy: json['dy'] == null ? 0 : _int(json['dy'], 'frames[$index].dy'),
      wings: json['wings'] == true,
      ears: json['ears'] == true,
      sparkle: json['sparkle'] == true,
    );
  }

  static OwlFrameStep _step(Map<String, Object?> json, int frameCount, String where) {
    final frame = _int(json['frame'], '$where.frame');
    final ms = _int(json['ms'], '$where.ms');
    if (frame < 0 || frame >= frameCount) {
      throw FormatException('$where: frame $frame out of range');
    }
    if (ms <= 0) throw FormatException('$where: ms must be positive');
    return OwlFrameStep(frame, Duration(milliseconds: ms));
  }

  static Map<String, Object?> _map(Object? value, String what) =>
      value is Map<String, Object?> ? value : throw FormatException('$what must be an object');

  static List<Object?> _list(Object? value, String what) =>
      value is List<Object?> ? value : throw FormatException('$what must be a list');

  static List<Object?> _nonEmptyList(Object? value, String what) {
    final list = _list(value, what);
    if (list.isEmpty) throw FormatException('$what must not be empty');
    return list;
  }

  static int _int(Object? value, String what) =>
      value is int ? value : throw FormatException('$what must be an integer');
}
