import 'dart:convert';
import 'dart:io';

import 'package:weitblick_core/src/contracts/time.dart';
import 'package:weitblick_core/src/storage/json_file.dart';
import 'package:weitblick_core/src/storage/json_settings_repository.dart';
import 'package:weitblick_core/src/storage/json_stats_repository.dart';
import 'package:weitblick_core/src/system_time.dart';

/// All local Weitblick data in one directory: settings, statistics, export and
/// "delete all data".
final class WeitblickStorage {
  /// Creates the storage in the base directory (the app's support directory).
  new(this._baseDir, {StorageLog? log, Clock clock = const SystemClock()})
    : _clock = clock,
      settings = JsonSettingsRepository(_baseDir, log: log, clock: clock),
      stats = JsonStatsRepository(_baseDir, log: log, clock: clock);

  /// Version of the export format.
  static const exportVersion = 1;

  final Directory _baseDir;
  final Clock _clock;

  /// The settings, stored in `settings.json`.
  final JsonSettingsRepository settings;

  /// The statistics, one file per month in `stats/`.
  final JsonStatsRepository stats;

  /// All data as one JSON document, for the user to save.
  Future<String> exportAll() async => const JsonEncoder.withIndent('  ').convert({
    'app': 'weitblick',
    'exportVersion': exportVersion,
    'exportedAt': _clock.now().toUtc().toIso8601String(),
    'settings': await settings.export(),
    'stats': await stats.export(),
  });

  /// Deletes every setting and statistic; the settings fall back to the defaults.
  Future<void> deleteAll() async {
    await stats.clear();
    await settings.clear();
    for (final name in ['paused-until', 'paused-until.tmp']) {
      final file = File('${_baseDir.path}/$name');
      if (file.existsSync()) await file.delete();
    }
  }
}
