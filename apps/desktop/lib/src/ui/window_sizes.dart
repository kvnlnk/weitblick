import 'dart:ui';

import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/ui/break_card.dart';
import 'package:weitblick_desktop/src/ui/fit_content.dart';
import 'package:weitblick_desktop/src/ui/popover.dart';
import 'package:weitblick_desktop/src/ui/settings_page.dart';
import 'package:weitblick_desktop/src/ui/surface_card.dart';

/// Window size per mode.
///
/// The popover and the card windows follow their content ([FitContent]
/// reports it, `WindowPort.fitContent` applies it); the sizes here are only
/// the first guess before the content was measured, at the default text size.
/// The card is drawn inside a transparent margin for its shadow
/// ([SurfaceCard.shadowMargin]); `test/ui/window_sizes_test.dart` checks that
/// every state fits the window it asks for.
abstract final class WindowSizes {
  /// First guess for the popover window (D2: 340 px card plus the margin).
  static const popover = Size(TrayPopover.width + 2 * SurfaceCard.shadowMargin, 540);

  /// First guess for the break card window (D3: 400 px card plus the margin).
  static const card = Size(BreakCard.width + 2 * SurfaceCard.shadowMargin, 232);

  /// The part of a popover or card window of [window] size that takes
  /// clicks: the card without the transparent shadow margin, so clicks there
  /// reach the windows below.
  static Rect inputRegion(Size window) => (Offset.zero & window).deflate(SurfaceCard.shadowMargin);

  /// The settings window (D4).
  static const Size settings = SettingsPage.windowSize;

  /// The size for [mode].
  static Size of(WindowMode mode) => switch (mode) {
    WindowMode.popover || WindowMode.hidden => popover,
    WindowMode.card => card,
    WindowMode.settings => settings,
  };
}
