import 'dart:async';
import 'dart:ui';

import 'package:weitblick_desktop/src/platform/native_window.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/platform/runner_channel.dart';
import 'package:weitblick_desktop/src/platform/window_fit.dart';
import 'package:weitblick_desktop/src/platform/window_placement.dart';
import 'package:weitblick_desktop/src/ui/window_sizes.dart';

/// [WindowPort] for Windows. It decides where the window goes; the runner
/// (`windows/runner/flutter_window.cpp`) switches frame and focus policy and
/// moves it.
///
/// Not on `window_manager` as on Linux: setting bounds there may activate the
/// window, and the break card must never take the focus.
final class WindowsWindowPort implements WindowPort {
  /// Creates the port. `trayBounds` tells where the tray icon is,
  /// `primaryDisplay` the bounds and work area of the display to use.
  new(
    this._runner, {
    required this._trayBounds,
    this._primaryDisplay = NativeWindowPort.primaryDisplay,
  });

  final MethodChannelRunner _runner;
  final Rect? Function() _trayBounds;
  final (Rect display, Rect work) Function() _primaryDisplay;
  final WindowFit _fit = WindowFit();
  WindowMode _mode = WindowMode.hidden;
  Rect? _bounds;

  /// The taskbar is at the bottom, unless the work area says otherwise.
  static const PanelEdge _fallbackEdge = PanelEdge.bottom;

  @override
  Future<PanelEdge> show(WindowMode mode, {required String title}) async {
    _mode = mode;
    final (bounds, edge) = _place(mode);
    _bounds = bounds;
    // Both calls are sent at once, so a later show() cannot get in between.
    await Future.wait([
      _runner.setInputRegion(mode.framed ? null : _inputRegion(mode, bounds, edge)),
      _runner.showWindow(mode, title: title, bounds: bounds),
    ]);
    return edge;
  }

  @override
  Future<void> fitContent(WindowMode mode, Size size) async {
    if (mode.framed) return;
    _fit.measured(mode, size);
    if (mode != _mode) return;
    final (bounds, edge) = _place(mode);
    final moved = bounds != _bounds;
    _bounds = bounds;
    await Future.wait([
      // Also without a move: the content may have changed inside the window.
      _runner.setInputRegion(_inputRegion(mode, bounds, edge)),
      if (moved) _runner.moveWindow(bounds),
    ]);
  }

  @override
  void updateTitle(String value) => unawaited(_runner.setTitle(value));

  @override
  Future<void> hide() async {
    _mode = WindowMode.hidden;
    await _runner.hideWindow();
  }

  Rect _inputRegion(WindowMode mode, Rect bounds, PanelEdge edge) => WindowSizes.inputRegion(
    bounds.size,
    content: _fit.contentOf(mode),
    anchor: mode == WindowMode.card ? PanelEdge.bottom : edge,
  );

  (Rect, PanelEdge) _place(WindowMode mode) {
    final (display, work) = _primaryDisplay();
    final size = _fit.sizeOf(mode);
    switch (mode) {
      case WindowMode.popover || WindowMode.hidden:
        final placement = WindowPlacement.popover(
          size,
          display,
          work,
          fallback: _fallbackEdge,
          anchor: _trayBounds(),
        );
        return (placement.bounds, placement.edge);
      case WindowMode.card:
        return (WindowPlacement.card(size, work), _fallbackEdge);
      case WindowMode.settings || WindowMode.welcome:
        return (WindowPlacement.centered(size, work), _fallbackEdge);
    }
  }
}
