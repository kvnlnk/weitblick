import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:weitblick_core/testing.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/desktop_controller.dart';
import 'package:weitblick_desktop/src/app/pause_store.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';

import '../helpers/fakes.dart';

/// One run of the app on real files in a temporary directory.
final class _App {
  new(Directory dir, DateTime start, {Future<void>? holdStats}) : clock = FakeClock(start) {
    final storage = WeitblickStorage(dir, clock: clock);
    stats = storage.stats;
    source = FakeActivitySource(clock: clock);
    controller = DesktopController(
      source: source,
      settingsRepository: storage.settings,
      stats: stats,
      picker: FakeOwlAnimationPicker(),
      clock: clock,
      ticker: clock,
      tray: tray,
      window: FakeWindow(),
      autostart: FakeAutostart(),
      runner: FakeRunner(),
      systemLocales: const [],
      pauseStore: FilePauseStore(dir),
      drainStats: () async {
        await holdStats;
        await stats.drain();
      },
      onQuit: () async => onQuit?.call(),
    );
  }

  final FakeClock clock;
  final FakeTray tray = FakeTray();
  late final JsonStatsRepository stats;
  late final FakeActivitySource source;
  late final DesktopController controller;
  void Function()? onQuit;

  Future<void> start() async {
    await controller.start();
    source.emitState(ActivityState.active);
  }

  void work(Duration d) => clock.advanceInSteps(
    d,
    const Duration(seconds: 5),
    () => source.emitState(ActivityState.active),
  );
}

void main() {
  late Directory dir;
  final evening = DateTime(2026, 12, 22, 20);
  final four = DateTime(2026, 12, 23, 4);

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('weitblick_lifecycle');
    await WeitblickStorage(dir).settings.save(const WeitblickSettings(onboardingCompleted: true));
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<_App> launch(DateTime at) async {
    final app = _App(dir, at);
    await app.start();
    addTearDown(app.controller.shutdown);
    return app;
  }

  File pauseFile() => File('${dir.path}/paused-until');

  group('quit', () {
    test('the last seconds of screen time are on disk before the process ends', () async {
      final app = await launch(evening);
      app.work(const Duration(seconds: 55));
      String? atExit;
      app.onQuit = () => atExit = File('${dir.path}/stats/2026-12.json').readAsStringSync();
      await app.controller.quit();
      expect(atExit, contains('"2026-12-22": 55000'));

      final next = await launch(evening.add(const Duration(minutes: 1)));
      await next.controller.refreshToday();
      expect(next.controller.today.activeScreenTime, const Duration(seconds: 55));
    });

    test('a second quit waits for the same writes', () async {
      final hold = Completer<void>();
      final app = _App(dir, evening, holdStats: hold.future);
      await app.start();
      var exits = 0;
      app.onQuit = () => exits++;
      final quits = [app.controller.quit(), app.controller.quit()];
      await pumpEventQueue();
      expect(exits, 0);
      hold.complete();
      await Future.wait(quits);
      expect(exits, 2);
    });

    test('a setting changed right before is stored', () async {
      final app = await launch(evening);
      unawaited(app.controller.updateSettings(app.controller.settings.copyWith(sound: false)));
      String? atExit;
      app.onQuit = () => atExit = File('${dir.path}/settings.json').readAsStringSync();
      await app.controller.quit();
      expect(atExit, contains('"sound": false'));
    });
  });

  group('a break started while the card says "done"', () {
    for (final popover in [true, false]) {
      test('shows the card and beeps (popover open: $popover)', () async {
        final h = Harness();
        await h.start();
        addTearDown(h.controller.shutdown);
        await h.work(const Duration(minutes: 20));
        await h.work(const Duration(seconds: 20));
        expect(h.controller.presenter.card.value!.done, isTrue);
        expect(h.runner.beeps, 1);

        if (popover) await h.controller.openPopover();
        h.controller.startBreakNow();
        await h.settle();
        expect(h.window.visible, WindowMode.card);
        expect(h.controller.mode, WindowMode.card);
        expect(h.runner.beeps, 2);

        // The hide timer of the first card must not close the second one.
        await h.work(const Duration(seconds: 5));
        expect(h.window.visible, WindowMode.card);
        expect(h.controller.presenter.card.value!.done, isFalse);
      });
    }

    test('finishing a break behind the popover neither beeps nor takes the window', () async {
      final h = Harness();
      await h.start();
      addTearDown(h.controller.shutdown);
      await h.work(const Duration(minutes: 20));
      await h.controller.openPopover();
      await h.work(const Duration(seconds: 20));
      expect(h.controller.presenter.card.value!.done, isTrue);
      expect(h.window.visible, WindowMode.popover);
      expect(h.runner.beeps, 1);
    });
  });

  group('"until tomorrow"', () {
    Future<void> pauseAndQuit() async {
      final app = await launch(evening);
      app.controller.pauseUntilTomorrow();
      await app.controller.quit();
    }

    test('survives restarts and ends at 04:00', () async {
      await pauseAndQuit();
      // After midnight "until tomorrow" is still the same morning.
      for (final at in [DateTime(2026, 12, 22, 23), DateTime(2026, 12, 23, 3, 59)]) {
        final app = await launch(at);
        expect(app.controller.state.phase, EnginePhase.paused);
        expect(app.controller.state.pausedUntil, four);
        if (at.hour == 3) {
          app.clock.advance(const Duration(minutes: 1));
          expect(app.controller.state.phase, EnginePhase.focusing);
        }
        await app.controller.quit();
      }
      expect(pauseFile().existsSync(), isFalse);
    });

    test('is over when the app starts at 04:00', () async {
      await pauseAndQuit();
      final app = await launch(four);
      expect(app.controller.state.phase, EnginePhase.focusing);
      await app.controller.quit();
      expect(pauseFile().existsSync(), isFalse);
    });

    final cancels = <String, void Function(DesktopController)>{
      'resume': (c) => c.resume(),
      'break now': (c) => c.startBreakNow(),
      'one hour': (c) => c.pauseOneHour(),
    };
    for (final MapEntry(key: name, value: cancel) in cancels.entries) {
      test('is not restored after "$name", even when quitting at once', () async {
        final app = await launch(evening);
        app.controller.pauseUntilTomorrow();
        cancel(app.controller);
        await app.controller.quit();
        final next = await launch(evening.add(const Duration(minutes: 1)));
        expect(next.controller.state.phase, EnginePhase.focusing);
      });

      test('a restored pause can be cancelled with "$name"', () async {
        await pauseAndQuit();
        final app = await launch(evening);
        cancel(app.controller);
        await app.controller.quit();
        final next = await launch(evening);
        expect(next.controller.state.phase, EnginePhase.focusing);
      });
    }

    test('ignores a damaged file and a date from a wrong clock', () async {
      for (final content in ['nonsense', '2031-01-01T04:00:00.000']) {
        pauseFile().writeAsStringSync(content);
        final app = await launch(evening);
        expect(app.controller.state.phase, EnginePhase.focusing);
        await app.controller.quit();
      }
    });
  });
}
