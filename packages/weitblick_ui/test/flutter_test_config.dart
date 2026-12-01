import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// Loads the bundled fonts before every test file so goldens show the real typefaces.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await loadBundledFonts();
  await testMain();
}

/// Font files per family, relative to the package root (mirrors pubspec.yaml).
const Map<String, List<String>> bundledFontFiles = {
  WeitblickFonts.display: [
    'assets/fonts/bricolage_grotesque/BricolageGrotesque-SemiBold.ttf',
    'assets/fonts/bricolage_grotesque/BricolageGrotesque-Bold.ttf',
  ],
  WeitblickFonts.sans: [
    'assets/fonts/atkinson_hyperlegible_next/AtkinsonHyperlegibleNext-Regular.ttf',
    'assets/fonts/atkinson_hyperlegible_next/AtkinsonHyperlegibleNext-SemiBold.ttf',
  ],
  WeitblickFonts.mono: [
    'assets/fonts/atkinson_hyperlegible_mono/AtkinsonHyperlegibleMono-Medium.ttf',
  ],
};

/// Registers the bundled fonts under the package-prefixed names `TextStyle.package` uses.
Future<void> loadBundledFonts() async {
  for (final MapEntry(key: family, value: files) in bundledFontFiles.entries) {
    final loader = FontLoader('packages/${WeitblickFonts.package}/$family');
    for (final path in files) {
      final bytes = File(path).readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}
