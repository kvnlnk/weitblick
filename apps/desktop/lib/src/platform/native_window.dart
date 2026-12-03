import 'dart:io';
import 'dart:ui';

import 'package:screen_retriever/screen_retriever.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/platform/runner_channel.dart';
import 'package:weitblick_desktop/src/platform/window_placement.dart';
import 'package:weitblick_desktop/src/ui/window_sizes.dart';
import 'package:window_manager/window_manager.dart';

/// [WindowPort] on `window_manager` and `screen_retriever` (both nativeapi)
/// plus the runner channel for the frame.
///
/// On Linux the app runs under X11/XWayland (`GDK_BACKEND=x11`, set in
/// `linux/runner/main.cc`): only there may a window place itself and stay on
/// top. The break card is a notification window and unfocusable before it is
/// shown, which maps it without activation (`gtk_window_set_accept_focus` and
/// `gtk_window_set_focus_on_map` off), so typing goes on in the focused app.
///
/// Popover and card windows are as large as their content plus the shadow
/// margin; the runner limits their input region to the card
/// ([WindowSizes.inputRegion]), so the transparent margin does not swallow
/// clicks meant for the windows below (X11 delivers clicks on transparent
/// pixels to the window).
///
/// The frame is switched by the runner (`configureWindow`), not by nativeapi's
/// frameless mode: that one turns the window into a client-side decorated
/// window with a 132 px shadow gutter (`_GTK_FRAME_EXTENTS`), and on GNOME a
/// dark translucent area then showed behind the transparent card margin.
final class NativeWindowPort implements WindowPort {
  /// Wraps the app's [window].
  new(this._window, this._runner, {PanelEdge? fallbackEdge})
    : _fallbackEdge = fallbackEdge ?? _guessPanelEdge(Platform.environment);

  /// The port for the app's own window, or `null` if nativeapi cannot find it.
  static NativeWindowPort? current(MethodChannelRunner runner) {
    final window = WindowManager.instance.getCurrent();
    return window == null ? null : NativeWindowPort(window, runner);
  }

  final Window _window;
  final MethodChannelRunner _runner;
  final PanelEdge _fallbackEdge;
  WindowMode _mode = WindowMode.hidden;
  final Map<WindowMode, Size> _content = {};

  /// GNOME has its panel at the top, most other desktops at the bottom.
  static PanelEdge _guessPanelEdge(Map<String, String> env) {
    final desktop = env['XDG_CURRENT_DESKTOP']?.toUpperCase() ?? '';
    return desktop.contains('GNOME') || desktop.contains('UNITY')
        ? PanelEdge.top
        : PanelEdge.bottom;
  }

  @override
  Future<PanelEdge> show(WindowMode mode, {required String title}) async {
    final w = _window;
    final framed = mode == WindowMode.settings;
    // Frame, window type and focus policy change reliably only while unmapped.
    if (mode != _mode) {
      if (w.isVisible) w.hide();
      await _runner.configureWindow(decorated: framed, notification: mode == WindowMode.card);
    }
    _mode = mode;

    final size = _sizeOf(mode);
    final (bounds, edge) = _place(mode, size);

    w
      ..title = title
      ..isResizable = framed
      ..isVisibleInTaskbar = framed
      ..isAlwaysOnTop = !framed
      ..isVisibleOnAllWorkspaces = mode == WindowMode.card
      ..isFocusable = mode != WindowMode.card
      ..isNonActivating = mode == WindowMode.card
      ..minimumSize = bounds.size.toNative()
      ..bounds = bounds.toNative();

    if (mode == WindowMode.card) {
      w.showInactive();
    } else {
      w
        ..show()
        ..focus();
    }
    // Some window managers ignore the position of a window that was not mapped yet.
    w.bounds = bounds.toNative();
    await _runner.setInputRegion(framed ? null : WindowSizes.inputRegion(bounds.size));
    return edge;
  }

  @override
  Future<void> fitContent(WindowMode mode, Size size) async {
    if (mode == WindowMode.settings) return;
    // Whole pixels, rounded up, so the content is never cut off.
    final whole = Size(size.width.ceilToDouble(), size.height.ceilToDouble());
    if (_content[_key(mode)] == whole) return;
    _content[_key(mode)] = whole;
    if (mode != _mode || !_window.isVisible) return;
    // Placement caps the window at the work area; FitContent scrolls then.
    final (bounds, _) = _place(mode, whole);
    _window
      ..minimumSize = bounds.size.toNative()
      ..bounds = bounds.toNative();
    await _runner.setInputRegion(WindowSizes.inputRegion(bounds.size));
  }

  /// The hidden window keeps the popover's size.
  static WindowMode _key(WindowMode mode) => mode == WindowMode.hidden ? WindowMode.popover : mode;

  /// The measured content size of [mode], or the first guess.
  Size _sizeOf(WindowMode mode) => _content[_key(mode)] ?? WindowSizes.of(mode);

  /// Bounds of a window of [size] in [mode] on the primary display, and the
  /// panel edge the popover is attached to.
  (Rect, PanelEdge) _place(WindowMode mode, Size size) {
    final (display, work) = _primaryDisplay();
    switch (mode) {
      case WindowMode.popover || WindowMode.hidden:
        final placement = WindowPlacement.popover(size, display, work, fallback: _fallbackEdge);
        return (placement.bounds, placement.edge);
      case WindowMode.card:
        return (WindowPlacement.card(size, work), _fallbackEdge);
      case WindowMode.settings:
        return (WindowPlacement.centered(size, work), _fallbackEdge);
    }
  }

  @override
  Future<void> hide() async {
    _mode = WindowMode.hidden;
    _window.hide();
  }

  static (Rect display, Rect work) _primaryDisplay() {
    final primary = DisplayManager.instance.getPrimary() ?? DisplayManager.instance.getAll().first;
    final display = primary.position.toOffset() & primary.size.toSize();
    final work = primary.workArea.toRect();
    return (display, work.isEmpty ? display : work);
  }
}
