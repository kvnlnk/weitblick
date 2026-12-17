import 'dart:async';

import 'package:test/test.dart';
import 'package:weitblick_core/testing.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';

/// Idle probe whose answer the test sets; `null` means "not available".
final class FakeIdleProbe implements IdleProbe {
  new(this.name, [this.idle]);

  @override
  final String name;
  Duration? idle;
  int calls = 0;

  @override
  Future<Duration?> idleTime() async {
    calls++;
    return idle;
  }
}

/// Lock probe whose answer the test sets; `null` means "not available".
final class FakeLockProbe implements LockProbe {
  new([this.locked = false]);

  @override
  String get name => 'fake-lock';
  bool? locked;

  @override
  Future<bool?> isLocked() async => locked;
}

/// Fullscreen probe whose answer the test sets; `null` means "not available".
final class FakeFullscreenProbe implements FullscreenProbe {
  bool? fullscreen = false;

  @override
  String get name => 'fake-fullscreen';

  @override
  Future<bool?> isFullscreen() async => fullscreen;
}

void main() {
  late FakeClock clock;
  late List<ActivitySample> samples;

  setUp(() {
    clock = FakeClock();
    samples = [];
  });

  DesktopActivitySource source({
    List<IdleProbe>? idle,
    LockProbe? lock,
    FullscreenProbe? fullscreen,
  }) {
    final s = DesktopActivitySource(
      idleProbes: idle ?? [FakeIdleProbe('mutter', Duration.zero)],
      lockProbe: lock ?? FakeLockProbe(),
      fullscreenProbe: fullscreen,
      clock: clock,
      ticker: clock,
    );
    s.samples.listen(samples.add);
    return s;
  }

  /// Advances the clock in one-second steps and lets the async probes answer.
  Future<void> advance(Duration d) async {
    for (var i = 0; i < d.inSeconds; i++) {
      clock.advance(const Duration(seconds: 1));
      await pumpEventQueue();
    }
  }

  test('emits a sample right after start and then every 5 seconds', () async {
    final probe = FakeIdleProbe('mutter', const Duration(seconds: 42));
    final s = source(idle: [probe]);

    await s.start();
    await pumpEventQueue();
    expect(samples.single.state, ActivityState.active);
    expect(samples.single.idleFor, const Duration(seconds: 42));
    expect(samples.single.at, clock.now());

    await advance(const Duration(seconds: 4));
    expect(samples, hasLength(1));
    await advance(const Duration(seconds: 1));
    expect(samples, hasLength(2));
    await advance(const Duration(seconds: 10));
    expect(samples, hasLength(4));
  });

  test('stops polling after stop()', () async {
    final probe = FakeIdleProbe('mutter', Duration.zero);
    final s = source(idle: [probe]);
    await s.start();
    await s.stop();
    await pumpEventQueue();
    final calls = probe.calls;

    await advance(const Duration(seconds: 30));
    expect(probe.calls, calls);
    expect(samples, hasLength(1));
    expect(clock.activeTickers, 0);
  });

  group('lock', () {
    test('a locked session yields locked samples', () async {
      final lock = FakeLockProbe(true);
      final s = source(idle: [FakeIdleProbe('mutter', const Duration(minutes: 3))], lock: lock);
      await s.start();
      await pumpEventQueue();
      expect(samples.single.state, ActivityState.locked);

      lock.locked = false;
      await advance(const Duration(seconds: 5));
      expect(samples.last.state, ActivityState.active);
      expect(samples.last.idleFor, const Duration(minutes: 3));
    });

    test('an unavailable lock probe counts as unlocked', () async {
      final s = source(lock: FakeLockProbe(null));
      await s.start();
      await pumpEventQueue();
      expect(samples.single.state, ActivityState.active);
    });
  });

  group('fullscreen', () {
    test('a fullscreen app is reported with the sample', () async {
      final probe = FakeFullscreenProbe()..fullscreen = true;
      final s = source(fullscreen: probe);
      await s.start();
      await pumpEventQueue();
      expect(samples.single.fullscreenAppActive, isTrue);

      probe.fullscreen = false;
      await advance(const Duration(seconds: 5));
      expect(samples.last.fullscreenAppActive, isFalse);
    });

    test('without a probe or an answer no app counts as fullscreen', () async {
      final s = source(fullscreen: FakeFullscreenProbe()..fullscreen = null);
      await s.start();
      await pumpEventQueue();
      expect(samples.single.fullscreenAppActive, isFalse);

      samples.clear();
      await source().start();
      await pumpEventQueue();
      expect(samples.single.fullscreenAppActive, isFalse);
    });
  });

  group('backend selection', () {
    test('uses the first idle backend that answers and reports it', () async {
      final mutter = FakeIdleProbe('gnome-mutter');
      final screensaver = FakeIdleProbe('freedesktop-screensaver', const Duration(seconds: 7));
      final x11 = FakeIdleProbe('x11', const Duration(seconds: 9));
      final s = source(idle: [mutter, screensaver, x11]);

      expect(s.diagnostics().idleBackend, isNull);
      await s.start();
      await pumpEventQueue();
      expect(samples.single.idleFor, const Duration(seconds: 7));
      expect(s.diagnostics().idleBackend, 'freedesktop-screensaver');
      expect(s.diagnostics().lockBackend, 'fake-lock');

      await advance(const Duration(seconds: 10));
      expect(x11.calls, 0);
    });

    test('switches to the next backend when the current one stops answering', () async {
      final mutter = FakeIdleProbe('gnome-mutter', Duration.zero);
      final x11 = FakeIdleProbe('x11', const Duration(seconds: 9));
      final s = source(idle: [mutter, x11]);
      await s.start();
      await pumpEventQueue();
      expect(s.diagnostics().idleBackend, 'gnome-mutter');

      mutter.idle = null;
      await advance(const Duration(seconds: 5));
      expect(samples.last.idleFor, const Duration(seconds: 9));
      expect(s.diagnostics().idleBackend, 'x11');

      mutter.idle = const Duration(seconds: 1);
      await advance(const Duration(seconds: 5));
      expect(s.diagnostics().idleBackend, 'x11');
    });

    test('without any idle backend the user counts as active, locks still count', () async {
      final lock = FakeLockProbe();
      final s = source(idle: [FakeIdleProbe('gnome-mutter'), FakeIdleProbe('x11')], lock: lock);
      await s.start();
      await pumpEventQueue();
      expect(samples.single.state, ActivityState.active);
      expect(samples.single.idleFor, Duration.zero);
      expect(s.diagnostics().idleBackend, isNull);

      lock.locked = true;
      await advance(const Duration(seconds: 5));
      expect(samples.last.state, ActivityState.locked);
    });

    test('diagnostics report a missing lock backend', () async {
      final s = source(lock: FakeLockProbe(null));
      await s.start();
      await pumpEventQueue();
      expect(s.diagnostics().lockBackend, isNull);
    });
  });

  group('close', () {
    test('runs every closer even if one throws, then rethrows', () async {
      final closed = <String>[];
      final s = DesktopActivitySource(
        idleProbes: [FakeIdleProbe('mutter', Duration.zero)],
        lockProbe: FakeLockProbe(),
        clock: clock,
        ticker: clock,
        closers: [
          () async => closed.add('session'),
          () async => throw StateError('bus broken'),
          () async => closed.add('x11'),
        ],
      );
      await expectLater(s.close(), throwsStateError);
      expect(closed, ['session', 'x11']);
    });

    test('a concurrent close waits for the first one and sees its error', () async {
      final release = Completer<void>();
      final s = DesktopActivitySource(
        idleProbes: [FakeIdleProbe('mutter', Duration.zero)],
        lockProbe: FakeLockProbe(),
        clock: clock,
        ticker: clock,
        closers: [() => release.future, () async => throw StateError('bus broken')],
      );
      final first = s.close();
      var secondDone = false;
      final second = s.close().whenComplete(() => secondDone = true);
      await pumpEventQueue();
      expect(secondDone, isFalse);

      final expectations = [
        expectLater(first, throwsStateError),
        expectLater(second, throwsStateError),
      ];
      release.complete();
      await Future.wait(expectations);
    });

    test('completes the sample stream, is idempotent and forbids a restart', () async {
      final s = source();
      var done = false;
      s.samples.listen(null, onDone: () => done = true);
      await s.start();
      await s.close();
      await s.close();
      await pumpEventQueue();
      expect(done, isTrue);
      expect(clock.activeTickers, 0);
      expect(s.start, throwsStateError);
    });
  });

  group('X11 fallback', () {
    test('is only used in real X11 sessions, never under Wayland', () {
      expect(
        DesktopActivitySource.isX11Session({'XDG_SESSION_TYPE': 'x11', 'DISPLAY': ':0'}),
        isTrue,
      );
      expect(
        DesktopActivitySource.isX11Session({
          'XDG_SESSION_TYPE': 'wayland',
          'DISPLAY': ':0',
          'WAYLAND_DISPLAY': 'wayland-0',
        }),
        isFalse,
      );
      expect(DesktopActivitySource.isX11Session({'DISPLAY': ':0'}), isTrue);
      expect(
        DesktopActivitySource.isX11Session({'DISPLAY': ':0', 'WAYLAND_DISPLAY': 'wayland-0'}),
        isFalse,
      );
      expect(DesktopActivitySource.isX11Session({}), isFalse);
    });
  });

  group('misbehaving backends', () {
    test('a hanging backend times out after one poll and the next one is used', () async {
      final hanging = _HangingProbe();
      final lock = FakeLockProbe();
      final s = source(
        idle: [hanging, FakeIdleProbe('x11', const Duration(seconds: 9))],
        lock: lock,
      );
      unawaited(s.start());
      await pumpEventQueue();
      expect(samples, isEmpty);

      await advance(const Duration(seconds: 5));
      expect(samples.single.idleFor, const Duration(seconds: 9));
      expect(s.diagnostics().idleBackend, 'x11');

      lock.locked = true;
      await advance(const Duration(seconds: 5));
      expect(samples.last.state, ActivityState.locked);
      expect(hanging.calls, 1);
    });

    test('the lock state matches the sample time after a slow idle query', () async {
      final lock = FakeLockProbe();
      final s = source(idle: [_HangingProbe()], lock: lock);
      unawaited(s.start());
      await pumpEventQueue();

      lock.locked = true;
      await advance(const Duration(seconds: 5));
      expect(samples.single.state, ActivityState.locked);
    });

    test('a measurement from before stop() is discarded after a restart', () async {
      final hanging = _HangingProbe();
      final s = source(idle: [hanging, FakeIdleProbe('x11', const Duration(seconds: 2))]);
      unawaited(s.start());
      await pumpEventQueue();
      await s.stop();

      unawaited(s.start());
      await pumpEventQueue();
      expect(samples.single.idleFor, const Duration(seconds: 2));

      hanging.answer(const Duration(minutes: 30));
      await pumpEventQueue();
      expect(samples, hasLength(1));
    });

    test('stop() releases a waiting measurement without further queries', () async {
      final lock = _CountingLockProbe();
      final s = source(idle: [_HangingProbe()], lock: lock);
      var started = false;
      unawaited(s.start().then((_) => started = true));
      await pumpEventQueue();

      await s.stop();
      await pumpEventQueue();
      expect(started, isTrue);
      expect(lock.calls, 0);
      expect(samples, isEmpty);
    });

    test('a backend is not asked again while its last query is unanswered', () async {
      final hanging = _HangingProbe();
      final lock = _HangingLockProbe();
      final s = source(idle: [hanging], lock: lock);
      unawaited(s.start());
      await pumpEventQueue();

      await advance(const Duration(seconds: 30));
      expect(hanging.calls, 1);
      expect(lock.calls, 1);
      expect(samples, isNotEmpty);
      expect(samples.last.state, ActivityState.active);

      hanging.answer(const Duration(seconds: 3));
      await advance(const Duration(seconds: 10));
      expect(hanging.calls, greaterThan(1));
    });

    test('a backend that throws counts as unavailable', () async {
      final s = source(
        idle: [_ThrowingProbe(), FakeIdleProbe('x11', const Duration(seconds: 2))],
        lock: _ThrowingLockProbe(),
      );
      await s.start();
      await pumpEventQueue();
      expect(samples.single.idleFor, const Duration(seconds: 2));
      expect(samples.single.state, ActivityState.active);
      expect(s.diagnostics().idleBackend, 'x11');
      expect(s.diagnostics().lockBackend, isNull);
    });
  });
}

