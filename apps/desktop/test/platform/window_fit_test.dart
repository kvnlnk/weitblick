import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/platform/window_fit.dart';
import 'package:weitblick_desktop/src/ui/window_sizes.dart';

void main() {
  // The card sits in the bottom right corner of a 1920x1080 work area.
  Rect place(Size size) => Offset(1920 - size.width, 1080 - size.height) & size;

  const running = Size(432, 226);
  const done = Size(432, 162);

  group('sizeOf', () {
    test('first guess until the content was measured', () {
      final fit = WindowFit();
      expect(fit.sizeOf(WindowMode.card), WindowSizes.card);
      expect(fit.sizeOf(WindowMode.popover), WindowSizes.popover);
    });

    test('the measured size, rounded up to whole pixels', () {
      final fit = WindowFit()..measured(WindowMode.card, const Size(431.2, 225.01));
      expect(fit.sizeOf(WindowMode.card), running);
    });

    test('the hidden window keeps the popover size', () {
      final fit = WindowFit()..measured(WindowMode.popover, const Size(372, 500));
      expect(fit.sizeOf(WindowMode.hidden), const Size(372, 500));
    });

    // Regression: the window shrank when the break was over. GTK sends the move
    // and the resize one after the other, so GNOME pushed the still tall window
    // up to keep it on screen, and the card jumped.
    test('the window keeps its size when the content shrinks', () {
      final fit = WindowFit()
        ..measured(WindowMode.card, running)
        ..measured(WindowMode.card, done);
      expect(fit.sizeOf(WindowMode.card), running);
      expect(fit.correction(WindowMode.card, place(running), place), isNull);
    });

    test('the window grows in each direction on its own', () {
      final fit = WindowFit()
        ..measured(WindowMode.card, const Size(432, 162))
        ..measured(WindowMode.card, const Size(400, 226));
      expect(fit.sizeOf(WindowMode.card), running);
    });
  });

  group('contentOf', () {
    test('follows the content, also when it shrinks', () {
      final fit = WindowFit()
        ..measured(WindowMode.card, running)
        ..measured(WindowMode.card, done);
      expect(fit.contentOf(WindowMode.card), done);
    });

    test('first guess until the content was measured', () {
      expect(WindowFit().contentOf(WindowMode.card), WindowSizes.card);
    });
  });

  group('correction', () {
    test('none while the window already has the bounds of its content', () {
      final fit = WindowFit()..measured(WindowMode.card, running);
      expect(fit.correction(WindowMode.card, place(running), place), isNull);
    });

    test('the content grew: the window takes its size', () {
      final fit = WindowFit()..measured(WindowMode.card, running);
      expect(fit.correction(WindowMode.card, place(done), place), place(running));
    });

    // Regression: the card was shown at the cached size of the shorter "Gut
    // gemacht" state and resized right after it was mapped. When the window
    // manager dropped that request, the next report of the same size was
    // ignored because the cache already held it, and the card stayed clipped.
    test('the same size measured again is applied again if the window did not take it', () {
      final fit = WindowFit()
        ..measured(WindowMode.card, done)
        ..measured(WindowMode.card, running);
      // The resize got lost: the window still has the done card's bounds.
      expect(fit.correction(WindowMode.card, place(done), place), place(running));
      fit.measured(WindowMode.card, running);
      expect(fit.correction(WindowMode.card, place(done), place), place(running));
    });

    test('a lost move counts too: right size, wrong position', () {
      final fit = WindowFit()..measured(WindowMode.card, running);
      final low = place(running).translate(0, 64);
      expect(fit.correction(WindowMode.card, low, place), place(running));
    });

    test('sub-pixel differences of the real window are no correction', () {
      final fit = WindowFit()..measured(WindowMode.card, running);
      final close = place(running).inflate(0.25);
      expect(fit.correction(WindowMode.card, close, place), isNull);
    });
  });
}
