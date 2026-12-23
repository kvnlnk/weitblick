import 'package:test/test.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';

void main() {
  group('WindowsIdleProbe.idleBetween', () {
    Duration idle(int lastInput, int now) =>
        WindowsIdleProbe.idleBetween(lastInput: lastInput, now: now);

    test('is the distance between the two tick counts', () {
      expect(idle(1000, 61000), const Duration(minutes: 1));
      expect(idle(5, 5), Duration.zero);
    });

    test('survives the tick count starting over after 49.7 days', () {
      expect(idle(0xFFFFFFFF, 999), const Duration(seconds: 1));
    });

    test('input newer than the tick count is no idle time', () {
      expect(idle(1010, 1000), Duration.zero);
    });
  });

  test('WindowsLockProbe.lockedFrom', () {
    bool? locked(int state, int flags) =>
        WindowsLockProbe.lockedFrom(sessionState: state, sessionFlags: flags);

    expect(locked(0, 0), isTrue, reason: 'WTS_SESSIONSTATE_LOCK');
    expect(locked(0, 1), isFalse, reason: 'WTS_SESSIONSTATE_UNLOCK');
    expect(locked(0, -1), isNull, reason: 'WTS_SESSIONSTATE_UNKNOWN');
    expect(locked(4, 1), isTrue, reason: 'WTSDisconnected: another user is in front');
  });

  test('WindowsFullscreenProbe.fullscreenFrom', () {
    final fullscreen = [
      for (var state = 1; state <= 7; state++)
        if (WindowsFullscreenProbe.fullscreenFrom(state)) state,
    ];
    expect(fullscreen, [2, 3, 4], reason: 'busy, D3D fullscreen, presentation mode');
  });

  test('the probes answer on Windows', testOn: 'windows', () async {
    expect(await WindowsIdleProbe().idleTime(), isNotNull);
    expect(await WindowsFullscreenProbe().isFullscreen(), isNotNull);
    expect(WindowsShellTheme().isTaskbarLight, returnsNormally);
  });
}
