import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/desktop_controller.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';
import 'package:weitblick_desktop/src/platform/autostart.dart';
import 'package:weitblick_desktop/src/platform/native_tray.dart';
import 'package:weitblick_desktop/src/platform/native_window.dart';
import 'package:weitblick_desktop/src/platform/runner_channel.dart';
import 'package:weitblick_desktop/src/platform/windows_window.dart';
import 'package:weitblick_desktop/src/ui/desktop_app.dart';
import 'package:weitblick_desktop/src/ui/localization.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// Starts the tray app: storage, idle detection, engine, tray and window.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerWeitblickFontLicenses();

  final runner = MethodChannelRunner();
  final tray = NativeTray();
  final window = Platform.isWindows
      ? WindowsWindowPort(runner, trayBounds: () => tray.bounds)
      : NativeWindowPort.current(runner);
  if (window == null) throw StateError('nativeapi does not see the Flutter window');

  final storage = WeitblickStorage(
    await getApplicationSupportDirectory(),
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
    l10n: lookupAppLocalizations(appLocale),
    diagnostics: source.diagnostics,
    version: info.version,
    platformBrightness: WidgetsBinding.instance.platformDispatcher.platformBrightness,
    onQuit: () async {
      await source.close();
      exit(0);
    },
  );
  await controller.start();
  runApp(WeitblickDesktopApp(controller: controller, owlAssets: owl));
}
