import 'dart:math';

import 'package:weitblick_core/src/contracts/engine.dart';
import 'package:weitblick_core/src/owl/owl_animations.dart';

/// Picks the break animation by weight, never the same twice in a row and
/// never [OwlAnimationSet.celebrate].
///
/// The previous pick is left out of each draw and the remaining weights are
/// renormalized, so a rare animation (`headTurn`) stays rare.
final class WeightedOwlPicker implements OwlAnimationPicker {
  /// Creates a picker from [weights] (animation name to weight).
  ///
  /// Entries for `celebrate` and with a weight of zero are ignored. At least
  /// two animations must remain, otherwise a repeat could not be avoided.
  /// Pass a seeded [random] in tests.
  new(Map<String, int> weights, {Random? random})
    : _weights = {
        for (final MapEntry(:key, :value) in weights.entries)
          if (key != OwlAnimationSet.celebrate && value > 0) key: value,
      },
      _random = random ?? Random() {
    if (_weights.length < 2) {
      throw ArgumentError.value(weights, 'weights', 'needs at least two break animations');
    }
  }

  /// Creates a picker with the selection weights of [animations].
  new fromSet(OwlAnimationSet animations, {Random? random})
    : this(animations.weights, random: random);

  final Map<String, int> _weights;
  final Random _random;
  String? _last;

  /// The animations this picker chooses from, with their weights.
  Map<String, int> get weights => Map.unmodifiable(_weights);

  @override
  String pickBreakAnimation() {
    final candidates = [
      for (final entry in _weights.entries)
        if (entry.key != _last) entry,
    ];
    final total = candidates.fold(0, (sum, e) => sum + e.value);
    var roll = _random.nextInt(total);
    for (final MapEntry(:key, :value) in candidates) {
      if (roll < value) return _last = key;
      roll -= value;
    }
    throw StateError('unreachable: roll exceeded the total weight');
  }
}
