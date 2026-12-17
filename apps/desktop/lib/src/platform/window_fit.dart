import 'dart:math' as math;
import 'dart:ui';

import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/ui/window_sizes.dart';

/// Decides when the popover or card window has to follow its content.
///
/// Keeps the size the content wants ([measured]) apart from what the window
/// really has: a resize sent while the window is being mapped, or right after,
/// can be dropped by GTK or the window manager. So the decision ([correction])
/// compares the wanted bounds with the window's real bounds, not with the last
/// size that was asked for, and a later check can still repair the window.
///
/// The window grows with its content but never shrinks: GTK sends a move and a
/// resize one after the other, so a card shrinking in the bottom right corner
/// was still tall when it moved down, and GNOME pushed it up to keep it on
/// screen. The spare area is transparent and lets clicks through
/// ([WindowSizes.inputRegion]).
final class WindowFit {
  final Map<WindowMode, Size> _content = {};
  final Map<WindowMode, Size> _window = {};

  /// The content of [mode] was laid out at [size].
  void measured(WindowMode mode, Size size) {
    // Whole pixels, rounded up, so the content is never cut off.
    final content = Size(size.width.ceilToDouble(), size.height.ceilToDouble());
    final window = _window[_key(mode)] ?? content;
    _content[_key(mode)] = content;
    _window[_key(mode)] = Size(
      math.max(window.width, content.width),
      math.max(window.height, content.height),
    );
  }

  /// The size of the window in [mode]: the largest its content has been, or
  /// the first guess.
  Size sizeOf(WindowMode mode) => _window[_key(mode)] ?? WindowSizes.of(mode);

  /// The measured content size of [mode], or the first guess.
  Size contentOf(WindowMode mode) => _content[_key(mode)] ?? WindowSizes.of(mode);

  /// The bounds the window showing [mode] needs, or `null` if its real bounds
  /// [actual] already match them. [place] puts a window of a size on screen.
  Rect? correction(WindowMode mode, Rect actual, Rect Function(Size size) place) {
    final wanted = place(sizeOf(mode));
    return _same(wanted, actual) ? null : wanted;
  }

  /// Equal up to rounding: the window system works in whole pixels.
  static bool _same(Rect a, Rect b) =>
      (a.left - b.left).abs() < 1 &&
      (a.top - b.top).abs() < 1 &&
      (a.width - b.width).abs() < 1 &&
      (a.height - b.height).abs() < 1;

  /// The hidden window keeps the popover's size.
  static WindowMode _key(WindowMode mode) => mode == WindowMode.hidden ? WindowMode.popover : mode;
}
