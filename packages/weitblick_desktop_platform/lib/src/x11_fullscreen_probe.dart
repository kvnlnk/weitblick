import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:weitblick_desktop_platform/src/probes.dart';

/// Fullscreen state of the active X11 window, from the window manager hints
/// `_NET_ACTIVE_WINDOW` and `_NET_WM_STATE` (EWMH).
///
/// Uses XCB instead of Xlib: the active window can close between the two
/// queries, and Xlib's default handler ends the process on such an error.
final class X11FullscreenProbe implements FullscreenProbe {
  /// Creates the probe; the library is loaded on first use. [display] defaults
  /// to `$DISPLAY`.
  ///
  /// XWayland does not know native Wayland windows. Pass [seesAllWindows] as
  /// false there, so that only a fullscreen X11 window counts as an answer.
  new({this.seesAllWindows = true, this.display});

  /// Whether every window of the session is an X11 window.
  final bool seesAllWindows;

  /// The X display to connect to, or `null` for `$DISPLAY`.
  final String? display;

  _Xcb? _xcb;
  bool _failed = false;

  @override
  String get name => seesAllWindows ? 'x11' : 'xwayland';

  /// Closes the X connection; the probe is unavailable afterwards.
  void close() {
    _xcb?.close();
    _xcb = null;
    _failed = true;
  }

  @override
  Future<bool?> isFullscreen() async {
    if (_failed) return null;
    try {
      final xcb = _xcb ??= _Xcb.open(display);
      final fullscreen = xcb.isActiveWindowFullscreen();
      if (!xcb.isConnected) {
        close();
        return null;
      }
      return seesAllWindows || (fullscreen ?? false) ? fullscreen : null;
    } on Object {
      close();
      return null;
    }
  }
}

/// `xcb_*_cookie_t`: the sequence number of a request.
final class _Cookie extends Struct {
  @UnsignedInt()
  external int sequence;
}

/// `xcb_screen_iterator_t`; the screen starts with its root window id.
final class _ScreenIterator extends Struct {
  external Pointer<Uint32> data;
  @Int()
  external int rem;
  @Int()
  external int index;
}

/// `xcb_intern_atom_reply_t`.
final class _InternAtomReply extends Struct {
  @Uint8()
  external int responseType;
  @Uint8()
  external int pad0;
  @Uint16()
  external int sequence;
  @Uint32()
  external int length;
  @Uint32()
  external int atom;
}

/// Head of `xcb_get_property_reply_t`.
final class _GetPropertyReply extends Struct {
  @Uint8()
  external int responseType;
  @Uint8()
  external int format;
  @Uint16()
  external int sequence;
  @Uint32()
  external int length;
  @Uint32()
  external int type;
  @Uint32()
  external int bytesAfter;
  @Uint32()
  external int valueLen;
}

typedef _ConnectC = Pointer<Void> Function(Pointer<Utf8>, Pointer<Int>);
typedef _ConnectDart = Pointer<Void> Function(Pointer<Utf8>, Pointer<Int>);
typedef _DisconnectC = Void Function(Pointer<Void>);
typedef _DisconnectDart = void Function(Pointer<Void>);
typedef _HasErrorC = Int Function(Pointer<Void>);
typedef _HasErrorDart = int Function(Pointer<Void>);
typedef _GetSetup = Pointer<Void> Function(Pointer<Void>);
typedef _RootsIterator = _ScreenIterator Function(Pointer<Void>);
typedef _InternAtomC = _Cookie Function(Pointer<Void>, Uint8, Uint16, Pointer<Utf8>);
typedef _InternAtomDart = _Cookie Function(Pointer<Void>, int, int, Pointer<Utf8>);
typedef _InternAtomReplyFn = Pointer<_InternAtomReply> Function(
  Pointer<Void>,
  _Cookie,
  Pointer<Pointer<Void>>,
);
typedef _GetPropertyC = _Cookie Function(
  Pointer<Void>,
  Uint8,
  Uint32,
  Uint32,
  Uint32,
  Uint32,
  Uint32,
);
typedef _GetPropertyDart = _Cookie Function(Pointer<Void>, int, int, int, int, int, int);
typedef _GetPropertyReplyFn = Pointer<_GetPropertyReply> Function(
  Pointer<Void>,
  _Cookie,
  Pointer<Pointer<Void>>,
);
typedef _GetPropertyValue = Pointer<Uint32> Function(Pointer<_GetPropertyReply>);

