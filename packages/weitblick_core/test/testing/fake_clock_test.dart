import 'package:test/test.dart';
import 'package:weitblick_core/testing.dart';
import 'package:weitblick_core/weitblick_core.dart';

void main() {
  test('starts at the given time and advances', () {
    final clock = FakeClock(DateTime(2026, 1, 1, 12));
    expect(clock.now(), DateTime(2026, 1, 1, 12));
    clock.advance(const Duration(minutes: 90));
    expect(clock.now(), DateTime(2026, 1, 1, 13, 30));
  });

  test('periodic fires once per period, first after one full period', () {
    final clock = FakeClock();
    final start = clock.now();
    final fired = <Duration>[];
    clock.periodic(const Duration(seconds: 1), () => fired.add(clock.now().difference(start)));

    clock.advance(const Duration(milliseconds: 999));
    expect(fired, isEmpty);
    clock.advance(const Duration(milliseconds: 2001));
    expect(fired, const [Duration(seconds: 1), Duration(seconds: 2), Duration(seconds: 3)]);
  });

  test('interleaves several tickers in chronological order', () {
    final clock = FakeClock();
    final log = <String>[];
    clock
      ..periodic(const Duration(seconds: 2), () => log.add('two'))
      ..periodic(const Duration(seconds: 3), () => log.add('three'))
      ..advance(const Duration(seconds: 6));
    expect(log, ['two', 'three', 'two', 'two', 'three']);
  });

  test('cancel stops a ticker, also from inside its own callback', () {
    final clock = FakeClock();
    var count = 0;
    late final TickerSubscriptionHolder holder;
    holder = TickerSubscriptionHolder(
      clock.periodic(const Duration(seconds: 1), () {
        count++;
        if (count == 3) holder.sub.cancel();
      }),
    );
    clock.advance(const Duration(seconds: 10));
    expect(count, 3);
    expect(clock.activeTickers, 0);
    holder.sub.cancel();
  });

  test('tickers created inside a callback run in the same advance', () {
    final clock = FakeClock();
    final log = <String>[];
    clock
      ..periodic(const Duration(seconds: 1), () {
        if (log.isEmpty) {
          clock.periodic(const Duration(seconds: 1), () => log.add('inner'));
        }
        log.add('outer');
      })
      ..advance(const Duration(seconds: 2));
    expect(log, ['outer', 'outer', 'inner']);
  });

  test('advanceInSteps calls onStep after every step', () {
    final clock = FakeClock();
    final start = clock.now();
    final steps = <Duration>[];
    clock.advanceInSteps(
      const Duration(seconds: 12),
      const Duration(seconds: 5),
      () => steps.add(clock.now().difference(start)),
    );
    expect(steps, const [Duration(seconds: 5), Duration(seconds: 10), Duration(seconds: 12)]);
  });

  test('rejects negative advance, non-positive periods and steps', () {
    final clock = FakeClock();
    expect(() => clock.advance(const Duration(seconds: -1)), throwsArgumentError);
    expect(() => clock.periodic(Duration.zero, () {}), throwsArgumentError);
    expect(
      () => clock.advanceInSteps(const Duration(seconds: 5), Duration.zero),
      throwsArgumentError,
    );
  });

  test('rejects advance from inside a tick callback and stays usable', () {
    final clock = FakeClock();
    final start = clock.now();
    Object? error;
    final sub = clock.periodic(const Duration(seconds: 1), () {
      try {
        clock.advance(const Duration(seconds: 1));
      } on Object catch (e) {
        error = e;
      }
    });
    clock.advance(const Duration(seconds: 1));
    sub.cancel();
    expect(error, isA<StateError>());
    expect(clock.now(), start.add(const Duration(seconds: 1)));
    clock.advance(const Duration(seconds: 1));
    expect(clock.now(), start.add(const Duration(seconds: 2)));
  });
}

/// Lets a callback reference its own subscription.
class TickerSubscriptionHolder {
  new(this.sub);

  final TickerSubscription sub;
}
