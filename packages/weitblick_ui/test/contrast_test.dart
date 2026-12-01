import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// WCAG 2 relative luminance.
double luminance(Color c) {
  double channel(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4) as double;
  return 0.2126 * channel(c.r) + 0.7152 * channel(c.g) + 0.0722 * channel(c.b);
}

/// WCAG 2 contrast ratio between [a] and [b].
double contrast(Color a, Color b) {
  final la = luminance(a);
  final lb = luminance(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// Text color / background pairs from design/brand-book.md and the token usage notes, plus the
/// pairs the shared widgets use.
final pairs = <String, (Color, Color) Function(WeitblickColors)>{
  'ink on surface': (c) => (c.ink, c.surface),
  'ink on surface-raised': (c) => (c.ink, c.surfaceRaised),
  'ink-muted on surface': (c) => (c.inkMuted, c.surface),
  'ink-muted on surface-raised': (c) => (c.inkMuted, c.surfaceRaised),
  'on-pine on pine': (c) => (c.onPine, c.pine),
  'on-horizon on horizon': (c) => (c.onHorizon, c.horizon),
  'ink on pine-soft': (c) => (c.ink, c.pineSoft),
  'ink on horizon-soft': (c) => (c.ink, c.horizonSoft),
  'danger on surface': (c) => (c.danger, c.surface),
  'danger on surface-raised': (c) => (c.danger, c.surfaceRaised),
  'pine on pine-soft (focus chip)': (c) => (c.pine, c.pineSoft),
  'pine on surface-raised (pair link)': (c) => (c.pine, c.surfaceRaised),
  'surface-raised on danger (error buttons)': (c) => (c.surfaceRaised, c.danger),
};

void main() {
  test('contrast helper matches known WCAG values', () {
    expect(
      contrast(
        const Color.from(alpha: 1, red: 0, green: 0, blue: 0),
        const Color.from(alpha: 1, red: 1, green: 1, blue: 1),
      ),
      closeTo(21, 0.001),
    );
  });

  for (final (theme, colors) in [
    ('light', WeitblickColors.light),
    ('dark', WeitblickColors.dark),
  ]) {
    group('$theme theme', () {
      for (final MapEntry(key: name, value: pick) in pairs.entries) {
        test('$name reaches at least 4.5:1', () {
          final (fg, bg) = pick(colors);
          expect(contrast(fg, bg), greaterThanOrEqualTo(4.5));
        });
      }
    });
  }
}