/// Never answers its first call (until [answer]); later calls return [next]
/// at once, or hang as well if [next] is null.
final class _HangingProbe implements IdleProbe {
  int calls = 0;
  Duration? next;
  final _first = Completer<Duration?>();

  @override
  String get name => 'hanging';

  void answer(Duration d) => _first.complete(d);

  @override
  Future<Duration?> idleTime() {
    calls++;
    if (calls == 1) return _first.future;
    final n = next;
    return n == null ? Completer<Duration?>().future : Future.value(n);
  }
}

final class _ThrowingProbe implements IdleProbe {
  @override
  String get name => 'throwing';

  @override
  Future<Duration?> idleTime() async => throw StateError('broken');
}

final class _ThrowingLockProbe implements LockProbe {
  @override
  String get name => 'throwing-lock';

  @override
  Future<bool?> isLocked() async => throw StateError('broken');
}

final class _CountingLockProbe implements LockProbe {
  int calls = 0;

  @override
  String get name => 'counting-lock';

  @override
  Future<bool?> isLocked() async {
    calls++;
    return false;
  }
}

/// Never answers.
final class _HangingLockProbe implements LockProbe {
  int calls = 0;

  @override
  String get name => 'hanging-lock';

  @override
  Future<bool?> isLocked() {
    calls++;
    return Completer<bool?>().future;
  }
}
