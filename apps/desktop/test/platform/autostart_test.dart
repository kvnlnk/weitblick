import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_desktop/src/platform/autostart.dart';

void main() {
  late Directory temp;
  late Map<String, String> environment;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('weitblick-autostart-');
    environment = {
      'HOME': '${temp.path}/home',
      'XDG_CONFIG_HOME': '${temp.path}/config',
      'APPIMAGE': '/opt/Weitblick.AppImage',
    };
  });
  tearDown(() => temp.deleteSync(recursive: true));

  group('desktopExec', () {
    const cases = {
      '/opt/Weitblick.AppImage': '"/opt/Weitblick.AppImage"',
      '/home/a/My Apps/W.AppImage': '"/home/a/My Apps/W.AppImage"',
      r'/a$b': r'"/a\\$b"',
      '/a`b': r'"/a\\`b"',
      '/a"b': r'"/a\\"b"',
      r'/a\b': r'"/a\\\\b"',
      '/a%fb': '"/a%%fb"',
      '/a\tb\nc': r'"/a\tb\nc"',
    };
    for (final MapEntry(key: path, value: exec) in cases.entries) {
      test('escapes ${Uri.encodeFull(path)}', () => expect(desktopExec(path), exec));
    }
  });

  group('XdgAutostart', () {
    test('turns the entry on and off', () async {
      final autostart = XdgAutostart(environment: environment);
      expect(autostart.entry.path, '${temp.path}/config/autostart/weitblick.desktop');
      expect(await autostart.isEnabled(), isFalse);
      await autostart.setEnabled(enabled: false);

      await autostart.setEnabled(enabled: true);
      expect(await autostart.isEnabled(), isTrue);
      expect(
        autostart.entry.readAsLinesSync(),
        containsAll(['[Desktop Entry]', 'Type=Application', 'Exec="/opt/Weitblick.AppImage"']),
      );

      await autostart.setEnabled(enabled: false);
      expect(await autostart.isEnabled(), isFalse);
    });

    test('turning it on again replaces the old path', () async {
      await XdgAutostart(environment: environment).setEnabled(enabled: true);
      final moved = XdgAutostart(environment: {...environment, 'APPIMAGE': '/new/W.AppImage'});
      await moved.setEnabled(enabled: true);
      expect(moved.entry.readAsStringSync(), contains('Exec="/new/W.AppImage"\n'));
      expect(moved.entry.readAsStringSync(), isNot(contains('/opt/')));
    });

    test('falls back to ~/.config without a usable XDG_CONFIG_HOME', () {
      for (final value in [null, '', 'relative']) {
        final autostart = XdgAutostart(environment: {'HOME': '/home/a', 'XDG_CONFIG_HOME': ?value});
        expect(autostart.entry.path, '/home/a/.config/autostart/weitblick.desktop');
      }
    });

    test('uses the running executable outside an AppImage', () async {
      final autostart = XdgAutostart(environment: {...environment}..remove('APPIMAGE'));
      await autostart.setEnabled(enabled: true);
      expect(
        autostart.entry.readAsStringSync(),
        contains('Exec=${desktopExec(Platform.resolvedExecutable)}\n'),
      );
    });
  });

  group('gio launch starts an app in', () {
    // GLib looks up the program before it expands %%, so % is not in this list.
    for (final folder in ['plain', 'My Apps', 'Büro', r'a$HOME', 'a`b', 'a"b', "a'b", r'a\b']) {
      test(folder, () async {
        final log = File('${temp.path}/log');
        final app = File('${temp.path}/$folder/Weitblick.AppImage')
          ..createSync(recursive: true)
          ..writeAsStringSync('#!/bin/sh\necho "\$#" > "\$WEITBLICK_TEST_LOG"\n');
        Process.runSync('chmod', ['+x', app.path]);
        final autostart = XdgAutostart(environment: {...environment, 'APPIMAGE': app.path});
        await autostart.setEnabled(enabled: true);

        final result = Process.runSync(
          'gio',
          ['launch', autostart.entry.path],
          environment: {
            'PATH': Platform.environment['PATH'] ?? '/usr/bin:/bin',
            'LC_ALL': 'C.UTF-8',
            'HOME': '${temp.path}/home',
            'XDG_CONFIG_HOME': '${temp.path}/config',
            'XDG_DATA_HOME': '${temp.path}/data',
            'XDG_CACHE_HOME': '${temp.path}/cache',
            'XDG_RUNTIME_DIR': temp.path,
            'WEITBLICK_TEST_LOG': log.path,
          },
          includeParentEnvironment: false,
        );
        expect(result.exitCode, 0, reason: '${result.stderr}');
        // gio returns before the app has run.
        for (var i = 0; i < 100 && !(log.existsSync() && log.lengthSync() > 0); i++) {
          await Future<void>.delayed(const Duration(milliseconds: 20));
        }
        expect(log.readAsStringSync(), '0\n');
      });
    }
  }, skip: _hasGio ? false : 'needs gio');
}

final bool _hasGio =
    Platform.isLinux && Process.runSync('sh', ['-c', 'command -v gio']).exitCode == 0;
