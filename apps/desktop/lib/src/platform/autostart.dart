import 'dart:io';

import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:win32_registry/win32_registry.dart';

/// [AutostartPort] on `launch_at_startup` (Linux: `~/.config/autostart/weitblick.desktop`).
final class LaunchAtStartupAutostart implements AutostartPort {
  /// Sets up autostart for this executable, or for the AppImage it runs from.
  new({Map<String, String>? environment}) {
    final env = environment ?? Platform.environment;
    launchAtStartup.setup(
      appName: appName,
      appPath: env['APPIMAGE'] ?? Platform.resolvedExecutable,
    );
  }

  /// Name of the autostart entry.
  static const appName = 'weitblick';

  @override
  Future<bool> isEnabled() => launchAtStartup.isEnabled();

  @override
  Future<void> setEnabled({required bool enabled}) async {
    if (enabled) {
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

/// [AutostartPort] that only remembers the wish; for debug builds, so running
/// the app from a checkout never registers a build folder with the session.
final class InertAutostart implements AutostartPort {
  bool _enabled = false;

  @override
  Future<bool> isEnabled() async => _enabled;

  @override
  Future<void> setEnabled({required bool enabled}) async => _enabled = enabled;
}
