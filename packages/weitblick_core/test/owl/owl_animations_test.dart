import 'dart:convert';

import 'package:test/test.dart';
import 'package:weitblick_core/weitblick_core.dart';

import 'owl_json.dart';

void main() {
  final source = readOwlAnimationsJson();
  final raw = jsonDecode(source) as Map<String, Object?>;
  final set = OwlAnimationSet.parse(source);

  group('parsing the design JSON', () {
    test('reads frame size, sprite and all 17 frames', () {
      expect(set.frameSize, 20);
      expect(set.sprite, 'weitblick-owl-sprites.png');
      expect(set.frameCount, 17);
      expect(set.frames[6].dy, -3);
      expect(set.frames[8].wings, isTrue);
      expect(set.frames[11].ears, isTrue);
      expect(set.frames[14].sparkle, isTrue);
    });

    test('reads all animations and weights', () {
      expect(
        set.animations.keys,
        unorderedEquals(['lookAround', 'hop', 'flap', 'wink', 'lookout', 'headTurn', 'celebrate']),
      );
      expect(set.weights, {
        'lookAround': 24,
        'hop': 19,
        'flap': 19,
        'wink': 19,
        'lookout': 19,
        'headTurn': 2,
      });
    });

    test('maps every still pose to its plain frame', () {
      expect(
        {for (final p in OwlPose.values) p: set.frameOf(p)},
        {
          OwlPose.focus: 0,
          OwlPose.blink: 1,
          OwlPose.center: 2,
          OwlPose.far: 3,
          OwlPose.left: 4,
          OwlPose.up: 5,
        },
      );
    });

    final rawAnimations = raw['animations']! as Map<String, Object?>;
    for (final MapEntry(:key, :value) in rawAnimations.entries) {
      test('total duration of $key matches the JSON', () {
        final steps = (value! as List<Object?>).cast<Map<String, Object?>>();
        final ms = steps.fold(0, (sum, s) => sum + (s['ms']! as int));
        final animation = set.animation(key);
        expect(animation.totalDuration, Duration(milliseconds: ms));
        expect(animation.steps.map((s) => s.frame), steps.map((s) => s['frame']));
        expect(animation.firstFrame, steps.first['frame']);
        expect(animation.lastFrame, steps.last['frame']);
      });
    }

    test('unknown animation names throw', () {
      expect(() => set.animation('dance'), throwsArgumentError);
    });
  });

  group('frameAt', () {
    final a = OwlAnimation('test', const [
      OwlFrameStep(0, Duration(milliseconds: 100)),
      OwlFrameStep(3, Duration(milliseconds: 200)),
      OwlFrameStep(1, Duration(milliseconds: 50)),
    ]);

    test('steps through the frames at their boundaries', () {
      expect(a.totalDuration, const Duration(milliseconds: 350));
      expect(a.frameAt(Duration.zero), 0);
      expect(a.frameAt(const Duration(milliseconds: 99)), 0);
      expect(a.frameAt(const Duration(milliseconds: 100)), 3);
      expect(a.frameAt(const Duration(milliseconds: 299)), 3);
      expect(a.frameAt(const Duration(milliseconds: 300)), 1);
    });

    test('holds the last frame after the end and the first before the start', () {
      expect(a.frameAt(const Duration(milliseconds: 350)), 1);
      expect(a.frameAt(const Duration(hours: 1)), 1);
      expect(a.frameAt(const Duration(milliseconds: -5)), 0);
    });

    test('loopFrameAt wraps around', () {
      expect(a.loopFrameAt(const Duration(milliseconds: 350)), 0);
      expect(a.loopFrameAt(const Duration(milliseconds: 450)), 3);
      expect(a.loopFrameAt(const Duration(milliseconds: 3 * 350 + 320)), 1);
    });
  });

  group('invalid JSON', () {
    Map<String, Object?> copy() => jsonDecode(source) as Map<String, Object?>;
    void expectInvalid(Map<String, Object?> json) =>
        expect(() => OwlAnimationSet.parse(jsonEncode(json)), throwsFormatException);

    test('not JSON at all', () {
      expect(() => OwlAnimationSet.parse('{'), throwsFormatException);
      expect(() => OwlAnimationSet.parse('[]'), throwsFormatException);
    });

    test('frame index out of range', () {
      final json = copy();
      ((json['animations']! as Map<String, Object?>)['hop']! as List<Object?>).add({
        'frame': 17,
        'ms': 100,
      });
      expectInvalid(json);
    });

    test('non-positive duration', () {
      final json = copy();
      ((json['animations']! as Map<String, Object?>)['hop']! as List<Object?>).add({
        'frame': 0,
        'ms': 0,
      });
      expectInvalid(json);
    });

    test('empty animation', () {
      final json = copy();
      (json['animations']! as Map<String, Object?>)['hop'] = <Object?>[];
      expectInvalid(json);
    });

    test('weight for an unknown animation', () {
      final json = copy();
      ((json['selection']! as Map<String, Object?>)['weights']! as Map<String, Object?>)['x'] = 1;
      expectInvalid(json);
    });

    test('frameCount does not match', () {
      expectInvalid(copy()..['frameCount'] = 18);
    });

    test('a still pose without a plain frame', () {
      final json = copy();
      final frames = json['frames']! as List<Object?>;
      (frames[4]! as Map<String, Object?>)['eyes'] = 'far';
      expectInvalid(json);
    });
  });
}
