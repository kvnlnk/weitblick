import 'package:weitblick_core/src/contracts/time.dart';

/// Manually advanced clock that is also a [Ticker].
///
/// [advance] moves time forward and fires all due [periodic] callbacks in
/// chronological order. Inside a callback, [now] returns exactly the due time.
/// No real timers are involved.
final class FakeClock implements Clock, Ticker {
  /// Creates the clock, starting at 2026-12-01 09:00 (a Tuesday) by default.
  new([DateTime? start]) : _now = start ?? DateTime(2026, 12, 1, 9);

  DateTime _now;
  bool _advancing = false;
  final List<_FakeSubscription> _subscriptions = [];
  int _nextId = 0;

  @override
  DateTime now() => _now;

  /// Number of running tickers (to verify cleanup in tests).
  int get activeTickers => _subscriptions.length;

  @override
  TickerSubscription periodic(Duration period, void Function() onTick) {
    if (period <= Duration.zero) {
      throw ArgumentError.value(period, 'period', 'must be positive');
    }
    final sub = _FakeSubscription(
      clock: this,
      id: _nextId++,
      period: period,
      onTick: onTick,
      nextFire: _now.add(period),
    );
    _subscriptions.add(sub);
    return sub;
  }

  /// Moves time forward by [by] and fires all due callbacks.
  ///
  /// Must not be called from inside a tick callback; that would let time run
  /// backwards once the outer call finishes.
  void advance(Duration by) {
    if (by < Duration.zero) {
      throw ArgumentError.value(by, 'by', 'must not be negative');
    }
    if (_advancing) {
      throw StateError('advance() must not be called from a tick callback');
    }
    _advancing = true;
    try {
      final target = _now.add(by);
      while (true) {
        final due = _nextDue(target);
        if (due == null) break;
        _now = due.nextFire;
        due.nextFire = due.nextFire.add(due.period);
        due.onTick();
      }
      _now = target;
    } finally {
      _advancing = false;
    }
  }

  /// Advances in steps of [step] until [total] is reached and calls [onStep]
  /// after each step, e.g. to emit activity samples in between.
  void advanceInSteps(Duration total, Duration step, [void Function()? onStep]) {
    if (step <= Duration.zero) {
      throw ArgumentError.value(step, 'step', 'must be positive');
    }
    var remaining = total;
    while (remaining > Duration.zero) {
      final next = remaining < step ? remaining : step;
      advance(next);
      remaining -= next;
      onStep?.call();
    }
  }

  _FakeSubscription? _nextDue(DateTime target) {
    _FakeSubscription? best;
    for (final s in _subscriptions) {
      if (s.nextFire.isAfter(target)) continue;
      if (best == null ||
          s.nextFire.isBefore(best.nextFire) ||
          (s.nextFire == best.nextFire && s.id < best.id)) {
        best = s;
      }
    }
    return best;
  }
}

final class _FakeSubscription implements TickerSubscription {
  new({
    required this.clock,
    required this.id,
    required this.period,
    required this.onTick,
    required this.nextFire,
  });

  final FakeClock clock;
  final int id;
  final Duration period;
  final void Function() onTick;
  DateTime nextFire;

  @override
  void cancel() => clock._subscriptions.remove(this);
}
