import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:test/test.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';

/// D-Bus object that answers one method call or one property.
final class _FakeObject extends DBusObject {
  new(String path, {this.interface, this.method, this.reply, this.property, this.error = false})
    : super(DBusObjectPath(path));

  final String? interface;
  final String? method;
  final DBusValue? reply;
  final (String, String, DBusValue)? property;
  final bool error;

  @override
  Future<DBusMethodResponse> handleMethodCall(DBusMethodCall methodCall) async {
    if (methodCall.interface == interface && methodCall.name == method) {
      if (error) return DBusMethodErrorResponse('org.freedesktop.DBus.Error.NotSupported');
      return DBusMethodSuccessResponse([reply!]);
    }
    return DBusMethodErrorResponse.unknownMethod();
  }

  @override
  Future<DBusMethodResponse> getProperty(String interface, String name) async {
    final p = property;
    if (p != null && p.$1 == interface && p.$2 == name) {
      return DBusGetPropertyResponse(p.$3);
    }
    return DBusMethodErrorResponse.unknownProperty();
  }
}

void main() {
  late DBusServer server;
  late DBusClient service;
  late DBusClient client;

  setUp(() async {
    server = DBusServer();
    final address = await server.listenAddress(DBusAddress.unix(dir: Directory.systemTemp));
    service = DBusClient(address);
    client = DBusClient(address);
  });

  tearDown(() async {
    await client.close();
    await service.close();
    await server.close();
  });

  Future<void> provide(String busName, _FakeObject object) async {
    await service.requestName(busName);
    await service.registerObject(object);
  }

  test('a session bus alone cannot display the tray menu', () async {
    expect(await hasTrayWatcher(session: client), isFalse);
  });

  for (final name in ['org.kde.StatusNotifierWatcher', 'com.canonical.StatusNotifierWatcher']) {
    test('a running $name can receive the tray icon', () async {
      await service.requestName(name);
      expect(await hasTrayWatcher(session: client), isTrue);
    });
  }

  group('MutterIdleProbe', () {
    test('reads the idle time in milliseconds', () async {
      await provide(
        'org.gnome.Mutter.IdleMonitor',
        _FakeObject(
          '/org/gnome/Mutter/IdleMonitor/Core',
          interface: 'org.gnome.Mutter.IdleMonitor',
          method: 'GetIdletime',
          reply: const DBusUint64(83500),
        ),
      );
      final probe = MutterIdleProbe(client);
      expect(probe.name, 'gnome-mutter');
      expect(await probe.idleTime(), const Duration(seconds: 83, milliseconds: 500));
    });

    test('is unavailable without the service', () async {
      expect(await MutterIdleProbe(client).idleTime(), isNull);
    });
  });

  group('ScreenSaverIdleProbe', () {
    test('reads the session idle time in seconds', () async {
      await provide(
        'org.freedesktop.ScreenSaver',
        _FakeObject(
          '/org/freedesktop/ScreenSaver',
          interface: 'org.freedesktop.ScreenSaver',
          method: 'GetSessionIdleTime',
          reply: const DBusUint32(125),
        ),
      );
      final probe = ScreenSaverIdleProbe(client);
      expect(probe.name, 'freedesktop-screensaver');
      expect(await probe.idleTime(), const Duration(seconds: 125));
    });

    test('reads milliseconds on KDE Plasma, which deviates from the specification', () async {
      await provide(
        'org.freedesktop.ScreenSaver',
        _FakeObject(
          '/org/freedesktop/ScreenSaver',
          interface: 'org.freedesktop.ScreenSaver',
          method: 'GetSessionIdleTime',
          reply: const DBusUint32(5250),
        ),
      );
      final probe = ScreenSaverIdleProbe(client, replyInMilliseconds: true);
      expect(await probe.idleTime(), const Duration(seconds: 5, milliseconds: 250));
    });

    test('KDE sessions are detected from XDG_CURRENT_DESKTOP', () {
      expect(ScreenSaverIdleProbe.isKdeSession({'XDG_CURRENT_DESKTOP': 'KDE'}), isTrue);
      expect(ScreenSaverIdleProbe.isKdeSession({'XDG_CURRENT_DESKTOP': 'X-Generic:KDE'}), isTrue);
      expect(ScreenSaverIdleProbe.isKdeSession({'XDG_CURRENT_DESKTOP': 'ubuntu:GNOME'}), isFalse);
      expect(ScreenSaverIdleProbe.isKdeSession({}), isFalse);
    });

    test('is unavailable when the method is not supported (GNOME)', () async {
      await provide(
        'org.freedesktop.ScreenSaver',
        _FakeObject(
          '/org/freedesktop/ScreenSaver',
          interface: 'org.freedesktop.ScreenSaver',
          method: 'GetSessionIdleTime',
          error: true,
        ),
      );
      expect(await ScreenSaverIdleProbe(client).idleTime(), isNull);
    });
  });

  group('GnomeFullscreenProbe', () {
    Future<void> provideExtension(DBusValue reply) => provide(
      'org.gnome.Shell',
      _FakeObject(
        '/de/weitblick/Fullscreen',
        interface: 'de.weitblick.Fullscreen',
        method: 'IsFullscreen',
        reply: reply,
      ),
    );

    for (final fullscreen in [true, false]) {
      test('passes on the answer $fullscreen of the extension', () async {
        await provideExtension(DBusBoolean(fullscreen));
        final probe = GnomeFullscreenProbe(client);
        expect(probe.name, 'gnome-extension');
        expect(await probe.isFullscreen(), fullscreen);
      });
    }

    test('is unavailable outside GNOME', () async {
      expect(await GnomeFullscreenProbe(client).isFullscreen(), isNull);
    });

    test('is unavailable when the shell runs without the extension', () async {
      await service.requestName('org.gnome.Shell');
      expect(await GnomeFullscreenProbe(client).isFullscreen(), isNull);
    });

    test('is unavailable when the reply has the wrong type', () async {
      await provideExtension(const DBusString('yes'));
      expect(await GnomeFullscreenProbe(client).isFullscreen(), isNull);
    });
  });

  group('LogindLockProbe', () {
    Future<void> provideSession(bool locked) => provide(
      'org.freedesktop.login1',
      _FakeObject(
        '/org/freedesktop/login1/session/auto',
        property: ('org.freedesktop.login1.Session', 'LockedHint', DBusBoolean(locked)),
      ),
    );

    test('reads LockedHint of the current session', () async {
      await provideSession(true);
      final probe = LogindLockProbe(client);
      expect(probe.name, 'logind');
      expect(await probe.isLocked(), isTrue);
    });

    test('reports an unlocked session', () async {
      await provideSession(false);
      expect(await LogindLockProbe(client).isLocked(), isFalse);
    });

    test('is unavailable without logind', () async {
      expect(await LogindLockProbe(client).isLocked(), isNull);
    });
  });
}
