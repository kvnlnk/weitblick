import 'dart:async';

import 'package:weitblick_core/testing.dart';
import 'package:weitblick_core/weitblick_core.dart';

/// Wires a [DefaultBreakEngine] to fakes and drives it like a real user.
final class EngineHarness {
  /// With [manualTicks], the engine's ticker only fires on [tick], so a test
  /// can simulate missed ticks (e.g. a suspended computer).
  new({
    WeitblickSettings settings = const WeitblickSettings(),
    DateTime? start,
    bool manualTicks = false,
    BreakPresenter? presenter,
  }) : clock = FakeClock(start),
       presenterUnderTest = presenter {
    source = FakeActivitySource(clock: clock);
    unawaited(source.start());
    engine = DefaultBreakEngine(
      source: source,
      presenter: presenterUnderTest ?? this.presenter,
      picker: picker,
      stats: stats,
      settings: settings,
      settingsChanges: settingsChanges.stream,
      clock: clock,
      ticker: manualTicks ? _manualTicker : clock,
      deviceId: 'test-device',
    );
    engine.states.listen(states.add);
  }

  final FakeClock clock;
  late final FakeActivitySource source;
  final presenter = FakeBreakPresenter();

  /// Replaces [presenter] for tests that need a custom one.
  final BreakPresenter? presenterUnderTest;
  final picker = FakeOwlAnimationPicker();
  final stats = InMemoryStatsRepository();
  final settingsChanges = StreamController<WeitblickSettings>.broadcast(sync: true);
  late final DefaultBreakEngine engine;
  final _manualTicker = ManualTicker();

  /// Fires the engine's ticker once (only with `manualTicks`).
  void tick() => _manualTicker.fire();

  /// Every emitted state, in order. States are delivered asynchronously, so
  /// pump the event queue before reading this.
  final List<EngineState> states = [];

  /// Every finished break, in order, as stored (synchronously) in [stats].
  List<BreakRecord> get records => stats.breaks;

  /// Current engine state.
  EngineState get state => engine.current;

  /// The user types for [d]: samples every 5 s with no idle time.
  void active(Duration d, {bool fullscreen = false}) =>
      _run(d, (_) => (ActivityState.active, Duration.zero, fullscreen));

  /// The user stops typing (e.g. reads) for [d]: idle time grows from [from].
  void idle(Duration d, {Duration from = Duration.zero}) =>
      _run(d, (elapsed) => (ActivityState.active, from + elapsed, false));

  /// The screen is locked for [d].
  void locked(Duration d) => _run(d, (_) => (ActivityState.locked, Duration.zero, false));

  /// Time passes without any new sample (e.g. the source hangs).
  void silence(Duration d) => clock.advance(d);

  void _run(Duration d, (ActivityState, Duration, bool) Function(Duration elapsed) sampleAt) {
    final start = clock.now();
    void emit() {
      final (state, idleFor, fullscreen) = sampleAt(clock.now().difference(start));
      source.emitState(state, idleFor: idleFor, fullscreen: fullscreen);
    }

    emit();
    clock.advanceInSteps(d, const Duration(seconds: 5), emit);
  }
}

/// Shorthand for minutes.
Duration min(int m) => Duration(minutes: m);

/// Shorthand for seconds.
Duration sec(int s) => Duration(seconds: s);

/// [Ticker] that fires only when the test calls [fire].
final class ManualTicker implements Ticker {
  final List<void Function()> _callbacks = [];

  @override
  TickerSubscription periodic(Duration period, void Function() onTick) {
    _callbacks.add(onTick);
    return _ManualSubscription(() => _callbacks.remove(onTick));
  }

  /// Calls every registered callback once.
  void fire() {
    for (final c in List.of(_callbacks)) {
      c();
    }
  }
}

final class _ManualSubscription implements TickerSubscription {
  new(this._cancel);

  final void Function() _cancel;

  @override
  void cancel() => _cancel();
}
