import 'dart:io';

import 'package:test/test.dart';

void main() {
  test('owl code is pure Dart (no Flutter imports)', () {
    final files = Directory('lib/src/owl').listSync(recursive: true).whereType<File>();
    expect(files, isNotEmpty);
    for (final f in files) {
      expect(f.readAsStringSync(), isNot(contains('package:flutter')), reason: f.path);
    }
  });
}
