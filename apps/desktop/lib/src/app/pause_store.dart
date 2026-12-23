import 'dart:io';

import 'package:flutter/foundation.dart';

/// Remembers "Bis morgen aus" across restarts of the app.
abstract interface class PauseStore {
  /// The stored end of the pause (local time), or `null` if there is none.
  Future<DateTime?> load();

  /// Stores the end of the pause; `null` removes it.
  Future<void> save(DateTime? until);
}

/// [PauseStore] backed by `paused-until` in the app's support directory.
///
/// The file holds local wall-clock time without an offset: the pause ends at
/// 04:00 wherever the user is, also after a time zone or daylight saving change.
final class FilePauseStore implements PauseStore {
  /// Creates the store in [baseDir].
  new(Directory baseDir) : _file = File('${baseDir.path}/paused-until');

  final File _file;

  // One write after another, so the last choice always wins.
  Future<void> _last = Future<void>.value();

  @override
  Future<DateTime?> load() async {
    await _last;
    try {
      if (!_file.existsSync()) return null;
      return DateTime.tryParse((await _file.readAsString()).trim())?.toLocal();
    } on Exception catch (error) {
      // Unreadable: reminders stay on.
      debugPrint('Could not read the Weitblick pause: $error');
      return null;
    }
  }

  @override
  Future<void> save(DateTime? until) {
    final result = _last.then((_) => _write(until));
    _last = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<void> _write(DateTime? until) async {
    if (until == null) {
      if (_file.existsSync()) await _file.delete();
      return;
    }
    await _file.parent.create(recursive: true);
    final temp = File('${_file.path}.tmp');
    await temp.writeAsString(until.toLocal().toIso8601String(), flush: true);
    await temp.rename(_file.path);
  }
}
