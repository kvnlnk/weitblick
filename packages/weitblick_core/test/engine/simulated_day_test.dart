import 'package:test/test.dart';
import 'package:weitblick_core/weitblick_core.dart';

import 'engine_harness.dart';

void main() {
  test('a simulated 8-hour workday yields the expected breaks', () {
    // Expected values worked out by hand from the rules (20 min interval,
    // 20 s break, 5 min rest threshold): a break is due after 20 * k + (k - 1) / 3
    // minutes of a continuous active block.
    final h = EngineHarness(start: DateTime(2026, 12, 1, 8))
      // 08:00-10:00 typing: breaks after 20:00, 40:20, 60:40, 81:00, 101:20.
      ..active(const Duration(hours: 2))
      // 10:00-10:15 coffee, screen locked.
      ..locked(min(15))
      // 10:15-12:00 typing with 4 minutes of reading in between: 5 breaks.
      ..active(min(50))
      ..idle(min(4))
      ..active(min(51))
      // 12:00-13:00 lunch, screen on but untouched.
      ..idle(const Duration(hours: 1))
      // 13:00-17:00 typing: 11 breaks (the 12th would be due after 243:40).
      ..active(const Duration(hours: 4));

    int count(BreakOutcome o) => h.records.where((r) => r.outcome == o).length;
    expect(count(BreakOutcome.done), 21);
    expect(count(BreakOutcome.rested), 2);
    expect(count(BreakOutcome.skipped), 0);
    expect(count(BreakOutcome.snoozed), 0);
    expect(h.clock.now(), DateTime(2026, 12, 1, 17));

    // No two consecutive breaks share an animation.
    final animations = h.records
        .where((r) => r.outcome == BreakOutcome.done)
        .map((r) => r.animation)
        .toList();
    for (var i = 1; i < animations.length; i++) {
      expect(animations[i], isNot(animations[i - 1]));
    }
  });
}
