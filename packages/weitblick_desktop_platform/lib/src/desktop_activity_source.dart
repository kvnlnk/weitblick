import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop_platform/src/dbus_probes.dart';
import 'package:weitblick_desktop_platform/src/probes.dart';
import 'package:weitblick_desktop_platform/src/windows_probes.dart';
import 'package:weitblick_desktop_platform/src/x11_fullscreen_probe.dart';
import 'package:weitblick_desktop_platform/src/x11_idle_probe.dart';

/// Which backends a [DesktopActivitySource] currently uses (for "About").
final class ActivityDiagnostics {
  /// Creates diagnostics.
  const new({
    required this.idleBackend,
    required this.lockBackend,
    required this.fullscreenBackend,
  });

  /// Name of the idle backend in use, or `null` if none answers (the user then
  /// always counts as active).
  final String? idleBackend;

  /// Name of the lock backend, or `null` if it does not answer.
  final String? lockBackend;

  /// Name of the fullscreen backend, or `null` if none can tell (breaks are
  /// then not postponed).
  final String? fullscreenBackend;
}

/// [ActivitySource] for Linux and Windows desktops, polling idle, lock and
/// fullscreen probes.
final class DesktopActivitySource implements ActivitySource {
  /// Creates the source. [_idleProbes] and [_fullscreenProbes] are tried in
  /// order; the first one that answers is used. `closers` release the probes' connections on [close].
  new({
    required this._idleProbes,
    required this._lockProbe,
    required this._clock,
    required this._ticker,
    this._fullscreenProbes = const [],
    this.pollInterval = const Duration(seconds: 5),
    this._closers = const [],
  });

  /// The source for the session the app runs in, on Windows or Linux. Call
  /// [close] when done.
  factory forSession() => Platform.isWindows
      ? DesktopActivitySource.forWindowsSession()
      : DesktopActivitySource.forLinuxSession();

  /// The source for the running Windows session: last input, session lock and
  /// fullscreen state, all from Win32 calls that answer at once.
  factory forWindowsSession() => DesktopActivitySource(
    idleProbes: [WindowsIdleProbe()],
    lockProbe: WindowsLockProbe(),
    fullscreenProbes: [WindowsFullscreenProbe()],
    clock: const SystemClock(),
    ticker: const TimerTicker(),
  );

  /// The source for the running Linux session: GNOME Mutter, then the
  /// freedesktop screen saver (KDE), then X11 (only in an X11 session); lock
  /// state from logind; fullscreen from the optional GNOME extension, then the
  /// X11 window manager. Call [close] when done.
  factory forLinuxSession({Map<String, String>? environment}) {
    final env = environment ?? Platform.environment;
    final session = DBusClient.session();
    final system = DBusClient.system();
    final isX11 = isX11Session(env);
    final x11 = isX11 ? X11IdleProbe() : null;
    final x11Fullscreen = X11FullscreenProbe(seesAllWindows: isX11, display: env['DISPLAY']);
    return DesktopActivitySource(
      idleProbes: [
        MutterIdleProbe(session),
        ScreenSaverIdleProbe(session, replyInMilliseconds: ScreenSaverIdleProbe.isKdeSession(env)),
        ?x11,
      ],
      lockProbe: LogindLockProbe(system),
      fullscreenProbes: [GnomeFullscreenProbe(session), x11Fullscreen],
      clock: const SystemClock(),
      ticker: const TimerTicker(),
      closers: [
        session.close,
        system.close,
        if (x11 != null) () async => x11.close(),
        () async => x11Fullscreen.close(),
      ],
    );
  }

  /// Whether [env] describes an X11 session (not Wayland), where X11 idle
  /// times reflect all input.
  static bool isX11Session(Map<String, String> env) =>
      env['XDG_SESSION_TYPE'] == 'x11' ||
      (env['XDG_SESSION_TYPE'] == null && env['WAYLAND_DISPLAY'] == null && env['DISPLAY'] != null);

  /// Time between two polls.
  final Duration pollInterval;

  final List<Future<void> Function()> _closers;
  Future<void>? _closing;
  bool get _closed => _closing != null;

