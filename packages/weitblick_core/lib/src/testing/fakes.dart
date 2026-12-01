import 'dart:async';

import 'package:weitblick_core/src/contracts/contracts.dart';

/// [ActivitySource] whose samples are emitted by the test.
final class FakeActivitySource implements ActivitySource {
  /// Creates the source. With [clock], [emitState] stamps the current time.
  new({this.clock});

  /// Optional clock used by [emitState].
  final Clock? clock;

  final _controller = StreamController<ActivitySample>.broadcast(sync: true);

  /// Whether the source is running.
  bool get isRunning => _running;
  bool _running = false;

  /// Number of [start] calls.
  int startCount = 0;

  /// Number of [stop] calls.
  int stopCount = 0;

  @override
  Stream<ActivitySample> get samples => _controller.stream;

  @override
  Future<void> start() async {
    _running = true;
    startCount++;
  }

  @override
  Future<void> stop() async {
    _running = false;
    stopCount++;
  }

  /// Emits [sample], but only while running (like a real source).
  void emit(ActivitySample sample) {
    if (_running) _controller.add(sample);
  }

  /// Emits a sample stamped with the time of [clock] (or [at]).
  void emitState(
    ActivityState state, {
    Duration idleFor = Duration.zero,
    bool fullscreen = false,
    DateTime? at,
  }) {
    final time = at ?? clock?.now();
    if (time == null) {
      throw StateError('emitState needs a clock or an explicit at');
    }
    emit(ActivitySample(state: state, idleFor: idleFor, at: time, fullscreenAppActive: fullscreen));
  }

  /// Closes the stream.
  Future<void> close() => _controller.close();
}

/// In-memory [StatsRepository].
final class InMemoryStatsRepository implements StatsRepository {
  /// All stored breaks in order.
  final List<BreakRecord> breaks = [];

  /// All reported active times in order.
  final List<({DateTime at, Duration duration})> activeTimes = [];

  @override
  Future<void> addBreak(BreakRecord r) async => breaks.add(r);

  @override
  Future<void> addActiveTime(DateTime at, Duration d) async =>
      activeTimes.add((at: at, duration: d));

  @override
  Future<List<DayStats>> range(DateTime fromDay, DateTime toDay) async {
    final from = _dayOf(fromDay);
    final to = _dayOf(toDay);
    final result = <DayStats>[];
    // Count calendar days via the constructor so DST changes don't matter.
    for (var i = 0; ; i++) {
      final day = DateTime(from.year, from.month, from.day + i);
      if (day.isAfter(to)) break;
      final dayBreaks = breaks.where((b) => _dayOf(b.at) == day);
      int count(BreakOutcome o) => dayBreaks.where((b) => b.outcome == o).length;
      final screen = activeTimes
          .where((a) => _dayOf(a.at) == day)
          .fold(Duration.zero, (sum, a) => sum + a.duration);
      result.add(
        DayStats(
          day: day,
          done: count(BreakOutcome.done),
          skipped: count(BreakOutcome.skipped),
          snoozed: count(BreakOutcome.snoozed),
          activeScreenTime: screen,
        ),
      );
    }
    return result;
  }

  static DateTime _dayOf(DateTime t) => DateTime(t.year, t.month, t.day);
}

/// In-memory [SettingsRepository].
final class InMemorySettingsRepository implements SettingsRepository {
  /// Creates the repository with [initial] (defaults if omitted).
  new([WeitblickSettings initial = const WeitblickSettings()]) : _current = initial;

  WeitblickSettings _current;
  final _controller = StreamController<WeitblickSettings>.broadcast(sync: true);

  /// Number of [save] calls.
  int saveCount = 0;

  /// The currently stored settings.
  WeitblickSettings get current => _current;

  @override
  Future<WeitblickSettings> load() async => _current;

  @override
  Future<void> save(WeitblickSettings s) async {
    _current = s;
    saveCount++;
    _controller.add(s);
  }

  @override
  Stream<WeitblickSettings> watch() => _controller.stream;
}

/// [BreakPresenter] that records every call.
final class FakeBreakPresenter implements BreakPresenter {
  final _actions = StreamController<BreakAction>.broadcast(sync: true);

  /// All calls in order, e.g. `showBreak(huepfen, 20s)`, `update(14s)`,
  /// `showDone`, `hide`.
  final List<String> calls = [];

  /// Whether something is currently shown.
  bool visible = false;

  /// Animation of the last [showBreak].
  String? lastAnimation;

  /// Length of the last [showBreak].
  Duration? lastLength;

  /// Last reported remaining time.
  Duration? lastRemaining;

  @override
  Future<void> showBreak({required String animation, required Duration length}) async {
    visible = true;
    lastAnimation = animation;
    lastLength = length;
    calls.add('showBreak($animation, ${length.inSeconds}s)');
  }

  @override
  Future<void> updateRemaining(Duration remaining) async {
    lastRemaining = remaining;
    calls.add('update(${remaining.inSeconds}s)');
  }

  @override
  Future<void> showDone() async => calls.add('showDone');

  @override
  Future<void> hide() async {
    visible = false;
    calls.add('hide');
  }

  @override
  Stream<BreakAction> get actions => _actions.stream;

  /// Simulates a user click.
  void tap(BreakAction action) => _actions.add(action);
}

/// [OwlAnimationPicker] that cycles through a fixed list.
final class FakeOwlAnimationPicker implements OwlAnimationPicker {
  /// Creates the picker with a non-empty [sequence].
  new([this.sequence = const ['umschauen', 'huepfen']])
    : assert(sequence.isNotEmpty, 'sequence must not be empty');

  /// The animations in order.
  final List<String> sequence;

  /// Number of picks so far.
  int picks = 0;

  @override
  String pickBreakAnimation() => sequence[picks++ % sequence.length];
}
