import 'dart:io';

import 'package:launch_at_startup/launch_at_startup.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';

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

/// [AutostartPort] that only remembers the wish; for debug builds, so running
/// the app from a checkout never registers a build folder with the session.
final class InertAutostart implements AutostartPort {
  bool _enabled = false;

  @override
  Future<bool> isEnabled() async => _enabled;

  @override
  Future<void> setEnabled({required bool enabled}) async => _enabled = enabled;
}
