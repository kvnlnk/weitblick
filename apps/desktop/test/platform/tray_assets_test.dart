import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/tray_view.dart';

// assets/tray/ holds copies of the generated icons in assets/icons/tray/
// (Flutter cannot bundle files from outside the package). Refresh them with
//   cp ../../assets/icons/tray/light/*.png assets/tray/light/
//   cp ../../assets/icons/tray/dark/*.png assets/tray/dark/
void main() {
  const source = '../../assets/icons/tray';
  const copy = 'assets/tray';

  for (final set in ['light', 'dark']) {
    test('$set tray icons equal assets/icons/tray', () {
      final originals = Directory('$source/$set')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.png'))
          .map((f) => f.uri.pathSegments.last)
          .toSet();
      final copies = Directory('$copy/$set')
          .listSync()
          .whereType<File>()
          .map((f) => f.uri.pathSegments.last)
          .toSet();
      expect(copies, originals);
      for (final name in originals) {
        expect(
          File('$copy/$set/$name').readAsBytesSync(),
          File('$source/$set/$name').readAsBytesSync(),
          reason: name,
        );
      }
    });

    test('$set set has every icon the app uses', () {
      final names = [
        for (var step = 0; step < trayRingSteps; step++) 'focus-$step',
        'break',
        'paused',
      ];
      for (final name in names) {
        for (final size in TrayView.iconSizes) {
          final file = File('$copy/$set/weitblick-tray-$name-$size.png');
          expect(file.existsSync(), isTrue, reason: file.path);
        }
      }
    });
  }
}
