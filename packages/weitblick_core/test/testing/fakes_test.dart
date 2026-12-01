import 'package:test/test.dart';
import 'package:weitblick_core/testing.dart';
import 'package:weitblick_core/weitblick_core.dart';

void main() {
  group('FakeActivitySource', () {
    test('emits only while running and stamps the clock time', () async {
      final clock = FakeClock();
      final source = FakeActivitySource(clock: clock);
      final samples = <ActivitySample>[];
      source.samples.listen(samples.add);

      source.emitState(ActivityState.active);
      expect(samples, isEmpty);

      await source.start();
      source.emitState(ActivityState.idle, idleFor: const Duration(minutes: 1));
      expect(samples.single.state, ActivityState.idle);
      expect(samples.single.at, clock.now());

      await source.stop();
      source.emitState(ActivityState.active);
      expect(samples, hasLength(1));
      expect(source.startCount, 1);
      expect(source.stopCount, 1);
    });

    test('emitState without clock or at throws', () async {
      final source = FakeActivitySource();
      await source.start();
      expect(() => source.emitState(ActivityState.active), throwsStateError);
    });
  });

  group('InMemoryStatsRepository', () {
    test('aggregates per calendar day including empty days', () async {
      final repo = InMemoryStatsRepository();
      DateTime t(int d, int h) => DateTime(2026, 12, d, h);
      BreakRecord r(int d, BreakOutcome o) =>
          BreakRecord(at: t(d, 10), outcome: o, animation: 'a', deviceId: 'pc');

      await repo.addBreak(r(1, BreakOutcome.done));
      await repo.addBreak(r(1, BreakOutcome.done));
      await repo.addBreak(r(1, BreakOutcome.skipped));
      await repo.addBreak(r(1, BreakOutcome.rested));
      await repo.addBreak(r(3, BreakOutcome.snoozed));
      await repo.addActiveTime(t(1, 10), const Duration(minutes: 1));
      await repo.addActiveTime(t(1, 11), const Duration(minutes: 2));

      final days = await repo.range(t(1, 18), t(3, 0));
      expect(days, [
        DayStats(
          day: DateTime(2026, 12),
          done: 2,
          skipped: 1,
          activeScreenTime: const Duration(minutes: 3),
        ),
        DayStats(day: DateTime(2026, 12, 2)),
        DayStats(day: DateTime(2026, 12, 3), snoozed: 1),
      ]);
    });

    test('range across a DST change yields one entry per calendar day', () async {
      // Only meaningful in a time zone with DST on 2026-03-29 (CI runs with
      // TZ=Europe/Berlin).
      final from = DateTime(2026, 3, 28);
      final to = DateTime(2026, 3, 30);
      if (from.timeZoneOffset == to.timeZoneOffset) {
        markTestSkipped('local time zone has no DST change on 2026-03-29');
        return;
      }
      final days = await InMemoryStatsRepository().range(from, to);
      expect(days.map((d) => d.day), [from, DateTime(2026, 3, 29), to]);
    });
  });

  group('InMemorySettingsRepository', () {
    test('load returns the initial value, save updates and notifies', () async {
      final repo = InMemorySettingsRepository();
      expect(await repo.load(), const WeitblickSettings());

      final seen = <WeitblickSettings>[];
      repo.watch().listen(seen.add);
      final changed = const WeitblickSettings().copyWith(sound: false);
      await repo.save(changed);

      expect(await repo.load(), changed);
      expect(seen, [changed]);
      expect(repo.saveCount, 1);
    });
  });

  group('FakeBreakPresenter', () {
    test('records calls and forwards taps', () async {
      final presenter = FakeBreakPresenter();
      final actions = <BreakAction>[];
      presenter.actions.listen(actions.add);

      await presenter.showBreak(animation: 'hop', length: const Duration(seconds: 20));
      expect(presenter.visible, isTrue);
      await presenter.updateRemaining(const Duration(seconds: 19));
      await presenter.showDone();
      await presenter.hide();
      presenter.tap(BreakAction.snooze);

      expect(presenter.calls, ['showBreak(hop, 20s)', 'update(19s)', 'showDone', 'hide']);
      expect(presenter.visible, isFalse);
      expect(presenter.lastRemaining, const Duration(seconds: 19));
      expect(actions, [BreakAction.snooze]);
    });
  });

  test('FakeOwlAnimationPicker cycles through its sequence', () {
    final picker = FakeOwlAnimationPicker(const ['a', 'b']);
    expect([for (var i = 0; i < 5; i++) picker.pickBreakAnimation()], ['a', 'b', 'a', 'b', 'a']);
  });
}
