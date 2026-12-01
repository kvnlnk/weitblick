import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop_platform/src/dbus_probes.dart';
import 'package:weitblick_desktop_platform/src/probes.dart';
import 'package:weitblick_desktop_platform/src/x11_idle_probe.dart';

/// Which backends a [LinuxActivitySource] currently uses (for "About").
final class ActivityDiagnostics {
  /// Creates diagnostics.
  const new({required this.idleBackend, required this.lockBackend});

  /// Name of the idle backend in use, or `null` if none answers (the user then
  /// always counts as active).
  final String? idleBackend;

  /// Name of the lock backend, or `null` if it does not answer.
  final String? lockBackend;
}

/// [ActivitySource] for Linux desktops, polling idle and lock probes.
final class LinuxActivitySource implements ActivitySource {
  /// Creates the source. [_idleProbes] are tried in order; the first one that
  /// answers is used.
  new({
    required this._idleProbes,
    required this._lockProbe,
    required this._clock,
    required this._ticker,
    this.pollInterval = const Duration(seconds: 5),
  });

  /// The source for the running Linux session: GNOME Mutter, then the
  /// freedesktop screen saver (KDE), then X11 (only in an X11 session); lock
  /// state from logind. Call [close] when done.
  factory forSession({Map<String, String>? environment}) {
    final env = environment ?? Platform.environment;
    final session = DBusClient.session();
    final system = DBusClient.system();
    return LinuxActivitySource(
      idleProbes: [
        MutterIdleProbe(session),
        ScreenSaverIdleProbe(session),
        if (isX11Session(env)) X11IdleProbe(),
      ],
      lockProbe: LogindLockProbe(system),
      clock: const SystemClock(),
      ticker: const TimerTicker(),
    ).._clients = [session, system];
  }

  /// Whether [env] describes an X11 session (not Wayland), where X11 idle
  /// times reflect all input.
  static bool isX11Session(Map<String, String> env) =>
      env['XDG_SESSION_TYPE'] == 'x11' ||
      (env['XDG_SESSION_TYPE'] == null && env['WAYLAND_DISPLAY'] == null && env['DISPLAY'] != null);

  /// Time between two polls.
  final Duration pollInterval;

  List<DBusClient> _clients = const [];

  /// Stops polling and closes the D-Bus connections of [LinuxActivitySource.forSession].
  Future<void> close() async {
    await stop();
    for (final c in _clients) {
      await c.close();
    }
  }

  final List<IdleProbe> _idleProbes;
  final LockProbe _lockProbe;
  final Clock _clock;
  final Ticker _ticker;
  final _samples = StreamController<ActivitySample>.broadcast();
  TickerSubscription? _poll;
  IdleProbe? _idleProbe;
  bool _lockAvailable = false;
  bool _measuring = false;

  /// The backends in use; meaningful after the first sample.
  ActivityDiagnostics diagnostics() => ActivityDiagnostics(
    idleBackend: _idleProbe?.name,
    lockBackend: _lockAvailable ? _lockProbe.name : null,
  );

  @override
  Stream<ActivitySample> get samples => _samples.stream;

  @override
  Future<void> start() async {
    if (_poll != null) return;
    _poll = _ticker.periodic(pollInterval, () => unawaited(_measure()));
    await _measure();
  }

  @override
  Future<void> stop() async {
    _poll?.cancel();
    _poll = null;
  }

  /// Skips a poll while the previous one still waits for a slow backend.
  Future<void> _measure() async {
    if (_measuring) return;
    _measuring = true;
    try {
      await _measureNow();
    } finally {
      _measuring = false;
    }
  }

  Future<void> _measureNow() async {
    final lockAnswer = await _ask(_lockProbe.isLocked);
    _lockAvailable = lockAnswer != null;
    final locked = lockAnswer ?? false;
    final idle = await _idleTime() ?? Duration.zero;
    if (_poll == null) return;
    _samples.add(
      ActivitySample(
        state: locked ? ActivityState.locked : ActivityState.active,
        idleFor: idle,
        at: _clock.now(),
      ),
    );
  }

  /// Asks the current idle backend; if it fails, picks the first one in order
  /// that answers.
  Future<Duration?> _idleTime() async {
    final current = _idleProbe;
    if (current != null) {
      final idle = await _ask(current.idleTime);
      if (idle != null) return idle;
      _idleProbe = null;
    }
    for (final probe in _idleProbes) {
      if (identical(probe, current)) continue;
      final idle = await _ask(probe.idleTime);
      if (idle != null) {
        _idleProbe = probe;
        return idle;
      }
    }
    return null;
  }

  /// A backend that throws counts as unavailable.
  static Future<T?> _ask<T>(Future<T?> Function() query) async {
    try {
      return await query();
    } on Object {
      return null;
    }
  }
}
