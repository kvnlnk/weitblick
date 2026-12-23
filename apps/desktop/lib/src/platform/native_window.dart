import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:screen_retriever/screen_retriever.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/platform/runner_channel.dart';
import 'package:weitblick_desktop/src/platform/window_fit.dart';
import 'package:weitblick_desktop/src/platform/window_placement.dart';
import 'package:weitblick_desktop/src/ui/window_sizes.dart';
import 'package:window_manager/window_manager.dart';

/// [WindowPort] for Linux on `window_manager` and `screen_retriever` (both nativeapi)
/// plus the runner channel for the frame.
///
/// On Linux the app runs under X11/XWayland (`GDK_BACKEND=x11`, set in
/// `linux/runner/main.cc`): only there may a window place itself and stay on
/// top. The break card is a notification window and unfocusable before it is
/// shown, which maps it without activation (`gtk_window_set_accept_focus` and
/// `gtk_window_set_focus_on_map` off), so typing goes on in the focused app.
///
/// Popover and card windows are as large as their content has been at most
/// ([WindowFit]), plus the shadow margin; the runner limits their input region
/// to the card ([WindowSizes.inputRegion]), so the transparent area does not
/// swallow clicks meant for the windows below (X11 delivers clicks on
/// transparent pixels to the window).
///
/// The frame is switched by the runner (`configureWindow`), not by nativeapi's
/// frameless mode: that one turns the window into a client-side decorated
/// window with a 132 px shadow gutter (`_GTK_FRAME_EXTENTS`), and on GNOME a
/// dark translucent area then showed behind the transparent card margin.
///
/// A resize sent while the window is being mapped, or right after, can be lost
/// in GTK or the window manager; the break card was seen cut off at the
/// bottom. So the port decides on the real window bounds, not on the last size
/// it asked for, checks them again [settleDelay] after it showed or resized the
/// window, and applies the content's bounds again if they did not stick
/// ([WindowFit]). Right after a change the real bounds may still lag behind;
/// applying the same bounds once more is harmless.
final class NativeWindowPort implements WindowPort {
  /// Wraps the app's [window].
  new(
    this._window,
    this._runner, {
    PanelEdge? fallbackEdge,
    this.settleDelay = const Duration(milliseconds: 300),
  }) : _fallbackEdge = fallbackEdge ?? _guessPanelEdge(Platform.environment);

  /// How long the window system may take before the port checks that a size
  /// or position it set has stuck.
  final Duration settleDelay;

  /// How often in a row the port applies the bounds again before it gives up.
  static const _maxRetries = 3;

  /// The port for the app's own window, or `null` if nativeapi cannot find it.
  static NativeWindowPort? current(MethodChannelRunner runner) {
    final window = WindowManager.instance.getCurrent();
    return window == null ? null : NativeWindowPort(window, runner);
  }

  final Window _window;
  final MethodChannelRunner _runner;
  final PanelEdge _fallbackEdge;
  WindowMode _mode = WindowMode.hidden;
  final WindowFit _fit = WindowFit();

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
    final framed = mode.framed;
    // Frame, window type and focus policy change reliably only while unmapped.
    if (mode != _mode) {
      if (w.isVisible) w.hide();
      await _runner.configureWindow(decorated: framed, notification: mode == WindowMode.card);
    }
    _mode = mode;

    final size = _fit.sizeOf(mode);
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
    if (framed) {
      await _runner.setInputRegion(null);
    } else {
      await _limitInput(mode, bounds.size, edge);
      _verifyLater(mode, _maxRetries);
    }
    return edge;
  }

  @override
  Future<void> fitContent(WindowMode mode, Size size) async {
    if (mode.framed) return;
    _fit.measured(mode, size);
    await _refit(mode, _maxRetries);
  }

  /// Gives the window showing [mode] the bounds of its content if its real
  /// bounds differ, then checks again later, at most [retries] times.
  Future<void> _refit(WindowMode mode, int retries) async {
    if (mode != _mode || !_window.isVisible) return;
    // Placement caps the window at the work area; FitContent scrolls then.
    final (wanted, edge) = _place(mode, _fit.sizeOf(mode));
    // Also without a correction: the content may have changed inside the window.
    await _limitInput(mode, wanted.size, edge);
    if (mode != _mode || !_window.isVisible) return;
    final bounds = _fit.correction(mode, _window.bounds.toRect(), (size) => _place(mode, size).$1);
    if (bounds == null) return;
    _window
      ..minimumSize = bounds.size.toNative()
      ..bounds = bounds.toNative();
    if (retries > 0) _verifyLater(mode, retries - 1);
  }

  /// Lets only the card of [mode] take clicks, in a window of size [window].
  Future<void> _limitInput(WindowMode mode, Size window, PanelEdge edge) => _runner.setInputRegion(
    WindowSizes.inputRegion(
      window,
      content: _fit.contentOf(mode),
      anchor: mode == WindowMode.card ? PanelEdge.bottom : edge,
    ),
  );

  void _verifyLater(WindowMode mode, int retries) =>
      unawaited(Future<void>.delayed(settleDelay, () => _refit(mode, retries)));

  /// Bounds of a window of [size] in [mode] on the primary display, and the
  /// panel edge the popover is attached to.
  (Rect, PanelEdge) _place(WindowMode mode, Size size) {
    final (display, work) = primaryDisplay();
    switch (mode) {
      case WindowMode.popover || WindowMode.hidden:
        final placement = WindowPlacement.popover(size, display, work, fallback: _fallbackEdge);
        return (placement.bounds, placement.edge);
      case WindowMode.card:
        return (WindowPlacement.card(size, work), _fallbackEdge);
      case WindowMode.settings || WindowMode.welcome:
        return (WindowPlacement.centered(size, work), _fallbackEdge);
    }
  }

  @override
  void updateTitle(String value) => _window.title = value;

  @override
  Future<void> hide() async {
    _mode = WindowMode.hidden;
    _window.hide();
  }

  /// Bounds and work area of the primary display, in logical pixels.
  static (Rect display, Rect work) primaryDisplay() {
    final primary = DisplayManager.instance.getPrimary() ?? DisplayManager.instance.getAll().first;
    final display = primary.position.toOffset() & primary.size.toSize();
    final work = primary.workArea.toRect();
    return (display, work.isEmpty ? display : work);
  }
}
