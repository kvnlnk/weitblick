import 'dart:async';

import 'package:weitblick_core/src/contracts/contracts.dart';

/// The break logic shared by desktop and phone.
///
/// Driven by [ActivitySample]s and a one-second [Ticker]; all time comes from
/// the injected [Clock].
final class DefaultBreakEngine implements BreakEngine {
  /// Creates the engine and starts listening to [source].
  ///
  /// The caller starts and stops [source] itself. After [dispose], every
  /// command is ignored.
  new({
    required ActivitySource source,
    required BreakPresenter presenter,
    required this._picker,
    required this._stats,
    required WeitblickSettings settings,
    required Clock clock,
    required Ticker ticker,
    required this._deviceId,
    Stream<WeitblickSettings>? settingsChanges,
  }) : _presenter = presenter,
       _settings = settings.clamped(),
       _clock = clock,
       _lastStep = clock.now(),
       _state = EngineState.initial(interval: settings.clamped().interval) {
    _subscriptions
      ..add(source.samples.listen(_onSample))
      ..add(presenter.actions.listen(_onAction));
    if (settingsChanges != null) _subscriptions.add(settingsChanges.listen(_onSettings));
    _tick = ticker.periodic(const Duration(seconds: 1), _step);
  }

  /// How long the done state stays visible before the presenter hides it.
  static const doneVisibleFor = Duration(seconds: 4);

  /// Longest postponement of a due break while a fullscreen app is active.
  static const maxFullscreenPostpone = Duration(minutes: 10);

  /// A sample older than this no longer proves presence (sources report every 5 s).
  static const maxSampleAge = Duration(seconds: 15);

  /// Ticks further apart than this mean the process was suspended; that time is not counted.
  static const maxTickGap = Duration(seconds: 10);

  /// Screen time is reported to the [StatsRepository] in batches of this size.
  static const statsBatch = Duration(minutes: 1);

  /// Minimum work in an interval for a rest to be recorded as [BreakOutcome.rested].
  static const minWorkForRestRecord = Duration(minutes: 1);

  final BreakPresenter _presenter;
  final String _deviceId;
  final OwlAnimationPicker _picker;
  final StatsRepository _stats;
  WeitblickSettings _settings;
  final Clock _clock;

  // Delivered asynchronously, so listeners may call engine commands without
  // re-entering a transition that is still in progress.
  final _states = StreamController<EngineState>.broadcast();
  final _records = StreamController<BreakRecord>.broadcast();
  final List<StreamSubscription<Object?>> _subscriptions = [];
  late final TickerSubscription _tick;

  EngineState _state;
  ActivitySample? _lastSample;
  DateTime _lastStep;
  DateTime? _breakEndsAt;
  DateTime? _hideAt;
  DateTime? _postponedSince;
  DateTime? _lastActionAt;
  Duration _pendingActive = Duration.zero;
  DateTime? _pendingAt;
  bool _disposed = false;

  @override
  Stream<EngineState> get states => _states.stream;

  @override
  EngineState get current => _state;

  @override
  Stream<BreakRecord> get records => _records.stream;

  void _onSample(ActivitySample sample) {
    // Settle the time since the last step with the previous sample, then let
    // the new sample drive the transitions from now on.
    _step();
    final actionAt = _lastActionAt;
    // A measurement from before the last user action is outdated.
    if (actionAt != null && sample.at.isBefore(actionAt)) return;
    _lastSample = sample;
    _step();
  }

  /// A command from the user proves presence, even if the last sample says otherwise.
  void _noteUserAction(DateTime now) {
    _lastActionAt = now;
    final sample = _lastSample;
    if (sample == null) return;
    _lastSample = ActivitySample(
      state: ActivityState.active,
      idleFor: Duration.zero,
      at: now,
      fullscreenAppActive: sample.fullscreenAppActive,
    );
  }

  /// Reads the clock. If it was set back, the running deadlines move along, so
  /// the jump neither prolongs a break nor a fullscreen postponement.
  DateTime _readClock() {
    final now = _clock.now();
    final jump = now.difference(_lastStep);
    if (jump.isNegative) {
      _breakEndsAt = _breakEndsAt?.add(jump);
      _hideAt = _hideAt?.add(jump);
      _postponedSince = _postponedSince?.add(jump);
      _lastActionAt = _lastActionAt?.add(jump);
      _lastStep = now;
    }
    return now;
  }

  /// New settings apply at once; a new interval also applies to the running one.
  void _onSettings(WeitblickSettings settings) {
    _settings = settings.clamped();
    _setState(_state.copyWith(interval: _settings.interval));
    if (!_settings.postponeOnFullscreen || _state.worked < _state.interval) {
      _postponedSince = null;
    }
  }