/// Open XCB connection with the functions and atoms the probe needs.
final class _Xcb {
  new _(this._lib, this._connection);

  /// Throws if the library or the display is missing.
  factory open(String? display) {
    final lib = DynamicLibrary.open('libxcb.so.1');
    final connection = using(
      (arena) => lib.lookupFunction<_ConnectC, _ConnectDart>('xcb_connect')(
        display?.toNativeUtf8(allocator: arena) ?? nullptr,
        nullptr,
      ),
    );
    // xcb_connect never returns null: a failed connection carries an error
    // and still has to be released.
    final xcb = _Xcb._(lib, connection);
    if (!xcb.isConnected) {
      xcb.close();
      throw StateError('no X display');
    }
    return xcb;
  }

  final DynamicLibrary _lib;
  final Pointer<Void> _connection;

  late final _HasErrorDart _hasError = _lib.lookupFunction<_HasErrorC, _HasErrorDart>(
    'xcb_connection_has_error',
  );
  late final _InternAtomDart _internAtom = _lib.lookupFunction<_InternAtomC, _InternAtomDart>(
    'xcb_intern_atom',
  );
  late final _InternAtomReplyFn _internAtomReply = _lib
      .lookupFunction<_InternAtomReplyFn, _InternAtomReplyFn>('xcb_intern_atom_reply');
  late final _GetPropertyDart _getProperty = _lib.lookupFunction<_GetPropertyC, _GetPropertyDart>(
    'xcb_get_property',
  );
  late final _GetPropertyReplyFn _getPropertyReply = _lib
      .lookupFunction<_GetPropertyReplyFn, _GetPropertyReplyFn>('xcb_get_property_reply');
  late final _GetPropertyValue _getPropertyValue = _lib
      .lookupFunction<_GetPropertyValue, _GetPropertyValue>('xcb_get_property_value');

  late final int _root = _lib
      .lookupFunction<_RootsIterator, _RootsIterator>('xcb_setup_roots_iterator')(
        _lib.lookupFunction<_GetSetup, _GetSetup>('xcb_get_setup')(_connection),
      )
      .data
      .value;
  late final int _activeWindow = _atom('_NET_ACTIVE_WINDOW');
  late final int _wmState = _atom('_NET_WM_STATE');
  late final int _wmStateFullscreen = _atom('_NET_WM_STATE_FULLSCREEN');

  bool get isConnected => _hasError(_connection) == 0;

  void close() => _lib.lookupFunction<_DisconnectC, _DisconnectDart>('xcb_disconnect')(_connection);

  /// `null` if no window manager publishes the active window.
  bool? isActiveWindowFullscreen() {
    final active = _property(_root, _activeWindow);
    if (active == null || active.isEmpty) return null;
    if (active.first == 0) return false;
    // A window without the property, or one that just closed, is not fullscreen.
    return _property(active.first, _wmState)?.contains(_wmStateFullscreen) ?? false;
  }

  int _atom(String name) => using((arena) {
    final cookie = _internAtom(_connection, 0, name.length, name.toNativeUtf8(allocator: arena));
    final error = arena<Pointer<Void>>()..value = nullptr;
    final reply = _internAtomReply(_connection, cookie, error);
    if (error.value != nullptr) malloc.free(error.value);
    if (reply == nullptr) throw StateError('cannot intern $name');
    final atom = reply.ref.atom;
    malloc.free(reply);
    return atom;
  });

  /// The 32-bit values of a window property, or `null` if it is missing or the
  /// window is gone.
  List<int>? _property(int window, int property) => using((arena) {
    const anyType = 0;
    const maxLength = 1024;
    final cookie = _getProperty(_connection, 0, window, property, anyType, 0, maxLength);
    final error = arena<Pointer<Void>>()..value = nullptr;
    final reply = _getPropertyReply(_connection, cookie, error);
    if (error.value != nullptr) malloc.free(error.value);
    if (reply == nullptr) return null;
    final values = reply.ref.format == 32
        ? List.of(_getPropertyValue(reply).asTypedList(reply.ref.valueLen))
        : null;
    malloc.free(reply);
    return values;
  });
}
