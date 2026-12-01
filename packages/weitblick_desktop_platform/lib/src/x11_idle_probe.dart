import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:weitblick_desktop_platform/src/probes.dart';

/// Idle time from the X11 screen saver extension (`XScreenSaverQueryInfo`).
///
/// Only meaningful in an X11 session: under Wayland, XWayland only sees input
/// to X11 windows. Not covered by automated tests; see the example CLI.
final class X11IdleProbe implements IdleProbe {
  /// Creates the probe; the libraries are loaded on first use.
  new();

  _Xss? _xss;
  bool _failed = false;

  @override
  String get name => 'x11';

  /// Closes the X display connection; the probe is unavailable afterwards.
  void close() {
    _xss?.close();
    _xss = null;
    _failed = true;
  }

  @override
  Future<Duration?> idleTime() async {
    if (_failed) return null;
    try {
      final xss = _xss ??= _Xss.open();
      return xss.idleTime();
    } on Object {
      _failed = true;
      return null;
    }
  }
}

/// Layout of `XScreenSaverInfo` from `<X11/extensions/scrnsaver.h>`.
final class _XScreenSaverInfo extends Struct {
  @UnsignedLong()
  external int window;
  @Int()
  external int state;
  @Int()
  external int kind;
  @UnsignedLong()
  external int tilOrSince;
  @UnsignedLong()
  external int idle;
  @UnsignedLong()
  external int eventMask;
}

typedef _XOpenDisplayC = Pointer<Void> Function(Pointer<Utf8>);
typedef _XCloseDisplayC = Int Function(Pointer<Void>);
typedef _XCloseDisplayDart = int Function(Pointer<Void>);
typedef _XDefaultRootWindowC = UnsignedLong Function(Pointer<Void>);
typedef _XDefaultRootWindowDart = int Function(Pointer<Void>);
typedef _XssQueryExtensionC = Int Function(Pointer<Void>, Pointer<Int>, Pointer<Int>);
typedef _XssQueryExtensionDart = int Function(Pointer<Void>, Pointer<Int>, Pointer<Int>);
typedef _XssQueryInfoC = Int Function(Pointer<Void>, UnsignedLong, Pointer<_XScreenSaverInfo>);
typedef _XssQueryInfoDart = int Function(Pointer<Void>, int, Pointer<_XScreenSaverInfo>);

/// Open connection to the X server with the screen saver extension.
final class _Xss {
  new _create(this._display, this._root, this._queryInfo, this._closeDisplay);

  /// Throws if a library, the display or the extension is missing.
  factory open() {
    final x11 = DynamicLibrary.open('libX11.so.6');
    final xss = DynamicLibrary.open('libXss.so.1');
    final closeDisplay = x11.lookupFunction<_XCloseDisplayC, _XCloseDisplayDart>('XCloseDisplay');
    final display = x11.lookupFunction<_XOpenDisplayC, _XOpenDisplayC>('XOpenDisplay')(nullptr);
    if (display == nullptr) throw StateError('no X display');
    try {
      return _setUpXss(x11, xss, display, closeDisplay);
    } on Object {
      closeDisplay(display);
      rethrow;
    }
  }

  final Pointer<Void> _display;
  final int _root;
  final _XssQueryInfoDart _queryInfo;
  final _XCloseDisplayDart _closeDisplay;

  void close() => _closeDisplay(_display);

  Duration? idleTime() => using((arena) {
    final info = arena<_XScreenSaverInfo>();
    if (_queryInfo(_display, _root, info) == 0) return null;
    return Duration(milliseconds: info.ref.idle);
  });
}

/// Finishes [_Xss.open] once the display is open; throws if the extension is missing.
_Xss _setUpXss(
  DynamicLibrary x11,
  DynamicLibrary xss,
  Pointer<Void> display,
  _XCloseDisplayDart closeDisplay,
) {
  final root = x11.lookupFunction<_XDefaultRootWindowC, _XDefaultRootWindowDart>(
    'XDefaultRootWindow',
  )(display);
  final hasExtension = using((arena) {
    final event = arena<Int>();
    final error = arena<Int>();
    return xss.lookupFunction<_XssQueryExtensionC, _XssQueryExtensionDart>(
          'XScreenSaverQueryExtension',
        )(display, event, error) !=
        0;
  });
  if (!hasExtension) throw StateError('no MIT-SCREEN-SAVER extension');
  final queryInfo = xss.lookupFunction<_XssQueryInfoC, _XssQueryInfoDart>('XScreenSaverQueryInfo');
  return _Xss._create(display, root, queryInfo, closeDisplay);
}