  /// Stops polling for good, completes [samples] and closes the D-Bus and X11
  /// connections of [DesktopActivitySource.forLinuxSession]. Every closer runs even if
  /// an earlier one throws; the first error is rethrown afterwards. Later calls
  /// return the same future, so they also wait for the teardown and see its error.
  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    await stop();
    (Object, StackTrace)? failure;
    for (final close in _closers) {
      try {
        await close();
      } on Object catch (e, st) {
        failure ??= (e, st);
      }
    }
    await _samples.close();
    if (failure case (final e, final st)) Error.throwWithStackTrace(e, st);
  }

  final List<IdleProbe> _idleProbes;
  final LockProbe _lockProbe;
  final List<FullscreenProbe> _fullscreenProbes;
  final Clock _clock;
  final Ticker _ticker;
  final _samples = StreamController<ActivitySample>.broadcast();
  TickerSubscription? _poll;
  IdleProbe? _idleProbe;
  bool _lockAvailable = false;
  FullscreenProbe? _fullscreenProbe;
  int _generation = 0;
  int? _measuringGeneration;
  final Set<Completer<Object?>> _pendingQueries = {};

  /// Backends whose last query has not returned yet; they are not asked again
  /// until it does, so a hanging backend never piles up requests.
  final Set<Object> _busy = {};

  /// The backends in use; meaningful after the first sample.
  ActivityDiagnostics diagnostics() => ActivityDiagnostics(
    idleBackend: _idleProbe?.name,
    lockBackend: _lockAvailable ? _lockProbe.name : null,
    fullscreenBackend: _fullscreenProbe?.name,
  );

  @override
  Stream<ActivitySample> get samples => _samples.stream;

  @override
  Future<void> start() async {
    if (_closed) throw StateError('DesktopActivitySource is closed');
    if (_poll != null) return;
    final generation = ++_generation;
    _poll = _ticker.periodic(pollInterval, _onTick);
    await _measure(generation);
  }

  @override
  Future<void> stop() async {
    _poll?.cancel();
    _poll = null;
    _generation++;
    // Release a measurement that still waits, so it ends without new queries.
    _timeOutPendingQueries();
  }

  /// A measurement still waiting at the next tick has waited one full poll
  /// interval: its pending backend queries count as unavailable.
  void _onTick() {
    if (_measuringGeneration == _generation) {
      _timeOutPendingQueries();
    } else {
      unawaited(_measure(_generation));
    }
  }

  Future<void> _measure(int generation) async {
    _measuringGeneration = generation;
    try {
      await _measureNow(generation);
    } finally {
      if (_measuringGeneration == generation) _measuringGeneration = null;
    }
  }

  Future<void> _measureNow(int generation) async {
    final (probe, idle) = await _idleTime(generation);
    // A measurement started before stop() must neither query nor touch the restarted run.
    if (generation != _generation) return;
    // Read the lock after a possibly slow idle query, so it matches the sample time.
    final measuredAt = _clock.now();
    final lockAnswer = await _ask(_lockProbe, _lockProbe.isLocked);
    if (generation != _generation) return;
    final (fullscreenProbe, fullscreen) = await _fullscreen(generation);
    if (generation != _generation) return;
    _fullscreenProbe = fullscreenProbe;
    _lockAvailable = lockAnswer != null;
    _idleProbe = probe;
    _samples.add(
      ActivitySample(
        state: (lockAnswer ?? false) ? ActivityState.locked : ActivityState.active,
        idleFor: idle ?? Duration.zero,
        at: measuredAt,
        fullscreenAppActive: fullscreen,
      ),
    );
  }

  /// Asks the current idle backend; if it fails, the first one in order that
  /// answers. Returns the answering probe (or null) and its idle time.
  Future<(IdleProbe?, Duration?)> _idleTime(int generation) async {
    final current = _idleProbe;
    if (current != null) {
      final idle = await _ask(current, current.idleTime);
      if (idle != null) return (current, idle);
    }
    for (final probe in _idleProbes) {
      if (identical(probe, current)) continue;
      if (generation != _generation) break;
      final idle = await _ask(probe, probe.idleTime);
      if (idle != null) return (probe, idle);
    }
    return (null, null);
  }

  /// Asks the fullscreen backends in order on every poll, so the extension takes
  /// over as soon as it is turned on. Without an answer, nothing is fullscreen.
  Future<(FullscreenProbe?, bool)> _fullscreen(int generation) async {
    for (final probe in _fullscreenProbes) {
      if (generation != _generation) break;
      final fullscreen = await _ask(probe, probe.isFullscreen);
      if (fullscreen != null) return (probe, fullscreen);
    }
    return (null, false);
  }

  /// Runs a query of [backend]; throwing, timing out or a still unanswered
  /// earlier query counts as unavailable.
  Future<T?> _ask<T>(Object backend, Future<T?> Function() query) {
    if (!_busy.add(backend)) return Future.value();
    final completer = Completer<T?>();
    _pendingQueries.add(completer);
    unawaited(() async {
      try {
        final value = await query();
        if (!completer.isCompleted) completer.complete(value);
      } on Object {
        if (!completer.isCompleted) completer.complete(null);
      } finally {
        _busy.remove(backend);
      }
    }());
    return completer.future.whenComplete(() => _pendingQueries.remove(completer));
  }

  void _timeOutPendingQueries() {
    for (final c in List.of(_pendingQueries)) {
      if (!c.isCompleted) c.complete(null);
    }
  }
}
