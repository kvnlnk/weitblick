import 'dart:io';

import 'package:weitblick_core/src/contracts/engine.dart';
import 'package:weitblick_core/src/contracts/stats.dart';
import 'package:weitblick_core/src/contracts/time.dart';
import 'package:weitblick_core/src/storage/json_file.dart';
import 'package:weitblick_core/src/system_time.dart';

/// [StatsRepository] backed by one JSON file per month (`stats/2026-12.json`).
///
/// Days and months follow local time; instants are stored in UTC, so daylight
/// saving changes do not shift them.
final class JsonStatsRepository implements StatsRepository {
  /// Creates the repository. The apps pass their support directory as [baseDir].
  /// Unreadable month files are backed up and reported to [_log].
  new(Directory baseDir, {this._log, this._clock = const SystemClock()})
    : _dir = Directory('${baseDir.path}/stats');

  /// Current version of the month file format.
  static const schemaVersion = 1;

  final Directory _dir;
  final StorageLog? _log;
  final Clock _clock;
  final _queue = SerialQueue();

  @override
  Future<void> addBreak(BreakRecord r) => _queue.run(() async {
    final month = await _read(r.at);
    month.breaks.add(r);
    await _write(r.at, month);
  });

  @override
  Future<void> addActiveTime(DateTime at, Duration d) => _queue.run(() async {
    final month = await _read(at);
    final key = _dayKey(at);
    month.activeMs[key] = (month.activeMs[key] ?? 0) + d.inMilliseconds;
    await _write(at, month);
  });

  @override
  Future<List<DayStats>> range(DateTime fromDay, DateTime toDay) =>
      _queue.run(() => _range(fromDay, toDay));

  Future<List<DayStats>> _range(DateTime fromDay, DateTime toDay) async {
    final from = DateTime(fromDay.year, fromDay.month, fromDay.day);
    final to = DateTime(toDay.year, toDay.month, toDay.day);
    final months = <String, _Month>{};
    final result = <DayStats>[];
    // Calendar days via the constructor, so daylight saving changes do not matter.
    for (var i = 0; ; i++) {
      final day = DateTime(from.year, from.month, from.day + i);
      if (day.isAfter(to)) break;
      final month = months[_monthKey(day)] ??= await _read(day);
      final key = _dayKey(day);
      final breaks = month.breaks.where((b) => _dayKey(b.at) == key);
      int count(BreakOutcome o) => breaks.where((b) => b.outcome == o).length;
      result.add(
        DayStats(
          day: day,
          done: count(BreakOutcome.done),
          skipped: count(BreakOutcome.skipped),
          snoozed: count(BreakOutcome.snoozed),
          activeScreenTime: Duration(milliseconds: month.activeMs[key] ?? 0),
        ),
      );
    }
    return result;
  }

  /// Every month (`2026-12`) with its breaks and screen time, for the data export.
  Future<Map<String, Object?>> export() => _queue.run(() async {
    if (!_dir.existsSync()) return <String, Object?>{};
    final files =
        _dir
            .listSync()
            .whereType<File>()
            .where((f) => RegExp(r'^\d{4}-\d{2}\.json$').hasMatch(f.uri.pathSegments.last))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    return {
      for (final f in files)
        f.uri.pathSegments.last.replaceAll('.json', ''): (await _readFile(f)).encode(),
    };
  });

  /// Completes once every operation requested so far has finished, e.g. before
  /// the process exits. Never fails; a failed write reports to its own caller.
  Future<void> drain() => _queue.run(() async {});

  /// Deletes all statistics, including backups of corrupt files.
  Future<void> clear() => _queue.run(() async {
    if (_dir.existsSync()) await _dir.delete(recursive: true);
  });

  File _fileFor(DateTime t) => File('${_dir.path}/${_monthKey(t)}.json');

  Future<_Month> _read(DateTime t) => _readFile(_fileFor(t));

  Future<_Month> _readFile(File file) async =>
      await readVersionedJson(
        file,
        currentVersion: schemaVersion,
        decode: _Month.decode,
        clock: _clock,
        log: _log,
      ) ??
      _Month();

  Future<void> _write(DateTime t, _Month month) =>
      writeJsonAtomically(_fileFor(t), {'schemaVersion': schemaVersion, ...month.encode()});

  static String _monthKey(DateTime t) {
    final local = t.toLocal();
    return '${local.year}-${_two(local.month)}';
  }

  static String _dayKey(DateTime t) {
    final local = t.toLocal();
    return '${local.year}-${_two(local.month)}-${_two(local.day)}';
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}

/// Contents of one month file.
final class _Month {
  new({List<BreakRecord>? breaks, Map<String, int>? activeMs})
    : breaks = breaks ?? [],
      activeMs = activeMs ?? {};

  factory decode(Map<String, Object?> json) {
    final breaks = json['breaks']! as List<Object?>;
    final active = json['activeMs']! as Map<String, Object?>;
    return _Month(
      breaks: [
        for (final b in breaks.cast<Map<String, Object?>>())
          BreakRecord(
            at: DateTime.parse(b['at']! as String).toLocal(),
            outcome: BreakOutcome.values.byName(b['outcome']! as String),
            animation: b['animation']! as String,
            deviceId: b['deviceId']! as String,
          ),
      ],
      activeMs: {for (final e in active.entries) e.key: e.value! as int},
    );
  }

  final List<BreakRecord> breaks;

  /// Active screen time per local day (`2026-12-01`) in milliseconds.
  final Map<String, int> activeMs;

  Map<String, Object?> encode() => {
    'breaks': [
      for (final b in breaks)
        {
          'at': b.at.toUtc().toIso8601String(),
          'outcome': b.outcome.name,
          'animation': b.animation,
          'deviceId': b.deviceId,
        },
    ],
    'activeMs': activeMs,
  };
}
