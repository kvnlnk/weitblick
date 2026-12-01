import 'package:meta/meta.dart';
import 'package:weitblick_core/src/contracts/engine.dart';

/// Aggregated values of one day.
@immutable
final class DayStats {
  /// Creates day values.
  const new({
    required this.day,
    this.done = 0,
    this.skipped = 0,
    this.snoozed = 0,
    this.activeScreenTime = Duration.zero,
  });

  /// The day as local midnight (`DateTime(y, m, d)`).
  final DateTime day;

  /// Breaks completed.
  final int done;

  /// Breaks skipped.
  final int skipped;

  /// Breaks snoozed.
  final int snoozed;

  /// Actively counted screen time.
  final Duration activeScreenTime;

  @override
  bool operator ==(Object other) =>
      other is DayStats &&
      other.day == day &&
      other.done == done &&
      other.skipped == skipped &&
      other.snoozed == snoozed &&
      other.activeScreenTime == activeScreenTime;

  @override
  int get hashCode => Object.hash(day, done, skipped, snoozed, activeScreenTime);

  @override
  String toString() =>
      'DayStats($day, done: $done, skipped: $skipped, snoozed: $snoozed, '
      'screen: $activeScreenTime)';
}

/// Stores breaks and screen time locally.
abstract interface class StatsRepository {
  /// Stores a finished break.
  Future<void> addBreak(BreakRecord r);

  /// Adds actively counted screen time [d] that accrued up to [at].
  Future<void> addActiveTime(DateTime at, Duration d);

  /// Values from [fromDay] to [toDay] (both inclusive, calendar days), one
  /// entry per day, including days without data.
  Future<List<DayStats>> range(DateTime fromDay, DateTime toDay);
}
