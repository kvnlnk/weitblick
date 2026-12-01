import 'dart:async';

import 'package:weitblick_core/src/contracts/time.dart';

/// [Clock] backed by the system time. Use only in the apps, never in tests.
final class SystemClock implements Clock {
  /// Creates the system clock.
  const new();

  @override
  DateTime now() => DateTime.now();
}

/// [Ticker] backed by `Timer.periodic`. Use only in the apps, never in tests.
final class TimerTicker implements Ticker {
  /// Creates the ticker.
  const new();

  @override
  TickerSubscription periodic(Duration period, void Function() onTick) =>
      _TimerSubscription(Timer.periodic(period, (_) => onTick()));
}

final class _TimerSubscription implements TickerSubscription {
  new(this._timer);

  final Timer _timer;

  @override
  void cancel() => _timer.cancel();
}
