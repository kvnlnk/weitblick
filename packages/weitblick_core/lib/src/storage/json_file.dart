import 'dart:convert';
import 'dart:io';

import 'package:weitblick_core/src/contracts/time.dart';

/// Receives storage problems (corrupt files) for the app's log.
typedef StorageLog = void Function(String message);

/// Runs asynchronous operations one after another, in call order.
///
/// Each repository uses one queue, so read-modify-write cycles never overlap
/// within a process. (Separate processes or isolates must not share a
/// directory; on Android only the foreground service writes.)
final class SerialQueue {
  Future<void> _last = Future<void>.value();

  /// Runs [operation] after all previously queued operations have finished.
  Future<T> run<T>(Future<T> Function() operation) {
    final result = _last.then((_) => operation());
    _last = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }
}

/// Writes [json] to [file] atomically: into a temporary sibling first, then
/// renamed over the target, so a crash never leaves a half-written file.
Future<void> writeJsonAtomically(File file, Map<String, Object?> json) async {
  await file.parent.create(recursive: true);
  final temp = File('${file.path}.tmp');
  await temp.writeAsString(const JsonEncoder.withIndent('  ').convert(json), flush: true);
  await temp.rename(file.path);
}

/// Reads a JSON file that carries a `schemaVersion` and decodes it.
///
/// Returns `null` if the file does not exist. A file that cannot be read, has
/// an unknown version or fails [decode] is moved to a `<name>.corrupt-<millis>`
/// backup, reported to [log], and `null` is returned.
Future<T?> readVersionedJson<T>(
  File file, {
  required int currentVersion,
  required T Function(Map<String, Object?> json) decode,
  required Clock clock,
  StorageLog? log,
}) async {
  if (!file.existsSync()) return null;
  try {
    final json = jsonDecode(await file.readAsString());
    if (json is! Map<String, Object?>) throw const FormatException('not a JSON object');
    final version = json['schemaVersion'];
    // Once a schema version 2 exists, older files are migrated here before decoding.
    if (version != currentVersion) throw FormatException('unknown schemaVersion $version');
    return decode(json);
  } on Object catch (error) {
    final backup = File('${file.path}.corrupt-${clock.now().millisecondsSinceEpoch}');
    try {
      await file.rename(backup.path);
      log?.call('Could not read ${file.path} ($error); moved it to ${backup.path}.');
    } on FileSystemException catch (renameError) {
      log?.call('Could not read ${file.path} ($error) and could not back it up ($renameError).');
    }
    return null;
  }
}
