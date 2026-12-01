import 'package:meta/meta.dart';

/// Phase of the break engine.
enum EnginePhase {
  /// Screen time is counted until the interval is full.
  focusing,

  /// A break is running (countdown active).
  inBreak,

  /// Paused by the user (`pauseFor`, `pauseUntilTomorrow`).
  paused,

  /// Long idle or locked: the eyes are resting, nothing is counted.
  resting,

  /// Inside configured quiet hours: nothing is counted.
  quietHours,
}

/// Snapshot of the engine state shown by the UI.
@immutable
final class EngineState {
  /// Creates a state.
  const new({
    required this.phase,
    required this.worked,
    required this.interval,
    this.breakRemaining = Duration.zero,
    this.pausedUntil,
    this.breakAnimation,
    this.snoozesInRow = 0,
  });

  /// Initial state: focusing, nothing worked yet.
  const new initial({required Duration interval})
    : this(phase: EnginePhase.focusing, worked: Duration.zero, interval: interval);

  /// Current phase.
  final EnginePhase phase;

  /// Screen time in the current interval.
  final Duration worked;

  /// Length of the work interval (default 20 minutes).
  final Duration interval;

  /// Remaining time of the running break. Only meaningful in
  /// [EnginePhase.inBreak], zero otherwise.
  final Duration breakRemaining;

  /// End of a user pause. Only set in [EnginePhase.paused].
  final DateTime? pausedUntil;

  /// Owl animation of the running break, otherwise `null`.
  final String? breakAnimation;

  /// How many times in a row the break was snoozed.
  final int snoozesInRow;

  /// Remaining screen time until the next break, never negative.
  Duration get untilBreak => worked >= interval ? Duration.zero : interval - worked;

  /// Interval progress from 0 to 1.
  double get progress {
    if (interval <= Duration.zero) return 1;
    final value = worked.inMicroseconds / interval.inMicroseconds;
    return value.clamp(0, 1).toDouble();
  }

  /// Copy with changed fields. The `clear…` flags set that field to `null`.
  EngineState copyWith({
    EnginePhase? phase,
    Duration? worked,
    Duration? interval,
    Duration? breakRemaining,
    DateTime? pausedUntil,
    bool clearPausedUntil = false,
    String? breakAnimation,
    bool clearBreakAnimation = false,
    int? snoozesInRow,
  }) => EngineState(
    phase: phase ?? this.phase,
    worked: worked ?? this.worked,
    interval: interval ?? this.interval,
    breakRemaining: breakRemaining ?? this.breakRemaining,
    pausedUntil: clearPausedUntil ? null : (pausedUntil ?? this.pausedUntil),
    breakAnimation: clearBreakAnimation ? null : (breakAnimation ?? this.breakAnimation),
    snoozesInRow: snoozesInRow ?? this.snoozesInRow,
  );

  @override
  bool operator ==(Object other) =>
      other is EngineState &&
      other.phase == phase &&
      other.worked == worked &&
      other.interval == interval &&
      other.breakRemaining == breakRemaining &&
      other.pausedUntil == pausedUntil &&
      other.breakAnimation == breakAnimation &&
      other.snoozesInRow == snoozesInRow;

  @override
  int get hashCode => Object.hash(
    phase,
    worked,
    interval,
    breakRemaining,
    pausedUntil,
    breakAnimation,
    snoozesInRow,
  );

  @override
  String toString() =>
      'EngineState($phase, worked: $worked / $interval, breakRemaining: $breakRemaining, '
      'pausedUntil: $pausedUntil, animation: $breakAnimation, snoozes: $snoozesInRow)';
}

/// How a break ended.
enum BreakOutcome {
  /// Countdown finished, or the user walked away during the break.
  done,

  /// Skipped.
  skipped,

  /// Snoozed ("remind me in 5 minutes").
  snoozed,

  /// Rested through a long idle period without a break being shown.
  rested,
}

/// A finished break as stored in the statistics.
@immutable
final class BreakRecord {
  /// Creates a record.
  const new({
    required this.at,
    required this.outcome,
    required this.animation,
    required this.deviceId,
  });

  /// When the break ended.
  final DateTime at;

  /// Outcome of the break.
  final BreakOutcome outcome;

  /// Owl animation that was played. Empty for [BreakOutcome.rested].
  final String animation;

  /// Device the break happened on (relevant for pairing in phase 2).
  final String deviceId;

  @override
  bool operator ==(Object other) =>
      other is BreakRecord &&
      other.at == at &&
      other.outcome == outcome &&
      other.animation == animation &&
      other.deviceId == deviceId;

  @override
  int get hashCode => Object.hash(at, outcome, animation, deviceId);

  @override
  String toString() => 'BreakRecord($outcome, at: $at, animation: $animation, device: $deviceId)';
}

/// The break logic. Same implementation on desktop and phone.
abstract interface class BreakEngine {
  /// Every state change (broadcast). Once per second during a break.
  Stream<EngineState> get states;

  /// The current state.
  EngineState get current;

  /// Every finished break (broadcast).
  Stream<BreakRecord> get records;

  /// Starts a break immediately, regardless of the time worked.
  void startBreakNow();

  /// Skips the running break.
  void skipBreak();

  /// Postpones the running break by [by].
  void snooze([Duration by = const Duration(minutes: 5)]);

  /// Stops counting for [d].
  void pauseFor(Duration d);

  /// Stops counting until 04:00 the next day.
  void pauseUntilTomorrow();

  /// Ends a user pause.
  void resume();

  /// Releases resources (streams, tickers, subscriptions).
  void dispose();
}

/// Picks the owl animation for a break.
abstract interface class OwlAnimationPicker {
  /// Weighted random, never the same twice in a row, never "geschafft".
  String pickBreakAnimation();
}
