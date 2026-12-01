import 'dart:math';

import 'package:test/test.dart';
import 'package:weitblick_core/weitblick_core.dart';

import 'owl_json.dart';

void main() {
  final set = OwlAnimationSet.parse(readOwlAnimationsJson());

  group('10,000 draws with the design weights', () {
    for (final seed in [1, 42, 2026]) {
      test('seed $seed: no repeats, headTurn 1-3 %, never celebrate', () {
        final picker = WeightedOwlPicker.fromSet(set, random: Random(seed));
        final counts = <String, int>{};
        String? previous;
        for (var i = 0; i < 10000; i++) {
          final pick = picker.pickBreakAnimation();
          expect(pick, isNot(previous), reason: 'draw $i repeats $previous');
          counts[pick] = (counts[pick] ?? 0) + 1;
          previous = pick;
        }
        expect(counts.containsKey('celebrate'), isFalse);
        expect(counts.keys, unorderedEquals(set.weights.keys));
        final headTurn = counts['headTurn']! / 10000;
        expect(headTurn, inInclusiveRange(0.01, 0.03));
      });
    }
  });

  test('the same seed gives the same sequence', () {
    List<String> draw(int seed) {
      final picker = WeightedOwlPicker.fromSet(set, random: Random(seed));
      return [for (var i = 0; i < 50; i++) picker.pickBreakAnimation()];
    }

    expect(draw(7), draw(7));
  });

  test('ignores celebrate and zero weights', () {
    final picker = WeightedOwlPicker({
      'celebrate': 100,
      'hop': 1,
      'wink': 1,
      'flap': 0,
    }, random: Random(3));
    expect(picker.weights, {'hop': 1, 'wink': 1});
    final picks = {for (var i = 0; i < 100; i++) picker.pickBreakAnimation()};
    expect(picks, {'hop', 'wink'});
  });

  test('with two animations it alternates, whatever the weights', () {
    final picker = WeightedOwlPicker({'hop': 1, 'wink': 99}, random: Random(5));
    final picks = [for (var i = 0; i < 20; i++) picker.pickBreakAnimation()];
    for (var i = 1; i < picks.length; i++) {
      expect(picks[i], isNot(picks[i - 1]));
    }
    expect(picks.toSet(), {'hop', 'wink'});
  });

  test('fewer than two usable animations is rejected', () {
    expect(() => WeightedOwlPicker({'hop': 1}), throwsArgumentError);
    expect(() => WeightedOwlPicker({'hop': 1, 'celebrate': 1}), throwsArgumentError);
    expect(() => WeightedOwlPicker({'hop': 1, 'wink': 0}), throwsArgumentError);
  });
}
