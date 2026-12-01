import 'dart:io';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// Repository root, seen from the package directory `flutter test` runs in.
final Directory repoRoot = Directory('../..').absolute;

Future<ProcessResult> runGenerator(List<String> args) =>
    Process.run('dart', ['run', 'tool/gen_tokens.dart', ...args], workingDirectory: repoRoot.path);

/// Each generator run compiles and formats, so give it some room.
const generatorTimeout = Timeout(Duration(minutes: 2));

void main() {
  group('generator', () {
    test('committed tokens.g.dart is up to date with design/tokens.json', () async {
      final result = await runGenerator(['--check']);
      expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
    }, timeout: generatorTimeout);

    test('is idempotent: two runs produce identical output', () async {
      final tmp = Directory.systemTemp.createTempSync('weitblick_gen_test_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final first = File('${tmp.path}/first.dart');
      final second = File('${tmp.path}/second.dart');

      final r1 = await runGenerator(['--out', first.path]);
      final r2 = await runGenerator(['--out', second.path]);

      expect(r1.exitCode, 0, reason: '${r1.stderr}');
      expect(r2.exitCode, 0, reason: '${r2.stderr}');
      expect(second.readAsStringSync(), first.readAsStringSync());
      expect(
        first.readAsStringSync(),
        File('${repoRoot.path}/packages/weitblick_ui/lib/src/tokens.g.dart').readAsStringSync(),
      );
    }, timeout: generatorTimeout);

    test('--check fails for an outdated file', () async {
      final tmp = Directory.systemTemp.createTempSync('weitblick_gen_test_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final stale = File('${tmp.path}/stale.dart')..writeAsStringSync('// stale\n');

      final result = await runGenerator(['--check', '--out', stale.path]);

      expect(result.exitCode, 1);
    }, timeout: generatorTimeout);
  });

  group('generated tokens', () {
    test('resolve the {pine} alias of focus-ring per theme', () {
      expect(WeitblickColors.light.focusRing, WeitblickColors.light.pine);
      expect(WeitblickColors.dark.focusRing, WeitblickColors.dark.pine);
      expect(WeitblickColors.light.pine, isNot(WeitblickColors.dark.pine));
    });

    test('spacing, radii and text styles follow the 4 px grid and the type scale', () {
      expect(WeitblickSpacing.space4, 16);
      expect(WeitblickRadii.md, 12);
      expect(WeitblickTextStyles.timer.fontSize, 72);
      expect(WeitblickTextStyles.label.fontWeight, FontWeight.w600);
      expect(WeitblickTextStyles.body.height! * WeitblickTextStyles.body.fontSize!, 24);
      expect(
        WeitblickTextStyles.display.fontFamily,
        'packages/weitblick_ui/${WeitblickFonts.display}',
      );
    });

    test('lerp interpolates between light and dark', () {
      const a = WeitblickColors.light;
      const b = WeitblickColors.dark;
      expect(a.lerp(b, 0), a);
      expect(a.lerp(b, 1).ink, b.ink);
      expect(a.lerp(null, 0.5), a);
      expect(a.copyWith(ink: b.ink).ink, b.ink);
    });
  });
}
