import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/desktop_controller.dart';
import 'package:weitblick_desktop/src/app/pause_store.dart';
import 'package:weitblick_desktop/src/platform/autostart.dart';
import 'package:weitblick_desktop/src/platform/native_tray.dart';
import 'package:weitblick_desktop/src/platform/native_window.dart';
import 'package:weitblick_desktop/src/platform/runner_channel.dart';
import 'package:weitblick_desktop/src/platform/windows_window.dart';
import 'package:weitblick_desktop/src/ui/desktop_app.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// Starts the tray app: storage, idle detection, engine, tray and window.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerWeitblickFontLicenses();

  final runner = MethodChannelRunner();
  // Only Linux panels announce themselves on D-Bus; Windows always has a notification area.
  final tray = NativeTray(hasWatcher: Platform.isWindows || await hasTrayWatcher());
  final window = Platform.isWindows
      ? WindowsWindowPort(runner, trayBounds: () => tray.bounds)
      : NativeWindowPort.current(runner);
  if (window == null) throw StateError('nativeapi does not see the Flutter window');

  final directory = await getApplicationSupportDirectory();
  final storage = WeitblickStorage(
    directory,
    log: (message) => debugPrint('weitblick storage: $message'),
  );
  final source = DesktopActivitySource.forSession();
  final owl = await OwlAssets.load();
  final info = await PackageInfo.fromPlatform();

  final controller = DesktopController(
    source: source,
    settingsRepository: storage.settings,
    stats: storage.stats,
    picker: WeightedOwlPicker.fromSet(owl.animations),
    clock: const SystemClock(),
    ticker: const TimerTicker(),
    tray: tray,
    window: window,
    // Debug runs from a checkout must not register the build folder with the session.
    autostart: !kReleaseMode
        ? InertAutostart()
        : Platform.isWindows
        ? WindowsAutostart()
        : LaunchAtStartupAutostart(),
    runner: runner,
    systemLocales: WidgetsBinding.instance.platformDispatcher.locales,
    diagnostics: source.diagnostics,
    version: info.version,
    platformBrightness: WidgetsBinding.instance.platformDispatcher.platformBrightness,
    pauseStore: FilePauseStore(directory),
    drainStats: storage.stats.drain,
    onQuit: () async {
      try {
        await source.close();
      } finally {
        exit(0);
      }
    },
  );
  await controller.start();
  // Give a normal Linux session shutdown the same write barrier as tray Quit.
  if (Platform.isLinux) {
    unawaited(ProcessSignal.sigterm.watch().first.then((_) => controller.quit()));
  }
  runApp(WeitblickDesktopApp(controller: controller, owlAssets: owl));
}
