import 'dart:async';
import 'dart:io';

import 'package:weitblick_core/src/contracts/settings.dart';
import 'package:weitblick_core/src/contracts/time.dart';
import 'package:weitblick_core/src/storage/json_file.dart';
import 'package:weitblick_core/src/storage/settings_codec.dart';
import 'package:weitblick_core/src/system_time.dart';

/// [SettingsRepository] backed by `settings.json` in a base directory.
final class JsonSettingsRepository implements SettingsRepository {
  /// Creates the repository. The apps pass their support directory as [baseDir].
  /// Unreadable files are backed up and reported to [_log].
  new(Directory baseDir, {this._log, this._clock = const SystemClock()})
    : _file = File('${baseDir.path}/settings.json');

  /// Current version of the file format.
  static const schemaVersion = 1;

  final File _file;
  final StorageLog? _log;
  final Clock _clock;
  final _queue = SerialQueue();
  final _changes = StreamController<WeitblickSettings>.broadcast();

  @override
  Future<WeitblickSettings> load() => _queue.run(() async {
    final settings = await readVersionedJson(
      _file,
      currentVersion: schemaVersion,
      decode: (json) => SettingsCodec.decode(json['settings']! as Map<String, Object?>),
      clock: _clock,
      log: _log,
    );
    if (settings != null) return settings;
    // Earlier releases only wrote settings when a preference changed. A
    // statistics directory survives an upgrade, but not a full data reset.
    final previousInstall = Directory('${_file.parent.path}/stats').existsSync();
    return WeitblickSettings(onboardingCompleted: previousInstall);
  });

  @override
  Future<void> save(WeitblickSettings s) => _queue.run(() async {
    await writeJsonAtomically(_file, {
      'schemaVersion': schemaVersion,
      'settings': SettingsCodec.encode(s),
    });
    _changes.add(s);
  });

  @override
  Stream<WeitblickSettings> watch() => _changes.stream;

  /// The current settings as JSON, for the data export.
  Future<Map<String, Object?>> export() async => SettingsCodec.encode(await load());

  /// Deletes `settings.json` and its backups, then reports the defaults via [watch].
  Future<void> clear() => _queue.run(() async {
    final dir = _file.parent;
    if (dir.existsSync()) {
      for (final f in dir.listSync().whereType<File>()) {
        if (f.uri.pathSegments.last.startsWith('settings.json')) await f.delete();
      }
    }
    _changes.add(const WeitblickSettings());
  });
}
