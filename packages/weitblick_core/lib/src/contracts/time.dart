/// Provides the current time.
///
/// Logic never calls `DateTime.now()` directly but gets a [Clock] injected.
/// Tests use `FakeClock` from `testing.dart`.
abstract interface class Clock {
  /// The current local time.
  DateTime now();
}

/// Schedules recurring callbacks, e.g. the one-second tick of the break countdown.
///
/// Replaces `Timer.periodic` so tests run without real timers. `FakeClock`
/// implements both [Clock] and [Ticker], so advancing time fires all due
/// callbacks in order.
abstract interface class Ticker {
  /// Calls [onTick] every [period] until the returned [TickerSubscription] is
  /// cancelled. The first call happens after one full [period], not immediately.
  TickerSubscription periodic(Duration period, void Function() onTick);
}

/// Handle to a running [Ticker.periodic].
abstract interface class TickerSubscription {
  /// Stops the ticks. Calling it more than once has no effect.
  void cancel();
}
