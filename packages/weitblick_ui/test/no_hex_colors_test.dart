import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Hex color literals: `0xFFAABBCC`, `0xAABBCC` or CSS style `#AABBCC`.
final hexColor = RegExp(r'0x[0-9A-Fa-f]{6,8}\b|#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?\b');

const generatedFile = 'lib/src/tokens.g.dart';

void main() {
  test('no hex color values outside the generated tokens', () {
    final offenders = <String>[];
    for (final dir in ['lib', 'example/lib']) {
      final root = Directory(dir);
      if (!root.existsSync()) continue;
      for (final file in root.listSync(recursive: true).whereType<File>()) {
        final path = file.path.replaceAll(r'\', '/');
        if (!path.endsWith('.dart') || path == generatedFile) continue;
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (hexColor.hasMatch(lines[i])) offenders.add('$path:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
    expect(offenders, isEmpty, reason: 'Use the generated tokens instead of hex values.');
  });

  test('the generated file really contains the hex values', () {
    expect(hexColor.hasMatch(File(generatedFile).readAsStringSync()), isTrue);
  });
}
