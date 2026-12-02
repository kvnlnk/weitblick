import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import 'contrast_test.dart' show contrast;
import 'helpers.dart';

void main() {
  for (final brightness in Brightness.values) {
    final colors = brightness == Brightness.light ? WeitblickColors.light : WeitblickColors.dark;

    group('weitblickTheme(${brightness.name})', () {
      final theme = weitblickTheme(brightness);

      test('is Material 3 with the token colors', () {
        expect(theme.useMaterial3, isTrue);
        expect(theme.brightness, brightness);
        expect(theme.extension<WeitblickColors>(), colors);
        expect(theme.colorScheme.primary, colors.pine);
        expect(theme.colorScheme.onPrimary, colors.onPine);
        expect(theme.colorScheme.surface, colors.surface);
        expect(theme.colorScheme.onSurface, colors.ink);
        expect(theme.colorScheme.error, colors.danger);
        expect(theme.scaffoldBackgroundColor, colors.surface);
      });

      test('keeps horizon out of the general color scheme', () {
        final scheme = theme.colorScheme;
        final all = [
          scheme.primary,
          scheme.secondary,
          scheme.tertiary,
          scheme.primaryContainer,
          scheme.secondaryContainer,
          scheme.tertiaryContainer,
          scheme.surface,
        ];
        expect(all, isNot(contains(colors.horizon)));
        expect(all, isNot(contains(colors.horizonSoft)));
      });

      test('an off switch keeps a 3:1 outline and thumb (WCAG 1.4.11)', () {
        final sw = theme.switchTheme;
        const off = <WidgetState>{};
        final outline = sw.trackOutlineColor!.resolve(off)!;
        final track = sw.trackColor!.resolve(off)!;
        final thumb = sw.thumbColor!.resolve(off)!;
        expect(contrast(outline, colors.surfaceRaised), greaterThanOrEqualTo(3));
        expect(contrast(thumb, track), greaterThanOrEqualTo(3));
      });

      test('sliders show no stop dots', () {
        expect(theme.sliderTheme.tickMarkShape, SliderTickMarkShape.noTickMark);
        expect(theme.sliderTheme.inactiveTrackColor, colors.pineSoft, reason: 'visible track');
      });

      testWidgets('a slider track is flush with its row and 44 px tall', (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Material(
              child: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(width: 300, child: Slider(value: 0.5, onChanged: (_) {})),
              ),
            ),
          ),
        );
        final size = tester.getSize(find.byType(Slider));
        expect(size.height, greaterThanOrEqualTo(minTouchTarget));
        expect(theme.sliderTheme.padding!.horizontal, 0);
      });

      test('uses the bundled fonts', () {
        String? family(TextStyle? s) => s?.fontFamily;
        expect(family(theme.textTheme.displayLarge), 'packages/weitblick_ui/Bricolage Grotesque');
        expect(
          family(theme.textTheme.bodyLarge),
          'packages/weitblick_ui/Atkinson Hyperlegible Next',
        );
        expect(theme.textTheme.bodyLarge!.color, colors.ink);
        expect(theme.textTheme.bodySmall!.color, colors.inkMuted);
      });
    });

    for (final platform in [TargetPlatform.linux, TargetPlatform.windows, TargetPlatform.android]) {
      testWidgets('buttons are at least 44 px tall (${brightness.name}, ${platform.name})', (
        tester,
      ) async {
        debugDefaultTargetPlatformOverride = platform;
        await tester.pumpWidget(
          themed(
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton(onPressed: () {}, child: const Text('Pause jetzt starten')),
                OutlinedButton(onPressed: () {}, child: const Text('Erinnerungen 1 Stunde aus')),
                TextButton(onPressed: () {}, child: const Text('Überspringen')),
              ],
            ),
            brightness: brightness,
          ),
        );
        for (final type in [FilledButton, OutlinedButton, TextButton]) {
          final box = find.descendant(of: find.byType(type), matching: find.byType(Material));
          expect(tester.getSize(box.first).height, greaterThanOrEqualTo(44), reason: '$type');
        }
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('button colors follow the brand (${brightness.name})', (tester) async {
      await tester.pumpWidget(
        themed(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(onPressed: () {}, child: const Text('A')),
              OutlinedButton(onPressed: () {}, child: const Text('B')),
              TextButton(onPressed: () {}, child: const Text('C')),
            ],
          ),
          brightness: brightness,
        ),
      );
      Material material(Type t) => tester.widget<Material>(
        find.descendant(of: find.byType(t), matching: find.byType(Material)).first,
      );
      expect(material(FilledButton).color, colors.pine);
      expect(material(FilledButton).textStyle!.color, colors.onPine);
      final outlined = material(OutlinedButton).shape! as RoundedRectangleBorder;
      expect(outlined.side.color, colors.line);
      expect(material(TextButton).textStyle!.color, colors.inkMuted);
    });

    testWidgets('context.weitblickColors reads the extension (${brightness.name})', (tester) async {
      late WeitblickColors read;
      await tester.pumpWidget(
        themed(
          Builder(
            builder: (context) {
              read = context.weitblickColors;
              return const SizedBox();
            },
          ),
          brightness: brightness,
        ),
      );
      expect(read, colors);
    });
  }

  testWidgets('registers the OFL license of every bundled font', (tester) async {
    registerWeitblickFontLicenses();
    final entries = await tester.runAsync(() => LicenseRegistry.licenses.toList());
    final packages = entries!.expand((e) => e.packages).toSet();
    expect(packages, containsAll(bundledFontLicenseFolders.keys));
    final ofl = entries.where((e) => e.packages.first == WeitblickFonts.sans).first;
    expect(ofl.paragraphs.map((p) => p.text).join(' '), contains('SIL Open Font License'));
  });
}
