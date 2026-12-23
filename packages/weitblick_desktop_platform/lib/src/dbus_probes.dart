import 'package:dbus/dbus.dart';
import 'package:weitblick_desktop_platform/src/probes.dart';

/// Idle time from GNOME's `org.gnome.Mutter.IdleMonitor` (works on Wayland and X11).
final class MutterIdleProbe implements IdleProbe {
  /// Creates the probe on the session bus.
  new(this._client);

  final DBusClient _client;

  @override
  String get name => 'gnome-mutter';

  @override
  Future<Duration?> idleTime() async {
    final reply = await _call(
      _client,
      destination: 'org.gnome.Mutter.IdleMonitor',
      path: '/org/gnome/Mutter/IdleMonitor/Core',
      interface: 'org.gnome.Mutter.IdleMonitor',
      method: 'GetIdletime',
      signature: 't',
    );
    return reply == null ? null : Duration(milliseconds: reply.asUint64());
  }
}

/// Idle time from `org.freedesktop.ScreenSaver.GetSessionIdleTime` (KDE Plasma).
///
/// GNOME answers this method with `NotSupported`, which makes the probe unavailable.
final class ScreenSaverIdleProbe implements IdleProbe {
  /// Creates the probe on the session bus. The specification defines the reply
  /// in seconds, but KDE Plasma returns milliseconds: pass [replyInMilliseconds]
  /// there (see [isKdeSession]).
  new(this._client, {this.replyInMilliseconds = false});

  final DBusClient _client;

  /// Whether the reply is read as milliseconds instead of seconds.
  final bool replyInMilliseconds;

  /// Whether [env] describes a KDE Plasma session.
  static bool isKdeSession(Map<String, String> env) =>
      (env['XDG_CURRENT_DESKTOP'] ?? '').split(':').contains('KDE');

  @override
  String get name => 'freedesktop-screensaver';

  @override
  Future<Duration?> idleTime() async {
    final reply = await _call(
      _client,
      destination: 'org.freedesktop.ScreenSaver',
      path: '/org/freedesktop/ScreenSaver',
      interface: 'org.freedesktop.ScreenSaver',
      method: 'GetSessionIdleTime',
      signature: 'u',
    );
    if (reply == null) return null;
    final value = reply.asUint32();
    return replyInMilliseconds ? Duration(milliseconds: value) : Duration(seconds: value);
  }
}

/// Lock state from systemd-logind (`LockedHint` of the caller's session).
final class LogindLockProbe implements LockProbe {
  /// Creates the probe on the system bus.
  new(this._client);

  final DBusClient _client;

  @override
  String get name => 'logind';

  @override
  Future<bool?> isLocked() async {
    try {
      final value = await DBusRemoteObject(
        _client,
        name: 'org.freedesktop.login1',
        path: DBusObjectPath('/org/freedesktop/login1/session/auto'),
      ).getProperty('org.freedesktop.login1.Session', 'LockedHint', signature: DBusSignature('b'));
      return value.asBoolean();
    } on Exception {
      // Service missing, method unsupported, wrong signature or no bus at all.
      return null;
    }
  }
}

/// Fullscreen state from Weitblick's optional GNOME Shell extension
/// (`packaging/gnome-extension`). GNOME tells apps nothing about native Wayland
/// windows: `org.gnome.Shell.Introspect.GetWindows` is denied.
final class GnomeFullscreenProbe implements FullscreenProbe {
  /// Creates the probe on the session bus.
  new(this._client);

  final DBusClient _client;

  @override
  String get name => 'gnome-extension';

  @override
  Future<bool?> isFullscreen() async {
    final reply = await _call(
      _client,
      destination: 'org.gnome.Shell',
      path: '/de/weitblick/Fullscreen',
      interface: 'de.weitblick.Fullscreen',
      method: 'IsFullscreen',
      signature: 'b',
    );
    return reply?.asBoolean();
  }
}

/// Calls a method that returns a single value; `null` on any D-Bus error.
Future<DBusValue?> _call(
  DBusClient client, {
  required String destination,
  required String path,
  required String interface,
  required String method,
  required String signature,
}) async {
  try {
    final response = await client.callMethod(
      destination: destination,
      path: DBusObjectPath(path),
      interface: interface,
      name: method,
      replySignature: DBusSignature(signature),
    );
    return response.values.single;
  } on Exception {
    return null;
  }
}

/// Whether a desktop panel is listening for the StatusNotifierItem registered
/// by nativeapi. A running session bus alone is not enough on GNOME.
Future<bool> hasTrayWatcher({DBusClient? session}) async {
  final bus = session ?? DBusClient.session();
  try {
    final names = await bus.listNames().timeout(const Duration(seconds: 1));
    return names.contains('org.kde.StatusNotifierWatcher') ||
        names.contains('com.canonical.StatusNotifierWatcher');
  } on Exception {
    return false;
  } finally {
    if (session == null) await bus.close();
  }
}
