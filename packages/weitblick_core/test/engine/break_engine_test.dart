import 'dart:async';

import 'package:test/test.dart';
import 'package:weitblick_core/testing.dart';
import 'package:weitblick_core/weitblick_core.dart';

import 'engine_harness.dart';

void main() {
  group('focus', () {
    test('20 minutes of active screen time start a break', () {
      final h = EngineHarness()..active(min(20) - sec(1));
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.presenter.calls, isEmpty);

      h.active(sec(1));
      expect(h.state.phase, EnginePhase.inBreak);
      expect(h.state.breakAnimation, 'lookAround');
      expect(h.state.breakRemaining, sec(20));
      expect(h.presenter.calls, ['showBreak(lookAround, 20s)']);
    });
  });

  group('idle and rest', () {
    test('reading without input still counts as screen time', () {
      final h = EngineHarness()
        ..active(min(10))
        ..idle(min(4) + sec(55));
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.state.worked, min(14) + sec(55));
    });

    test('5 minutes without input reset the interval and record a rest', () {
      final h = EngineHarness()
        ..active(min(10))
        ..idle(min(5) + sec(5));
      expect(h.state.phase, EnginePhase.resting);
      expect(h.state.worked, Duration.zero);
      expect(h.records.single.outcome, BreakOutcome.rested);
      expect(h.records.single.animation, '');
      expect(h.presenter.calls, isEmpty);
    });

    test('locking the screen rests immediately', () {
      final h = EngineHarness()
        ..active(min(3))
        ..locked(sec(1));
      expect(h.state.phase, EnginePhase.resting);
      expect(h.state.worked, Duration.zero);
      expect(h.records.single.outcome, BreakOutcome.rested);
    });

    test('a rest after less than a minute of work leaves no record', () {
      final h = EngineHarness()
        ..active(sec(50))
        ..locked(min(10));
      expect(h.state.phase, EnginePhase.resting);
      expect(h.records, isEmpty);
    });

    test('nothing counts while resting, focus resumes on activity', () {
      final h = EngineHarness()
        ..active(min(5))
        ..locked(min(30));
      expect(h.state.worked, Duration.zero);

      h.active(min(2));
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.state.worked, min(2));
      expect(h.records, hasLength(1));
    });
  });

  group('break countdown', () {
    test('reports the remaining time every second, then finishes as done', () {
      final h = EngineHarness()..active(min(20));
      h.presenter.calls.clear();

      h.active(sec(19));
      expect(h.presenter.calls, [for (var s = 19; s >= 1; s--) 'update(${s}s)']);
      expect(h.state.breakRemaining, sec(1));
      expect(h.records, isEmpty);

      h.presenter.calls.clear();
      h.active(sec(1));
      expect(h.presenter.calls, ['showDone']);
      expect(h.records.single.outcome, BreakOutcome.done);
      expect(h.records.single.animation, 'lookAround');
      expect(h.records.single.deviceId, 'test-device');
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.state.worked, Duration.zero);
      expect(h.state.breakAnimation, isNull);
    });

    test('hides the done card after 4 seconds while counting resumes', () {
      final h = EngineHarness()..active(min(20) + sec(20));
      h.presenter.calls.clear();

      h.active(sec(3));
      expect(h.presenter.calls, isEmpty);
      h.active(sec(1));
      expect(h.presenter.calls, ['hide']);
      expect(h.state.worked, sec(4));
    });

    test('locking the screen during a break counts as done and hides the card', () {
      final h = EngineHarness()
        ..active(min(20))
        ..active(sec(5));
      h.presenter.calls.clear();

      h.locked(sec(1));
      expect(h.records.single.outcome, BreakOutcome.done);
      expect(h.presenter.calls, ['hide']);
      expect(h.state.worked, Duration.zero);
      expect(h.state.phase, isNot(EnginePhase.inBreak));
    });

    test('the next break comes after another full interval', () {
      final h = EngineHarness()
        ..active(min(20) + sec(20))
        ..active(min(20));
      expect(h.state.phase, EnginePhase.inBreak);
      expect(h.state.breakAnimation, 'hop');
    });
  });

  group('fullscreen apps', () {
    test('postpone the break until the fullscreen app ends', () {
      final h = EngineHarness()
        ..active(min(15))
        ..active(min(8), fullscreen: true);
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.state.untilBreak, Duration.zero);
      expect(h.presenter.calls, isEmpty);

      h.active(sec(1));
      expect(h.state.phase, EnginePhase.inBreak);
    });

    test('postpone the break by at most 10 minutes', () {
      final h = EngineHarness()..active(min(20) + min(10) - sec(1), fullscreen: true);
      expect(h.state.phase, EnginePhase.focusing);

      h.active(sec(1), fullscreen: true);
      expect(h.state.phase, EnginePhase.inBreak);
    });

    test('do not postpone when the setting is off', () {
      final h = EngineHarness(settings: const WeitblickSettings(postponeOnFullscreen: false))
        ..active(min(20), fullscreen: true);
      expect(h.state.phase, EnginePhase.inBreak);
    });

    test('the 10 minute limit starts again for the next break', () {
      final h = EngineHarness()
        ..active(min(30), fullscreen: true)
        ..active(sec(20))
        ..active(min(25), fullscreen: true);
      expect(h.state.phase, EnginePhase.focusing);
    });
  });

  group('quiet hours', () {
    // Lunch break 12:00-13:00 every day; the harness starts on a Tuesday.
    const lunch = WeitblickSettings(
      quietHours: [
        TimeWindow(start: DayTime(12, 0), end: DayTime(13, 0), weekdays: TimeWindow.everyDay),
      ],
    );

    test('nothing counts and no break starts inside quiet hours', () {
      final h = EngineHarness(settings: lunch, start: DateTime(2026, 12, 1, 11, 50))
        ..active(min(15));
      expect(h.state.phase, EnginePhase.quietHours);
      expect(h.state.worked, min(10));

      h.active(min(40));
      expect(h.state.phase, EnginePhase.quietHours);
      expect(h.state.worked, min(10));
      expect(h.presenter.calls, isEmpty);
    });

    test('counting continues after quiet hours end', () {
      final h = EngineHarness(settings: lunch, start: DateTime(2026, 12, 1, 12, 30))
        ..active(min(35));
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.state.worked, min(5));
    });

    test('a running break is finished, not interrupted, when quiet hours begin', () {
      final h = EngineHarness(settings: lunch, start: DateTime(2026, 12, 1, 11, 39, 50))
        ..active(min(20));
      expect(h.state.phase, EnginePhase.inBreak);

      h.active(sec(20));
      expect(h.records.single.outcome, BreakOutcome.done);
      expect(h.state.phase, EnginePhase.quietHours);
    });
  });

  group('user pause', () {
    test('pauseFor stops counting until the pause ends, keeping the time worked', () {
      final h = EngineHarness(start: DateTime(2026, 12, 1, 14))..active(min(5));
      h.engine.pauseFor(const Duration(hours: 1));
      expect(h.state.phase, EnginePhase.paused);
      expect(h.state.pausedUntil, DateTime(2026, 12, 1, 15, 5));

      h.active(min(59) + sec(59));
      expect(h.state.phase, EnginePhase.paused);
      expect(h.state.worked, min(5));

      h.active(min(2));
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.state.pausedUntil, isNull);
      expect(h.state.worked, min(6) + sec(59));
    });

    test('resume ends the pause early', () {
      final h = EngineHarness()..active(min(5));
      h.engine
        ..pauseFor(const Duration(hours: 1))
        ..resume();
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.state.pausedUntil, isNull);

      h.active(min(1));
      expect(h.state.worked, min(6));
    });

    test('resume does nothing when not paused', () {
      final h = EngineHarness()..active(min(5));
      final before = h.state;
      h.engine.resume();
      expect(h.state, before);
    });

    test('pauseUntilTomorrow pauses until 04:00 the next morning', () {
      final h = EngineHarness(start: DateTime(2026, 12, 1, 17, 30));
      h.engine.pauseUntilTomorrow();
      expect(h.state.pausedUntil, DateTime(2026, 12, 2, 4));
    });

    test('pauseUntilTomorrow after midnight pauses until 04:00 the same morning', () {
      final h = EngineHarness(start: DateTime(2026, 12, 2, 1, 15));
      h.engine.pauseUntilTomorrow();
      expect(h.state.pausedUntil, DateTime(2026, 12, 2, 4));
    });

    test('pausing during a break hides the card without a record', () {
      final h = EngineHarness()..active(min(20));
      h.presenter.calls.clear();

      h.engine.pauseFor(min(30));
      expect(h.presenter.calls, ['hide']);
      expect(h.records, isEmpty);
      expect(h.state.phase, EnginePhase.paused);
      expect(h.state.breakAnimation, isNull);
      expect(h.state.breakRemaining, Duration.zero);

      h.active(min(31));
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.presenter.calls, ['hide']);
    });

    test('a break can be started while paused and the pause ends', () {
      final h = EngineHarness()..engine.pauseFor(min(30));
      h.engine.startBreakNow();
      expect(h.state.phase, EnginePhase.inBreak);
      expect(h.state.pausedUntil, isNull);
    });
  });

  group('statistics', () {
    test('active screen time is reported in batches of about a minute', () {
      final h = EngineHarness()..active(min(3) + sec(30));
      expect(h.stats.activeTimes.map((a) => a.duration), [min(1), min(1), min(1)]);

      h.idle(min(10));
      final total = h.stats.activeTimes.fold(Duration.zero, (sum, a) => sum + a.duration);
      expect(total, min(3) + sec(30) + min(5));
    });

    test('screen time is split at midnight', () async {
      final h = EngineHarness(start: DateTime(2026, 12, 1, 23, 59, 30))..active(min(2));
      h.engine.dispose();
      final days = await h.stats.range(DateTime(2026, 12), DateTime(2026, 12, 2));
      expect(days.map((d) => d.activeScreenTime), [sec(30), sec(90)]);
    });

    test('every finished break is stored and emitted on records', () async {
      final h = EngineHarness();
      final emitted = <BreakRecord>[];
      h.engine.records.listen(emitted.add);
      h
        ..active(min(20) + sec(20))
        ..active(min(20));
      h.engine.skipBreak();
      await pumpEventQueue();
      expect(h.stats.breaks.map((b) => b.outcome), [BreakOutcome.done, BreakOutcome.skipped]);
      expect(emitted, h.stats.breaks);
    });

    test('dispose reports the remaining screen time', () {
      final h = EngineHarness()..active(sec(40));
      expect(h.stats.activeTimes, isEmpty);
      h.engine.dispose();
      expect(h.stats.activeTimes.single.duration, sec(40));
    });
  });

  group('settings changes', () {
    test('a shorter interval applies to the running interval at once', () {
      final h = EngineHarness()..active(min(17));
      h.settingsChanges.add(const WeitblickSettings(interval: Duration(minutes: 15)));
      expect(h.state.interval, min(15));

      h.active(sec(1));
      expect(h.state.phase, EnginePhase.inBreak);
    });

    test('a longer interval extends the running interval', () {
      final h = EngineHarness()..active(min(10));
      h.settingsChanges.add(const WeitblickSettings(interval: Duration(minutes: 30)));
      h.active(min(15));
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.state.untilBreak, min(5));
    });

    test('new break length and rest threshold are used', () {
      final h = EngineHarness();
      h.settingsChanges.add(
        const WeitblickSettings(
          breakLength: Duration(seconds: 30),
          restThreshold: Duration(minutes: 10),
        ),
      );
      h
        ..active(min(5))
        ..idle(min(9));
      expect(h.state.phase, EnginePhase.focusing);

      h.active(min(6));
      expect(h.presenter.lastLength, sec(30));
    });

    test('values outside the allowed ranges are clamped', () {
      final h = EngineHarness();
      h.settingsChanges.add(const WeitblickSettings(interval: Duration(minutes: 1)));
      expect(h.state.interval, WeitblickSettings.intervalMin);
    });
  });

  group('start break now', () {
    test('starts a break immediately regardless of the time worked', () {
      final h = EngineHarness()..active(min(3));
      h.engine.startBreakNow();
      expect(h.state.phase, EnginePhase.inBreak);
      expect(h.presenter.calls, ['showBreak(lookAround, 20s)']);

      h.active(sec(20));
      expect(h.records.single.outcome, BreakOutcome.done);
      expect(h.state.worked, Duration.zero);
    });

    test('is ignored while a break is already running', () {
      final h = EngineHarness()..active(min(20));
      h.engine.startBreakNow();
      expect(h.presenter.calls, ['showBreak(lookAround, 20s)']);
      expect(h.picker.picks, 1);
    });

    test('the presenter start button starts a break', () {
      final h = EngineHarness()..active(min(1));
      h.presenter.tap(BreakAction.startNow);
      expect(h.state.phase, EnginePhase.inBreak);
    });
  });

  group('skip and snooze', () {
    test('skipping records skipped, hides the card and restarts the interval', () {
      final h = EngineHarness()..active(min(20));
      h.presenter.calls.clear();

      h.engine.skipBreak();
      expect(h.records.single.outcome, BreakOutcome.skipped);
      expect(h.records.single.animation, 'lookAround');
      expect(h.presenter.calls, ['hide']);
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.state.worked, Duration.zero);

      h.active(min(19));
      expect(h.state.phase, EnginePhase.focusing);
    });

    test('snoozing reminds again after 5 minutes of screen time', () {
      final h = EngineHarness()..active(min(20));
      h.presenter.calls.clear();

      h.engine.snooze();
      expect(h.records.single.outcome, BreakOutcome.snoozed);
      expect(h.presenter.calls, ['hide']);
      expect(h.state.worked, min(15));
      expect(h.state.snoozesInRow, 1);

      h.active(min(5));
      expect(h.state.phase, EnginePhase.inBreak);
      h.engine.snooze(min(2));
      expect(h.state.worked, min(18));
      expect(h.state.snoozesInRow, 2);
    });

    test('a completed break resets the snooze counter', () {
      final h = EngineHarness()..active(min(20));
      h.engine.snooze();
      h
        ..active(min(5))
        ..active(sec(20));
      expect(h.records.last.outcome, BreakOutcome.done);
      expect(h.state.snoozesInRow, 0);
    });

    test('skip and snooze do nothing outside a break', () {
      final h = EngineHarness()..active(min(5));
      h.engine
        ..skipBreak()
        ..snooze();
      expect(h.records, isEmpty);
      expect(h.state.worked, min(5));
      expect(h.presenter.calls, isEmpty);
    });

    test('presenter buttons trigger skip and snooze', () {
      final h = EngineHarness()..active(min(20));
      h.presenter.tap(BreakAction.snooze);
      expect(h.records.last.outcome, BreakOutcome.snoozed);

      h.active(min(5));
      h.presenter.tap(BreakAction.skip);
      expect(h.records.last.outcome, BreakOutcome.skipped);
    });
  });

  group('robustness', () {
    test('nothing counts before the first sample', () {
      final h = EngineHarness()..silence(min(30));
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.state.worked, Duration.zero);
    });

    test('a silent source stops counting after 15 seconds', () {
      final h = EngineHarness()
        ..active(min(1))
        ..silence(min(2));
      expect(h.state.worked, min(1) + sec(15));
    });

    test('a long gap between ticks (suspended computer) is not counted', () {
      final h = EngineHarness(manualTicks: true)..source.emitState(ActivityState.active);
      h.clock.advance(sec(1));
      h.tick();
      expect(h.state.worked, sec(1));

      h.clock.advance(const Duration(hours: 1));
      h.tick();
      expect(h.state.worked, Duration.zero);
      expect(h.state.phase, EnginePhase.resting);
      expect(h.presenter.calls, isEmpty);
      expect(h.records, isEmpty);
      h.engine.dispose();
      expect(h.stats.activeTimes.single.duration, sec(1));
    });

    test('a rest clears a pending fullscreen postponement', () {
      final h = EngineHarness()
        ..active(min(25), fullscreen: true)
        ..locked(min(10))
        ..active(min(20) + min(9), fullscreen: true);
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.presenter.calls, isEmpty);
    });
  });

  group('lifecycle', () {
    test('states report every second of the countdown', () async {
      final h = EngineHarness()..active(min(20));
      await pumpEventQueue();
      h.states.clear();
      h.active(sec(3));
      await pumpEventQueue();
      expect(h.states.map((s) => s.breakRemaining), [sec(19), sec(18), sec(17)]);
    });

    test('dispose stops the ticker, closes the streams and ignores later samples', () async {
      final h = EngineHarness()..active(min(5));
      var statesDone = false;
      var recordsDone = false;
      h.engine.states.listen(null, onDone: () => statesDone = true);
      h.engine.records.listen(null, onDone: () => recordsDone = true);

      h.engine.dispose();
      await Future<void>.delayed(Duration.zero);
      expect(h.clock.activeTickers, 0);
      expect(statesDone, isTrue);
      expect(recordsDone, isTrue);

      h.active(min(30));
      expect(h.state.worked, min(5));
    });
  });

  group('presenter re-entrancy and disposal', () {
    test('a presenter that reacts synchronously cannot record a second outcome', () {
      final presenter = _EagerPresenter();
      final h = EngineHarness(presenter: presenter)..active(min(20));
      presenter.onDone = () => presenter.tap(BreakAction.skip);
      presenter.onHide = () => presenter.tap(BreakAction.snooze);

      h.active(sec(20));
      expect(h.records.map((r) => r.outcome), [BreakOutcome.done]);

      h
        ..active(min(20))
        ..engine.pauseFor(min(10));
      expect(h.records.map((r) => r.outcome), [BreakOutcome.done]);
      expect(h.state.phase, EnginePhase.paused);
    });

    test('dispose hides a visible card and later commands are ignored', () {
      final h = EngineHarness()..active(min(20));
      h.presenter.calls.clear();

      h.engine.dispose();
      expect(h.presenter.calls, ['hide']);

      h.engine
        ..skipBreak()
        ..snooze()
        ..startBreakNow()
        ..pauseFor(min(5))
        ..pauseUntilTomorrow()
        ..resume()
        ..dispose();
      expect(h.records, isEmpty);
      expect(h.presenter.calls, ['hide']);
    });

    test('dispose while idle does not touch the presenter', () {
      final h = EngineHarness()..active(min(5));
      h.engine.dispose();
      expect(h.presenter.calls, isEmpty);
    });
  });

  group('event ordering', () {
    test('a state listener may call engine commands', () async {
      final h = EngineHarness();
      h.engine.states.listen((s) {
        if (s.phase == EnginePhase.inBreak) h.engine.skipBreak();
      });

      h.active(min(20));
      await pumpEventQueue();
      expect(h.records.single.outcome, BreakOutcome.skipped);
      expect(h.presenter.calls, ['showBreak(lookAround, 20s)', 'hide']);
      expect(h.state.phase, EnginePhase.focusing);
    });

    test('a sample between ticks does not change how the time before it counts', () {
      final h = EngineHarness()..active(min(2));
      h.clock.advance(const Duration(milliseconds: 500));
      h.source.emitState(ActivityState.locked);
      h.engine.dispose();
      final total = h.stats.activeTimes.fold(Duration.zero, (sum, a) => sum + a.duration);
      expect(total, min(2) + const Duration(milliseconds: 500));
    });

    test('the first sample does not count the time before it', () {
      final h = EngineHarness();
      h.clock.advance(const Duration(milliseconds: 500));
      h.source.emitState(ActivityState.active);
      expect(h.state.worked, Duration.zero);
    });

    test('a clock moving backwards does not reduce the time worked', () {
      final clock = _AdjustableClock(DateTime(2026, 12, 1, 9));
      final ticker = ManualTicker();
      final source = FakeActivitySource(clock: clock);
      unawaited(source.start());
      final engine = DefaultBreakEngine(
        source: source,
        presenter: FakeBreakPresenter(),
        picker: FakeOwlAnimationPicker(),
        stats: InMemoryStatsRepository(),
        settings: const WeitblickSettings(),
        clock: clock,
        ticker: ticker,
        deviceId: 'test-device',
      );
      for (var i = 0; i < 10; i++) {
        source.emitState(ActivityState.active);
        clock.now_ = clock.now_.add(sec(1));
        ticker.fire();
      }
      expect(engine.current.worked, sec(10));

      clock.now_ = clock.now_.subtract(const Duration(hours: 1));
      ticker.fire();
      expect(engine.current.worked, sec(10));

      // The last sample is now dated in the future and proves nothing.
      for (var i = 0; i < 20; i++) {
        clock.now_ = clock.now_.add(sec(1));
        ticker.fire();
      }
      expect(engine.current.worked, sec(10));

      source.emitState(ActivityState.active);
      clock.now_ = clock.now_.add(sec(1));
      ticker.fire();
      expect(engine.current.worked, sec(11));
    });
  });

  group('interruptions', () {
    const lunch = WeitblickSettings(
      quietHours: [
        TimeWindow(start: DayTime(12, 0), end: DayTime(13, 0), weekdays: TimeWindow.everyDay),
      ],
    );

    for (final stale in ['idle', 'locked']) {
      test('a manual break right after returning from $stale runs its full length', () {
        final h = EngineHarness()..active(min(3));
        stale == 'idle' ? h.idle(min(6)) : h.locked(min(6));
        h.clock.advance(sec(2));
        h.engine.startBreakNow();
        h.clock.advance(sec(3));
        expect(h.state.phase, EnginePhase.inBreak);
        expect(h.state.breakRemaining, sec(17));

        h.active(sec(17));
        expect(h.records.last.outcome, BreakOutcome.done);
        expect(h.presenter.calls.last, 'showDone');
      });
    }

    test('a sample that missed the manual action does not end the break', () {
      final h = EngineHarness()
        ..idle(min(6))
        ..engine.startBreakNow();
      h.clock.advance(sec(1));
      h.source.emitState(ActivityState.active, idleFor: min(6));
      expect(h.state.phase, EnginePhase.inBreak);
    });

    test('locking the screen still ends a manual break', () {
      final h = EngineHarness()
        ..idle(min(6))
        ..engine.startBreakNow()
        ..active(sec(5))
        ..locked(sec(1));
      expect(h.state.phase, isNot(EnginePhase.inBreak));
      expect(h.records.last.outcome, BreakOutcome.done);
    });

    test('resuming after an outdated idle sample does not reset the interval', () {
      final h = EngineHarness()..active(min(10));
      h.engine.pauseFor(min(30));
      h.idle(min(4) + sec(58));
      h.clock.advance(sec(1));
      h.engine.resume();
      h.clock.advance(sec(2));
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.state.worked, min(10) + sec(2));
    });

    test('being away during a user pause resets the interval', () {
      final h = EngineHarness()..active(min(19));
      h.engine.pauseFor(const Duration(hours: 1));
      h.idle(min(55));
      expect(h.state.phase, EnginePhase.paused);
      expect(h.state.worked, Duration.zero);
      expect(h.records.single.outcome, BreakOutcome.rested);

      h.active(min(7));
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.state.worked, min(2));
      expect(h.presenter.calls, isEmpty);
    });

    test('being away during quiet hours resets the interval', () {
      final h = EngineHarness(settings: lunch, start: DateTime(2026, 12, 1, 11, 41))
        ..active(min(20))
        ..locked(min(30));
      expect(h.state.phase, EnginePhase.quietHours);
      expect(h.state.worked, Duration.zero);
      expect(h.records.single.outcome, BreakOutcome.rested);

      h.active(min(34));
      expect(h.state.phase, EnginePhase.focusing);
      expect(h.state.worked, min(5));
    });

    test('a suspend that ends inside quiet hours resets the interval', () {
      final h = EngineHarness(
        settings: lunch,
        start: DateTime(2026, 12, 1, 11, 40),
        manualTicks: true,
      );
      h.source.emitState(ActivityState.active);
      for (var i = 0; i < 5; i++) {
        h.clock.advance(sec(1));
        h.tick();
      }
      h.clock.advance(min(40));
      h.source.emitState(ActivityState.active);
      expect(h.state.phase, EnginePhase.quietHours);
      expect(h.state.worked, Duration.zero);
    });

    test('a user pause restarts the fullscreen limit', () {
      final h = EngineHarness()..active(min(21), fullscreen: true);
      h.engine.pauseFor(min(60));
      h.active(min(69), fullscreen: true);
      expect(h.presenter.calls, isEmpty);
      h.active(min(1) + sec(1), fullscreen: true);
      expect(h.state.phase, EnginePhase.inBreak);
    });

    test('quiet hours restart the fullscreen limit', () {
      final h = EngineHarness(settings: lunch, start: DateTime(2026, 12, 1, 11, 39))
        ..active(min(21), fullscreen: true)
        ..active(min(69), fullscreen: true);
      expect(h.presenter.calls, isEmpty);
      h.active(min(1) + sec(1), fullscreen: true);
      expect(h.state.phase, EnginePhase.inBreak);
    });

    test('a longer interval restarts the fullscreen limit', () {
      final h = EngineHarness()..active(min(21), fullscreen: true);
      h.settingsChanges.add(const WeitblickSettings(interval: Duration(minutes: 40)));
      h.active(min(28), fullscreen: true);
      expect(h.presenter.calls, isEmpty);
      h.active(min(1), fullscreen: true);
      expect(h.state.phase, EnginePhase.inBreak);
    });

    test('unrelated settings keep the running fullscreen limit', () {
      final h = EngineHarness()..active(min(25), fullscreen: true);
      h.settingsChanges.add(const WeitblickSettings(sound: false));
      h.active(min(5), fullscreen: true);
      expect(h.state.phase, EnginePhase.inBreak);
    });

    test('no input for 5 minutes is a rest even in fullscreen', () {
      final h = EngineHarness()..active(min(19));
      final start = h.clock.now();
      h.clock.advanceInSteps(min(6), sec(5), () {
        h.source.emitState(
          ActivityState.active,
          idleFor: h.clock.now().difference(start),
          fullscreen: true,
        );
      });
      expect(h.state.phase, EnginePhase.resting);
      expect(h.presenter.calls, isEmpty);
    });
  });

  group('clock set back', () {
    late _AdjustableClock clock;
    late ManualTicker ticker;
    late FakeActivitySource source;
    late FakeBreakPresenter presenter;
    late DefaultBreakEngine engine;

    setUp(() {
      clock = _AdjustableClock(DateTime(2026, 12, 1, 9));
      ticker = ManualTicker();
      source = FakeActivitySource(clock: clock);
      unawaited(source.start());
      presenter = FakeBreakPresenter();
      engine = DefaultBreakEngine(
        source: source,
        presenter: presenter,
        picker: FakeOwlAnimationPicker(),
        stats: InMemoryStatsRepository(),
        settings: const WeitblickSettings(),
        clock: clock,
        ticker: ticker,
        deviceId: 'test-device',
      );
      source.emitState(ActivityState.active);
    });

    void run(int seconds, {bool fullscreen = false}) {
      for (var i = 1; i <= seconds; i++) {
        clock.now_ = clock.now_.add(sec(1));
        if (i % 5 == 0) source.emitState(ActivityState.active, fullscreen: fullscreen);
        ticker.fire();
      }
    }

    test('does not prolong a running break or the done card', () {
      engine.startBreakNow();
      run(5);
      clock.now_ = clock.now_.subtract(min(10));
      run(16);
      expect(engine.current.phase, EnginePhase.focusing);
      expect(presenter.calls.last, 'showDone');

      clock.now_ = clock.now_.subtract(min(10));
      run(5);
      expect(presenter.calls.last, 'hide');
    });

    test('does not shorten a break started before the next tick', () {
      run(5);
      clock.now_ = clock.now_.subtract(min(10));
      engine.startBreakNow();
      expect(engine.current.breakRemaining, sec(20));
      run(19);
      expect(engine.current.phase, EnginePhase.inBreak);
      expect(engine.current.breakRemaining, sec(1));
      run(1);
      expect(engine.current.phase, EnginePhase.focusing);
    });

    test('does not prolong the fullscreen limit', () {
      source.emitState(ActivityState.active, fullscreen: true);
      run(25 * 60, fullscreen: true);
      clock.now_ = clock.now_.subtract(min(30));
      run(5 * 60 + 5, fullscreen: true);
      expect(engine.current.phase, EnginePhase.inBreak);
    });
  });
}

/// Clock whose time a test sets directly, also backwards.
final class _AdjustableClock implements Clock {
  new(this.now_);

  // ignore: mirrors now() for readability.
  DateTime now_;

  @override
  DateTime now() => now_;
}

/// Presenter whose callbacks run synchronously inside presenter calls.
final class _EagerPresenter implements BreakPresenter {
  final _actions = StreamController<BreakAction>.broadcast(sync: true);
  void Function()? onDone;
  void Function()? onHide;

  void tap(BreakAction action) => _actions.add(action);

  @override
  Stream<BreakAction> get actions => _actions.stream;

  @override
  Future<void> showBreak({required String animation, required Duration length}) async {}

  @override
  Future<void> updateRemaining(Duration remaining) async {}

  @override
  Future<void> showDone() async => onDone?.call();

  @override
  Future<void> hide() async => onHide?.call();
}
