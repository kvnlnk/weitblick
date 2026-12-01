import 'package:test/test.dart';
import 'package:weitblick_core/weitblick_core.dart';

void main() {
  group('EngineState', () {
    const base = EngineState(
      phase: EnginePhase.focusing,
      worked: Duration(minutes: 5),
      interval: Duration(minutes: 20),
    );

    test('initial state is focusing with nothing worked', () {
      const s = EngineState.initial(interval: Duration(minutes: 20));
      expect(s.phase, EnginePhase.focusing);
      expect(s.worked, Duration.zero);
      expect(s.breakAnimation, isNull);
      expect(s.snoozesInRow, 0);
    });

    test('untilBreak and progress', () {
      expect(base.untilBreak, const Duration(minutes: 15));
      expect(base.progress, 0.25);
      final over = base.copyWith(worked: const Duration(minutes: 25));
      expect(over.untilBreak, Duration.zero);
      expect(over.progress, 1);
    });

    test('copyWith can set and clear nullable fields', () {
      final paused = base.copyWith(pausedUntil: DateTime(2026, 12, 1, 15), breakAnimation: 'x');
      expect(paused.pausedUntil, DateTime(2026, 12, 1, 15));
      expect(paused.copyWith().pausedUntil, DateTime(2026, 12, 1, 15));
      final cleared = paused.copyWith(clearPausedUntil: true, clearBreakAnimation: true);
      expect(cleared.pausedUntil, isNull);
      expect(cleared.breakAnimation, isNull);
      expect(cleared, base);
    });

    test('value equality', () {
      expect(base.copyWith(), base);
      expect(base.copyWith().hashCode, base.hashCode);
      expect(base == base.copyWith(snoozesInRow: 1), isFalse);
    });
  });

  test('ActivitySample, BreakRecord, DayStats and SyncEvent have value equality', () {
    final at = DateTime(2026, 12, 1, 9);
    expect(
      ActivitySample(state: ActivityState.active, idleFor: Duration.zero, at: at),
      ActivitySample(state: ActivityState.active, idleFor: Duration.zero, at: at),
    );
    expect(
      BreakRecord(at: at, outcome: BreakOutcome.done, animation: 'a', deviceId: 'd'),
      BreakRecord(at: at, outcome: BreakOutcome.done, animation: 'a', deviceId: 'd'),
    );
    expect(DayStats(day: at, done: 2), DayStats(day: at, done: 2));
    expect(
      SyncEvent(
        type: SyncEventType.heartbeat,
        deviceId: 'd',
        at: at,
        payload: const {
          'worked': 60,
          'list': [1, 2],
        },
      ),
      SyncEvent(
        type: SyncEventType.heartbeat,
        deviceId: 'd',
        at: at,
        payload: const {
          'worked': 60,
          'list': [1, 2],
        },
      ),
    );
  });
}
