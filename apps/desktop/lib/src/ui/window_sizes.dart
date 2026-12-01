import 'dart:ui';

import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/ui/break_card.dart';
import 'package:weitblick_desktop/src/ui/popover.dart';
import 'package:weitblick_desktop/src/ui/settings_page.dart';
import 'package:weitblick_desktop/src/ui/surface_card.dart';

/// Window size per mode. The popover and the card are drawn inside a
/// transparent margin for their shadow; `test/ui/window_sizes_test.dart`
/// checks that every state fits.
abstract final class WindowSizes {
  /// The popover window (D2: 340 px card plus the shadow margin).
  static const popover = Size(TrayPopover.width + 2 * SurfaceCard.shadowMargin, 560);

  /// The break card window (D3: 400 px card plus the shadow margin).
  static const card = Size(BreakCard.width + 2 * SurfaceCard.shadowMargin, 232);

  /// The settings window (D4).
  static const Size settings = SettingsPage.windowSize;

  /// The size for [mode].
  static Size of(WindowMode mode) => switch (mode) {
    WindowMode.popover || WindowMode.hidden => popover,
    WindowMode.card => card,
    WindowMode.settings => settings,
  };
}
