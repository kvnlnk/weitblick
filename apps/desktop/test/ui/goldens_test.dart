import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/ui/break_card.dart';
import 'package:weitblick_desktop/src/ui/fit_content.dart';
import 'package:weitblick_desktop/src/ui/settings_page.dart';
import 'package:weitblick_desktop/src/ui/welcome_page.dart';
import 'package:weitblick_desktop/src/ui/window_sizes.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import '../helpers/host.dart';
import '../helpers/samples.dart';

// Linux renderings of the desktop screens (target platform Linux) with the bundled fonts, at 1x and
// at window size: `goldens/<screen>_<theme>.png`. Regenerate with
// `flutter test --update-goldens test/ui/goldens_test.dart`.
void main() {
  // The windows render as on Linux (no soft shadow, desktop scroll behavior).
  void linuxTest(String description, WidgetTesterCallback body) =>
      testWidgets(description, body, variant: TargetPlatformVariant.only(TargetPlatform.linux));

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

  /// A popover or card golden at the window size its content asks for.
  Future<void> fitted(
    WidgetTester tester,
    String name,
    Widget child, {
    required Brightness brightness,
    required Alignment alignment,
  }) async {
    Size? size;
    Widget fit() => FitContent(alignment: alignment, onSize: (s) => size = s, child: child);
    useView(tester, const Size(1000, 1200));
    await tester.pumpWidget(host(fit(), brightness: brightness));
    await tester.pump();
    await golden(tester, name, fit(), size: size!, brightness: brightness, alignment: alignment);
  }

  for (final brightness in Brightness.values) {
    linuxTest('popover focus, ${brightness.name}', (tester) async {
      await fitted(
        tester,
        'popover_focus',
        samplePopover(EnginePhase.focusing, owl),
        brightness: brightness,
        alignment: Alignment.topRight,
      );
    });

    linuxTest('popover paused, ${brightness.name}', (tester) async {
      await fitted(
        tester,
        'popover_paused',
        samplePopover(EnginePhase.paused, owl),
        brightness: brightness,
        alignment: Alignment.topRight,
      );
    });

    linuxTest('popover break, ${brightness.name}', (tester) async {
      await fitted(
        tester,
        'popover_break',
        samplePopover(EnginePhase.inBreak, owl),
        brightness: brightness,
        alignment: Alignment.topRight,
      );
    });

    linuxTest('card running, ${brightness.name}', (tester) async {
      await fitted(
        tester,
        'card_running',
        sampleCard(runningCard, owl),
        brightness: brightness,
        alignment: Alignment.bottomRight,
      );
    });

    linuxTest('card done, ${brightness.name}', (tester) async {
      await fitted(
        tester,
        'card_done',
        sampleCard(doneCard, owl),
        brightness: brightness,
        alignment: Alignment.bottomRight,
      );
    });

    linuxTest('welcome, ${brightness.name}', (tester) async {
      await golden(
        tester,
        'welcome',
        WelcomePage(
          settings: const WeitblickSettings(),
          onChanged: (_) {},
          onStart: () {},
          onTryBreak: () {},
          traySupported: true,
          owlAssets: owl,
        ),
        size: WindowSizes.of(WindowMode.welcome),
        brightness: brightness,
      );
    });

    linuxTest('settings, ${brightness.name}', (tester) async {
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
  linuxTest('settings, all sections', (tester) async {
    const size = Size(560, 1740);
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
  diagnostics: const ActivityDiagnostics(
    idleBackend: 'GNOME Mutter',
    lockBackend: 'logind',
    fullscreenBackend: 'x11',
  ),
  owlAssets: owl,
);
