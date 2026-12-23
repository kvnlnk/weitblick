import 'dart:io';

import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:win32_registry/win32_registry.dart';

/// [AutostartPort] for release builds: [XdgAutostart] on Linux, `launch_at_startup` elsewhere.
final class LaunchAtStartupAutostart implements AutostartPort {
  /// Sets up autostart for this executable, or for the AppImage it runs from.
  new() : _xdg = Platform.isLinux ? XdgAutostart() : null {
    if (_xdg == null) {
      launchAtStartup.setup(appName: appName, appPath: Platform.resolvedExecutable);
    }
  }

  /// Name of the autostart entry.
  static const appName = 'weitblick';

  final XdgAutostart? _xdg;

  @override
  Future<bool> isEnabled() => _xdg?.isEnabled() ?? launchAtStartup.isEnabled();

  @override
  Future<void> setEnabled({required bool enabled}) async {
    if (_xdg case final xdg?) {
      await xdg.setEnabled(enabled: enabled);
    } else if (enabled) {
      await launchAtStartup.enable();
    } else {
      await launchAtStartup.disable();
    }
  }
}

/// [AutostartPort] for Windows: a value in the `Run` key of the user.
final class WindowsAutostart implements AutostartPort {
  /// Sets up autostart for this executable.
  new() {
    launchAtStartup.setup(appName: LaunchAtStartupAutostart.appName, appPath: _command);
  }

  /// Quoted, because the path may contain spaces (a user name, for example).
  static final String _command = '"${Platform.resolvedExecutable}"';

  /// Whether the entry is there and starts this executable.
  ///
  /// Unlike `launch_at_startup` this ignores that the user may have switched
  /// the entry off in the Task Manager: reported as "off", the app would turn
  /// it on again at the next start, against the user's choice.
  @override
  Future<bool> isEnabled() async {
    final key = Registry.openPath(
      RegistryHive.currentUser,
      path: r'Software\Microsoft\Windows\CurrentVersion\Run',
    );
    try {
      return key.getStringValue(LaunchAtStartupAutostart.appName) == _command;
    } finally {
      key.close();
    }
  }

  @override
  Future<void> setEnabled({required bool enabled}) async {
    if (enabled) {
      await launchAtStartup.enable();
    } else {
      await launchAtStartup.disable();
    }
  }
}

/// [AutostartPort] on an XDG autostart entry, normally `~/.config/autostart/weitblick.desktop`.
///
/// `launch_at_startup` writes the path into `Exec` unquoted, which breaks on spaces, and
/// ignores `XDG_CONFIG_HOME`.
final class XdgAutostart implements AutostartPort {
  /// Uses [environment] instead of the process environment in tests.
  new({Map<String, String>? environment}) : _environment = environment ?? Platform.environment;

  final Map<String, String> _environment;

  /// The autostart entry of this user.
  File get entry {
    final configured = _environment['XDG_CONFIG_HOME'] ?? '';
    // The XDG base directory specification says to ignore relative paths.
    final config = configured.startsWith('/')
        ? configured
        : '${_environment['HOME'] ?? ''}/.config';
    return File('$config/autostart/${LaunchAtStartupAutostart.appName}.desktop');
  }

  @override
  Future<bool> isEnabled() async => entry.existsSync();

  @override
  Future<void> setEnabled({required bool enabled}) async {
    final file = entry;
    if (!enabled) {
      if (file.existsSync()) file.deleteSync();
      return;
    }
    final executable = _environment['APPIMAGE'] ?? Platform.resolvedExecutable;
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('''
[Desktop Entry]
Type=Application
Name=Weitblick
Exec=${desktopExec(executable)}
StartupNotify=false
Terminal=false
''');
  }
}

/// [path] as the program of a desktop entry's `Exec` key.
///
/// Three layers, innermost first: quoting of the argument, `%` as a field code and the
/// escapes of every desktop entry string. A literal `$` therefore becomes `\\$`.
String desktopExec(String path) {
  final quoted = path.replaceAllMapped(RegExp(r'["`$\\]'), (match) => '\\${match[0]}');
  return '"$quoted"'
      .replaceAll('%', '%%')
      .replaceAll(r'\', r'\\')
      .replaceAll('\n', r'\n')
      .replaceAll('\r', r'\r')
      .replaceAll('\t', r'\t');
}

/// [AutostartPort] that only remembers the wish; for debug builds, so running
/// the app from a checkout never registers a build folder with the session.
final class InertAutostart implements AutostartPort {
  bool _enabled = false;

  @override
  Future<bool> isEnabled() async => _enabled;

  @override
  Future<void> setEnabled({required bool enabled}) async => _enabled = enabled;
}
