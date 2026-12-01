import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/ui/break_card.dart';
import 'package:weitblick_desktop/src/ui/settings_page.dart';
import 'package:weitblick_desktop/src/ui/window_sizes.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import '../helpers/host.dart';
import '../helpers/samples.dart';

// Linux renderings of the desktop screens with the bundled fonts, at 1x and
// at window size: `goldens/<screen>_<theme>.png`. Regenerate with
// `flutter test --update-goldens test/ui/goldens_test.dart`.
void main() {
  late OwlAssets owl;
  setUpAll(() async => owl = await loadOwlAssetsForTest());

  Future<void> golden(
    WidgetTester tester,
    String name,
    Widget child, {
    required Size size,
    required Brightness brightness,
    Alignment alignment = Alignment.topLeft,
  }) async {
    useView(tester, size);
    await tester.pumpWidget(
      host(
        backdrop(
          Align(alignment: alignment, child: child),
          brightness: brightness,
        ),
        brightness: brightness,
        alignment: alignment,
      ),
    );
    await tester.pump();
    await tester.pump(BreakCard.entrance);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../goldens/${name}_${brightness.name}.png'),
    );
  }

  for (final brightness in Brightness.values) {
    testWidgets('popover focus, ${brightness.name}', (tester) async {
      await golden(
        tester,
        'popover_focus',
        samplePopover(EnginePhase.focusing, owl),
        size: WindowSizes.popover,
        brightness: brightness,
      );
    });

    testWidgets('popover paused, ${brightness.name}', (tester) async {
      await golden(
        tester,
        'popover_paused',
        samplePopover(EnginePhase.paused, owl),
        size: WindowSizes.popover,
        brightness: brightness,
      );
    });

    testWidgets('popover break, ${brightness.name}', (tester) async {
      await golden(
        tester,
        'popover_break',
        samplePopover(EnginePhase.inBreak, owl),
        size: WindowSizes.popover,
        brightness: brightness,
      );
    });

    testWidgets('card running, ${brightness.name}', (tester) async {
      await golden(
        tester,
        'card_running',
        sampleCard(runningCard, owl),
        size: WindowSizes.card,
        brightness: brightness,
        alignment: Alignment.bottomRight,
      );
    });

    testWidgets('card done, ${brightness.name}', (tester) async {
      await golden(
        tester,
        'card_done',
        sampleCard(doneCard, owl),
        size: WindowSizes.card,
        brightness: brightness,
        alignment: Alignment.bottomRight,
      );
    });

    testWidgets('settings, ${brightness.name}', (tester) async {
      await golden(
        tester,
        'settings',
        _settings(owl),
        size: WindowSizes.settings,
        brightness: brightness,
      );
    });
  }

  // Every section at once, taller than the real window, for the review.
  testWidgets('settings, all sections', (tester) async {
    const size = Size(560, 1640);
    await golden(
      tester,
      'settings_all',
      SizedBox.fromSize(size: size, child: _settings(owl)),
      size: size,
      brightness: Brightness.light,
    );
  });
}

Widget _settings(OwlAssets owl) => SettingsPage(
  settings: const WeitblickSettings(quietHours: [SettingsPage.defaultQuietHours]),
  onChanged: (_) {},
  version: '0.1.0',
  diagnostics: const ActivityDiagnostics(idleBackend: 'GNOME Mutter', lockBackend: 'logind'),
  owlAssets: owl,
);