  void _onAction(BreakAction action) => switch (action) {
    BreakAction.startNow => startBreakNow(),
    BreakAction.skip => skipBreak(),
    BreakAction.snooze => snooze(),
  };

  void _step() {
    if (_disposed) return;
    final now = _readClock();
    final from = _lastStep;
    final dt = now.difference(from);
    _lastStep = now;

    if (_hideAt case final hideAt? when !now.isBefore(hideAt)) {
      _hideAt = null;
      unawaited(_presenter.hide());
    }

    if (_state.phase == EnginePhase.paused) {
      if (_isAway(now)) _rest(now, EnginePhase.paused);
      if (!now.isBefore(_state.pausedUntil!)) _endPause(now);
      return;
    }

    if (_state.phase == EnginePhase.inBreak) {
      _updateBreak(now);
      return;
    }

    // The second that just passed counts if the user was present when it began.
    if (_state.phase == EnginePhase.focusing &&
        dt > Duration.zero &&
        dt <= maxTickGap &&
        _isPresent(from) &&
        !_settings.isQuiet(from)) {
      _countWork(from, dt);
    }

    if (_settings.isQuiet(now)) {
      _postponedSince = null;
      if (_isAway(now)) _rest(now, EnginePhase.quietHours);
      _setState(_state.copyWith(phase: EnginePhase.quietHours));
      return;
    }
    if (_isAway(now)) {
      _rest(now, EnginePhase.resting);
      return;
    }

    if (_state.phase == EnginePhase.quietHours) {
      _setState(_state.copyWith(phase: EnginePhase.focusing));
      return;
    }

    if (_state.phase == EnginePhase.resting) {
      if (_isPresent(now)) _setState(_state.copyWith(phase: EnginePhase.focusing));
      return;
    }

    if (_state.worked >= _state.interval && !_postpone(now)) _startBreak(now);
  }

  /// Adds [dt] of screen time that started at [from].
  void _countWork(DateTime from, Duration dt) {
    if (_pendingAt case final at? when !_sameDay(at, from)) _flushStats();
    _setState(_state.copyWith(worked: _state.worked + dt));
    _pendingActive += dt;
    _pendingAt = from;
    if (_pendingActive >= statsBatch) _flushStats();
  }

