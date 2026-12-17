import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:weitblick_desktop_platform/src/probes.dart';

/// Time since the last keyboard or mouse input (`GetLastInputInfo`).
///
/// The Win32 calls of this file are not covered by automated tests (see the
/// example CLI); what their answers mean is, through the static methods.
final class WindowsIdleProbe implements IdleProbe {
  /// Creates the probe; the library is loaded on first use.
  new();

  late final DynamicLibrary _user32 = DynamicLibrary.open('user32.dll');
  late final DynamicLibrary _kernel32 = DynamicLibrary.open('kernel32.dll');
  late final int Function(Pointer<Uint32>) _getLastInputInfo = _user32
      .lookupFunction<Int32 Function(Pointer<Uint32>), int Function(Pointer<Uint32>)>(
        'GetLastInputInfo',
      );
  late final int Function() _getTickCount = _kernel32
      .lookupFunction<Uint32 Function(), int Function()>('GetTickCount');

  @override
  String get name => 'windows';

  @override
  Future<Duration?> idleTime() async => _idleTime();

  Duration? _idleTime() => using((arena) {
    // LASTINPUTINFO: UINT cbSize, DWORD dwTime.
    final info = arena<Uint32>(2);
    info[0] = 2 * sizeOf<Uint32>();
    if (_getLastInputInfo(info) == 0) return null;
    return idleBetween(lastInput: info[1], now: _getTickCount());
  });

  /// Time between two `GetTickCount` values. They are 32 bits wide and start
  /// over at zero every 49.7 days.
  static Duration idleBetween({required int lastInput, required int now}) {
    final milliseconds = (now - lastInput) & 0xFFFFFFFF;
    // Input that arrived between the two calls is newer than `now`.
    return milliseconds > 0x7FFFFFFF ? Duration.zero : Duration(milliseconds: milliseconds);
  }
}

/// Whether the session is locked or switched away from (`WTSSessionInfoEx`).
///
/// Not `OpenInputDesktop`, which also fails while the elevation prompt (UAC) is
/// open: that would count as a locked screen and restart the interval.
final class WindowsLockProbe implements LockProbe {
  /// Creates the probe; the library is loaded on first use.
  new();

  static const _currentSession = 0xFFFFFFFF;
  static const _sessionInfoEx = 25;
  static const _stateActive = 0;
  static const _flagLocked = 0;
  static const _flagUnlocked = 1;

  late final DynamicLibrary _wtsapi32 = DynamicLibrary.open('wtsapi32.dll');
  late final int Function(Pointer<Void>, int, int, Pointer<Pointer<Int32>>, Pointer<Uint32>)
  _query = _wtsapi32
      .lookupFunction<
        Int32 Function(Pointer<Void>, Uint32, Int32, Pointer<Pointer<Int32>>, Pointer<Uint32>),
        int Function(Pointer<Void>, int, int, Pointer<Pointer<Int32>>, Pointer<Uint32>)
      >('WTSQuerySessionInformationW');
  late final void Function(Pointer<Int32>) _free = _wtsapi32
      .lookupFunction<Void Function(Pointer<Int32>), void Function(Pointer<Int32>)>(
        'WTSFreeMemory',
      );

  @override
  String get name => 'windows';

  @override
  Future<bool?> isLocked() async => _isLocked();

  bool? _isLocked() => using((arena) {
    final buffer = arena<Pointer<Int32>>();
    final bytes = arena<Uint32>();
    if (_query(nullptr, _currentSession, _sessionInfoEx, buffer, bytes) == 0) return null;
    try {
      // WTSINFOEXW: DWORD Level, 4 bytes of padding, then SessionId,
      // SessionState and SessionFlags.
      if (bytes.value < 5 * sizeOf<Int32>() || buffer.value[0] != 1) return null;
      return lockedFrom(sessionState: buffer.value[3], sessionFlags: buffer.value[4]);
    } finally {
      _free(buffer.value);
    }
  });

  /// The meaning of `SessionState` and `SessionFlags`, `null` if Windows does
  /// not know. Another user being in front (fast user switching) counts as
  /// locked: the screen does not show this session.
  static bool? lockedFrom({required int sessionState, required int sessionFlags}) {
    if (sessionState != _stateActive) return true;
    return switch (sessionFlags) {
      _flagLocked => true,
      _flagUnlocked => false,
      _ => null,
    };
  }
}

/// Whether an app runs in fullscreen (`SHQueryUserNotificationState`, which
/// Windows itself uses to hold back notifications).
final class WindowsFullscreenProbe implements FullscreenProbe {
  /// Creates the probe; the library is loaded on first use.
  new();

  static const _busy = 2;
  static const _d3dFullscreen = 3;
  static const _presentationMode = 4;

  late final DynamicLibrary _shell32 = DynamicLibrary.open('shell32.dll');
  late final int Function(Pointer<Int32>) _query = _shell32
      .lookupFunction<Int32 Function(Pointer<Int32>), int Function(Pointer<Int32>)>(
        'SHQueryUserNotificationState',
      );

  @override
  String get name => 'windows';

  @override
  Future<bool?> isFullscreen() async => _isFullscreen();

  bool? _isFullscreen() => using((arena) {
    final state = arena<Int32>();
    return _query(state) == 0 ? fullscreenFrom(state.value) : null;
  });

  /// Whether a `QUERY_USER_NOTIFICATION_STATE` stands for a fullscreen app, a
  /// fullscreen game or the presentation mode.
  static bool fullscreenFrom(int state) =>
      state == _busy || state == _d3dFullscreen || state == _presentationMode;
}

/// Colors of the Windows shell.
final class WindowsShellTheme {
  /// Creates the reader; the library is loaded on first use.
  new();

  static const _currentUser = 0x80000001;
  static const _restrictToDword = 0x00000010;

  late final DynamicLibrary _advapi32 = DynamicLibrary.open('advapi32.dll');
  late final int Function(
    int,
    Pointer<Utf16>,
    Pointer<Utf16>,
    int,
    Pointer<Uint32>,
    Pointer<Uint32>,
    Pointer<Uint32>,
  )
  _regGetValue = _advapi32
      .lookupFunction<
        Int32 Function(
          IntPtr,
          Pointer<Utf16>,
          Pointer<Utf16>,
          Uint32,
          Pointer<Uint32>,
          Pointer<Uint32>,
          Pointer<Uint32>,
        ),
        int Function(
          int,
          Pointer<Utf16>,
          Pointer<Utf16>,
          int,
          Pointer<Uint32>,
          Pointer<Uint32>,
          Pointer<Uint32>,
        )
      >('RegGetValueW');

  /// Whether the taskbar is light. It has its own setting, apart from the one
  /// for apps; Windows versions without it have a dark taskbar.
  bool isTaskbarLight() => using((arena) {
    final value = arena<Uint32>();
    final size = arena<Uint32>()..value = sizeOf<Uint32>();
    final result = _regGetValue(
      _currentUser,
      r'Software\Microsoft\Windows\CurrentVersion\Themes\Personalize'.toNativeUtf16(
        allocator: arena,
      ),
      'SystemUsesLightTheme'.toNativeUtf16(allocator: arena),
      _restrictToDword,
      nullptr,
      value,
      size,
    );
    return result == 0 && value.value != 0;
  });
}
