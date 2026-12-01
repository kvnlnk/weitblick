@Timeout(Duration(minutes: 3))
library;

import 'dart:io';

import 'package:collection/collection.dart';
import 'package:test/test.dart';

/// Repository root, seen from this package.
final String _root = Directory('../..').absolute.path;

/// Runs `tool/gen_icons.dart` into [out].
Future<void> _generate(String out) async {
  final result = await Process.run(Platform.resolvedExecutable, [
    'run',
    'tool/gen_icons.dart',
    '--out',
    out,
  ], workingDirectory: _root);
  expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
}

/// All files below [dir], relative path to bytes.
Map<String, List<int>> _files(String dir) => {
  for (final f in Directory(dir).listSync(recursive: true).whereType<File>())
    f.path.substring(dir.length + 1).replaceAll(r'\', '/'): f.readAsBytesSync(),
};

void main() {
  late Directory temp;
  late Map<String, List<int>> first;

  setUpAll(() async {
    temp = await Directory.systemTemp.createTemp('weitblick_icons_');
    await _generate('${temp.path}/a');
    first = _files('${temp.path}/a');
  });
  tearDownAll(() => temp.delete(recursive: true));

  test('writes tray icons for every state, size and theme plus app icons', () {
    for (final theme in ['light', 'dark']) {
      for (final state in [for (var k = 0; k < 8; k++) 'focus-$k', 'break', 'paused']) {
        for (final size in [16, 24, 32]) {
          expect(first, contains('assets/icons/tray/$theme/weitblick-tray-$state-$size.png'));
        }
        expect(first, contains('assets/icons/tray/$theme/weitblick-tray-$state.ico'));
      }
    }
    expect(first, contains('assets/icons/app/windows/weitblick.ico'));
    expect(first, contains('assets/icons/app/linux/weitblick-512.png'));
    expect(first, contains('assets/icons/app/weitblick-app-icon-ios-1024.png'));
    expect(first, contains('assets/icons/app/weitblick-app-icon-android-foreground.png'));
    expect(first, contains('assets/icons/app/flutter_launcher_icons-mobile.yaml'));
    expect(first, contains('packages/weitblick_ui/assets/owl/weitblick-owl-sprites.png'));
  });

  test('is idempotent: a second run yields identical bytes', () async {
    await _generate('${temp.path}/b');
    final second = _files('${temp.path}/b');
    expect(second.keys, unorderedEquals(first.keys));
    for (final path in first.keys) {
      expect(const ListEquality<int>().equals(first[path], second[path]), isTrue, reason: path);
    }
  });

  test('the committed icons and owl assets are up to date', () {
    for (final MapEntry(key: path, value: bytes) in first.entries) {
      final committed = File('$_root/$path');
      expect(committed.existsSync(), isTrue, reason: '$path missing, run tool/gen_icons.dart');
      expect(
        const ListEquality<int>().equals(committed.readAsBytesSync(), bytes),
        isTrue,
        reason: '$path is stale, run tool/gen_icons.dart',
      );
    }
  });

  test('the owl assets in weitblick_ui are exact copies of design/mascot', () {
    for (final name in ['weitblick-owl-sprites.png', 'weitblick-owl-animations.json']) {
      expect(
        first['packages/weitblick_ui/assets/owl/$name'],
        File('$_root/design/mascot/$name').readAsBytesSync(),
      );
    }
  });
}