  void _flushStats() {
    final at = _pendingAt;
    if (at == null || _pendingActive <= Duration.zero) return;
    unawaited(_stats.addActiveTime(at, _pendingActive));
    _pendingActive = Duration.zero;
    _pendingAt = null;
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Whether a due break waits for a fullscreen app, at most [maxFullscreenPostpone].
  bool _postpone(DateTime now) {
    final fullscreen = _lastSample?.fullscreenAppActive ?? false;
    if (!fullscreen || !_settings.postponeOnFullscreen) return false;
    final since = _postponedSince ??= now;
    return now.difference(since) < maxFullscreenPostpone;
  }

  /// Idle time of the last sample, extrapolated to [now].
  Duration? _idleAt(DateTime now) {
    final sample = _lastSample;
    if (sample == null) return null;
    final idle = sample.idleFor + now.difference(sample.at);
    final actionAt = _lastActionAt;
    if (actionAt == null) return idle;
    // Sources measure asynchronously, so a sample may miss the latest action.
    final sinceAction = now.difference(actionAt);
    return idle < sinceAction ? idle : sinceAction;
  }

  bool _isAway(DateTime now) {
    final sample = _lastSample;
    if (sample == null) return false;
    return sample.state == ActivityState.locked || _idleAt(now)! >= _settings.restThreshold;
  }

  bool _isPresent(DateTime now) {
    final sample = _lastSample;
    if (sample == null) return false;
    final age = now.difference(sample.at);
    // A sample dated after now (clock moved backwards) proves nothing.
    return sample.state != ActivityState.locked &&
        !age.isNegative &&
        age < maxSampleAge &&
        _idleAt(now)! < _settings.restThreshold;
  }

  /// The user is away: the eyes rest and the interval starts over, also during
  /// a user pause or quiet hours. Does nothing when repeated during the same rest.
  void _rest(DateTime now, EnginePhase phase) {
    _flushStats();
    _postponedSince = null;
    if (_state.worked >= minWorkForRestRecord) {
      _addRecord(BreakOutcome.rested, '', now);
    }
    _setState(_state.copyWith(phase: phase, worked: Duration.zero));
  }

  void _updateBreak(DateTime now) {
    if (_isAway(now)) {
      // The user left the screen, which is exactly what the break asks for.
      _finishBreak(BreakOutcome.done, now, showDone: false);
      return;
    }
    final left = _breakEndsAt!.difference(now);
    if (left <= Duration.zero) {
      _finishBreak(BreakOutcome.done, now, showDone: true);
      return;
    }
    final remaining = _ceilToSeconds(left);
    if (remaining == _state.breakRemaining) return;
    _setState(_state.copyWith(breakRemaining: remaining));
    unawaited(_presenter.updateRemaining(remaining));
  }

  void _finishBreak(
    BreakOutcome outcome,
    DateTime now, {
    required bool showDone,
    Duration workedAfter = Duration.zero,
  }) {
    // Leave the break before calling out, so a presenter reacting synchronously
    // cannot end the same break twice.
    final animation = _state.breakAnimation ?? '';
    _breakEndsAt = null;
    _setState(
      _state.copyWith(
        phase: _basePhase(now),
        worked: workedAfter,
        breakRemaining: Duration.zero,
        clearBreakAnimation: true,
        snoozesInRow: outcome == BreakOutcome.snoozed ? _state.snoozesInRow + 1 : 0,
      ),
    );
    _addRecord(outcome, animation, now);
    if (showDone) {
      _hideAt = now.add(doneVisibleFor);
      unawaited(_presenter.showDone());
    } else {
      unawaited(_presenter.hide());
    }
  }

  /// Phase to return to after a break or a user pause.
  EnginePhase _basePhase(DateTime now) =>
      _settings.isQuiet(now) ? EnginePhase.quietHours : EnginePhase.focusing;

  void _endPause(DateTime now) =>
      _setState(_state.copyWith(phase: _basePhase(now), clearPausedUntil: true));

  /// Pausing during a break drops that break (no record) and starts a fresh
  /// interval after the pause.
  void _pauseUntil(DateTime until) {
    final inBreak = _state.phase == EnginePhase.inBreak;
    _breakEndsAt = null;
    _postponedSince = null;
    _setState(
      _state.copyWith(
        phase: EnginePhase.paused,
        worked: inBreak ? Duration.zero : null,
        pausedUntil: until,
        breakRemaining: Duration.zero,
        clearBreakAnimation: true,
      ),
    );
    if (inBreak) unawaited(_presenter.hide());
  }

  void _addRecord(BreakOutcome outcome, String animation, DateTime at) {
    final record = BreakRecord(at: at, outcome: outcome, animation: animation, deviceId: _deviceId);
    _records.add(record);
    unawaited(_stats.addBreak(record));
  }

  static Duration _ceilToSeconds(Duration d) {
    final micros = d.inMicroseconds;
    const perSecond = Duration.microsecondsPerSecond;
    return Duration(seconds: (micros + perSecond - 1) ~/ perSecond);
  }

  void _startBreak(DateTime now) {
    final animation = _picker.pickBreakAnimation();
    final length = _settings.breakLength;
    _lastStep = now;
    _breakEndsAt = now.add(length);
    _hideAt = null;
    _postponedSince = null;
    _setState(
      _state.copyWith(
        phase: EnginePhase.inBreak,
        breakAnimation: animation,
        breakRemaining: length,
        clearPausedUntil: true,
      ),
    );
    unawaited(_presenter.showBreak(animation: animation, length: length));
  }

  void _setState(EngineState next) {
    if (next == _state) return;
    _state = next;
    _states.add(next);
  }

  @override
  void startBreakNow() {
    if (_disposed || _state.phase == EnginePhase.inBreak) return;
    final now = _readClock();
    _noteUserAction(now);
    _startBreak(now);
  }

  @override
  void skipBreak() {
    if (_disposed || _state.phase != EnginePhase.inBreak) return;
    _finishBreak(BreakOutcome.skipped, _readClock(), showDone: false);
  }

  @override
  void snooze([Duration by = const Duration(minutes: 5)]) {
    if (_disposed || _state.phase != EnginePhase.inBreak) return;
    final left = _state.interval - by;
    _finishBreak(
      BreakOutcome.snoozed,
      _readClock(),
      showDone: false,
      workedAfter: left.isNegative ? Duration.zero : left,
    );
  }

  @override
  void pauseFor(Duration d) {
    if (_disposed) return;
    _pauseUntil(_readClock().add(d));
  }

  /// Pauses until the next 04:00. Called between midnight and 04:00, that is
  /// the same morning.
  @override
  void pauseUntilTomorrow() {
    if (_disposed) return;
    final now = _readClock();
    final dayOffset = now.hour < 4 ? 0 : 1;
    _pauseUntil(DateTime(now.year, now.month, now.day + dayOffset, 4));
  }

  @override
  void resume() {
    if (_disposed || _state.phase != EnginePhase.paused) return;
    final now = _readClock();
    _noteUserAction(now);
    _endPause(now);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (_state.phase == EnginePhase.inBreak || _hideAt != null) unawaited(_presenter.hide());
    _tick.cancel();
    _flushStats();
    for (final s in _subscriptions) {
      unawaited(s.cancel());
    }
    unawaited(_states.close());
    unawaited(_records.close());
  }
}
