import 'package:meta/meta.dart';

/// Coarse state of screen usage.
enum ActivityState {
  /// The screen is on and unlocked.
  active,

  /// The screen is on, but there has been no input for a while.
  ///
  /// Sources may also report [active] with a growing [ActivitySample.idleFor];
  /// the engine applies the threshold.
  idle,

  /// The screen is locked or off.
  locked,
}

/// A single measurement of screen usage.
@immutable
final class ActivitySample {
  /// Creates a sample.
  const new({
    required this.state,
    required this.idleFor,
    required this.at,
    this.fullscreenAppActive = false,
  });

  /// Screen state.
  final ActivityState state;

  /// Time since the last input. Always zero on phones while the screen is on.
  final Duration idleFor;

  /// When the sample was taken.
  final DateTime at;

  /// A presentation, game or video is running in fullscreen (desktop only).
  final bool fullscreenAppActive;

  @override
  bool operator ==(Object other) =>
      other is ActivitySample &&
      other.state == state &&
      other.idleFor == idleFor &&
      other.at == at &&
      other.fullscreenAppActive == fullscreenAppActive;

  @override
  int get hashCode => Object.hash(state, idleFor, at, fullscreenAppActive);

  @override
  String toString() =>
      'ActivitySample($state, idleFor: $idleFor, at: $at, fullscreen: $fullscreenAppActive)';
}

/// Platform source of [ActivitySample]s (desktop: idle APIs, Android:
/// PowerManager/KeyguardManager, iOS: app in foreground).
abstract interface class ActivitySource {
  /// Emits on every change and otherwise at least every 5 seconds.
  ///
  /// Broadcast stream. Emits nothing before [start] or after [stop].
  Stream<ActivitySample> get samples;

  /// Starts measuring.
  Future<void> start();

  /// Stops measuring. No polling happens afterwards.
  Future<void> stop();
}
