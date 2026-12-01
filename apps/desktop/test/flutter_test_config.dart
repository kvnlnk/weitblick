import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// Loads the fonts bundled in weitblick_ui before every test file, so goldens
/// show the real typefaces (same approach as weitblick_ui's tests).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await _loadBundledFonts();
  await testMain();
}

const _fontDir = '../../packages/weitblick_ui/assets/fonts';

/// Font files per family (mirrors packages/weitblick_ui/pubspec.yaml).
const Map<String, List<String>> _fontFiles = {
  WeitblickFonts.display: [
    'bricolage_grotesque/BricolageGrotesque-SemiBold.ttf',
    'bricolage_grotesque/BricolageGrotesque-Bold.ttf',
  ],
  WeitblickFonts.sans: [
    'atkinson_hyperlegible_next/AtkinsonHyperlegibleNext-Regular.ttf',
    'atkinson_hyperlegible_next/AtkinsonHyperlegibleNext-SemiBold.ttf',
  ],
  WeitblickFonts.mono: ['atkinson_hyperlegible_mono/AtkinsonHyperlegibleMono-Medium.ttf'],
};

Future<void> _loadBundledFonts() async {
  for (final MapEntry(key: family, value: files) in _fontFiles.entries) {
    final loader = FontLoader('packages/${WeitblickFonts.package}/$family');
    for (final path in files) {
      final bytes = File('$_fontDir/$path').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}
