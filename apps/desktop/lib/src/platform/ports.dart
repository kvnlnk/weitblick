import 'dart:async';

import 'dart:ui';

import 'package:flutter/foundation.dart';

/// What the single app window currently shows.
enum WindowMode {
  /// Nothing; the app lives in the tray.
  hidden,

  /// The tray popover (D2), frameless, closes on focus loss.
  popover,

  /// The break card (D3), frameless, always on top, never takes the focus.
  card,

  /// First launch, before enabling reminders.
  welcome,

  /// The settings (D4), a normal decorated window.
  settings;

  /// Uses a regular resizable window with a title bar.
  bool get framed => this == settings || this == welcome;
}

/// Screen edge the popover is attached to (where the panel with the tray is).
enum PanelEdge {
  /// Panel at the top (GNOME).
  top,

  /// Panel at the bottom (KDE, Windows).
  bottom,
}

/// One entry of the tray context menu.
@immutable
final class TrayMenuEntry {
  /// A clickable entry.
  const new(this.label, this.onSelected);

  /// A separator line.
  const new separator() : label = null, onSelected = null;

  /// Visible text, `null` for a separator.
  final String? label;

  /// Called when the entry is clicked.
  final VoidCallback? onSelected;

  /// Whether this is a separator.
  bool get isSeparator => label == null;
}

/// The tray icon (D1).
abstract interface class TrayPort {
  /// Whether the desktop can show tray icons at all (GNOME needs the
  /// AppIndicator extension).
  bool get isSupported;

  /// Edge length in pixels of the icons this tray wants, one of 16, 24 and 32.
  int get iconSize;

  /// Brightness of the panel the icon sits on, or `null` if it follows the
  /// system (on Windows the taskbar has a setting of its own).
  Brightness? get panelBrightness;

  /// Clicks on the icon itself (broadcast). Linux panels do not report them,
  /// they open the menu.
  Stream<void> get clicks;

  /// Shows the icon from the asset [iconAsset] with [tooltip].
  Future<void> update({required String iconAsset, required String tooltip});

  /// Replaces the context menu.
  Future<void> setMenu(List<TrayMenuEntry> entries);

  /// Removes the icon.
  Future<void> dispose();
}

/// The single app window.
abstract interface class WindowPort {
  /// Configures the window for [mode] and shows it at the right place.
  ///
  /// [title] is the window title (only visible on framed windows).
  /// Returns the panel edge the popover was attached to.
  Future<PanelEdge> show(WindowMode mode, {required String title});

  /// Changes the title without repositioning or focusing the window.
  void updateTitle(String value);

  /// Hides the window.
  Future<void> hide();

  /// The content of [mode] (popover or card) measured [size]: the window is at
  /// least this large from now on, and at once if it shows [mode]; it may stay
  /// larger than the content. It keeps its anchor: the card stays in the bottom
  /// right corner, the popover at the panel. Ignored for the settings, whose
  /// window has a fixed size.
  Future<void> fitContent(WindowMode mode, Size size);
}

/// Starting the app with the user session.
abstract interface class AutostartPort {
  /// Whether the app currently starts with the session.
  Future<bool> isEnabled();

  /// Turns starting with the session on or off.
  Future<void> setEnabled({required bool enabled});
}

/// Events the native runner reports.
enum RunnerEvent {
  /// The app was started a second time; the running instance should show itself.
  activated,

  /// The user closed the window (title bar button, Alt+F4); it was hidden.
  closeRequested,

  /// The window lost the keyboard focus.
  focusLost,

  /// The app was started with `--quit` (the Windows installer, before it
  /// replaces or removes the files); the running instance should end.
  quitRequested,
}

/// The native runner (`linux/runner/my_application.cc`,
/// `windows/runner/flutter_window.cpp`).
abstract interface class RunnerPort {
  /// Events from the runner (broadcast).
  Stream<RunnerEvent> get events;

  /// Plays the desktop's alert sound.
  Future<void> beep();
}
