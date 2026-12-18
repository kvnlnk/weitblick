import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';
import 'package:weitblick_desktop/src/ui/language_picker.dart';
import 'package:weitblick_desktop/src/ui/settings_page.dart';
import 'package:weitblick_desktop/src/ui/welcome_page.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import '../helpers/host.dart';

void main() {
  late OwlAssets owl;
  setUpAll(() async => owl = await loadOwlAssetsForTest());

  late List<WeitblickSettings> saved;
  late int starts;
  late int tries;
  setUp(() {
    saved = [];
    starts = 0;
    tries = 0;
  });

  /// Pumps the page at the window size and returns its texts.
  Future<AppLocalizations> pumpWelcome(
    WidgetTester tester, {
    WeitblickSettings settings = const WeitblickSettings(),
    bool traySupported = true,
    bool saving = false,
    double textScale = 1,
    Brightness brightness = Brightness.light,
  }) async {
    useView(tester, SettingsPage.windowSize);
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => WelcomePage(
            settings: saved.lastOrNull ?? settings,
            onChanged: (s) => setState(() => saved.add(s)),
            onStart: () => starts++,
            onTryBreak: () => tries++,
            traySupported: traySupported,
            saving: saving,
            owlAssets: owl,
          ),
        ),
        textScale: textScale,
        brightness: brightness,
      ),
    );
    return AppLocalizations.of(tester.element(find.byType(WelcomePage)));
  }

  testWidgets('greets with the owl, a title and what Weitblick does', (tester) async {
    final l10n = await pumpWelcome(tester);
    expect(find.bySemanticsLabel(l10n.owlLabel), findsOneWidget);
    expect(find.text(l10n.welcomeBody), findsOneWidget);
    expect(tester.getSemantics(find.text(l10n.welcomeTitle)), isSemantics(isHeader: true));
  });

  testWidgets('says where to find Weitblick, with and without a tray', (tester) async {
    final l10n = await pumpWelcome(tester);
    expect(find.text(l10n.welcomeTray), findsOneWidget);
    expect(find.text(l10n.welcomeNoTray), findsNothing);

    await pumpWelcome(tester, traySupported: false);
    expect(find.text(l10n.welcomeTray), findsNothing);
    expect(find.text(l10n.welcomeNoTray), findsOneWidget);
  });

  testWidgets('keyboard navigation skips the choices while saving', (tester) async {
    Future<void> activateChoices() async {
      for (var i = 0; i < 5; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pump();
      }
    }

    await pumpWelcome(tester, saving: true);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    await activateChoices();
    expect(saved, isEmpty);

    await pumpWelcome(tester);
    await activateChoices();
    expect(saved, isNotEmpty);
  });

  testWidgets('language and autostart update the draft and keep the other settings', (
    tester,
  ) async {
    const settings = WeitblickSettings(sound: false);
    final l10n = await pumpWelcome(tester, settings: settings);

    await tester.tap(find.text(l10n.languageEnglish));
    await tester.pump();
    expect(saved.last, settings.copyWith(language: LanguagePreference.en));
    expect(tester.widget<LanguagePicker>(find.byType(LanguagePicker)).value, LanguagePreference.en);

    await tester.tap(find.text(l10n.settingAutostart));
    await tester.pump();
    expect(saved.last, settings.copyWith(language: LanguagePreference.en, launchAtStartup: false));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    expect((starts, tries), (0, 0));
  });

  testWidgets('"get started" is the primary action, "try a break" the secondary', (tester) async {
    final l10n = await pumpWelcome(tester);

    await tester.tap(find.widgetWithText(OutlinedButton, l10n.welcomeTry));
    expect((starts, tries), (0, 1));
    await tester.tap(find.widgetWithText(FilledButton, l10n.welcomeStart));
    expect((starts, tries), (1, 1));
    expect(saved, isEmpty, reason: 'the parent records the finished welcome');
  });

  testWidgets('fits the window without scrolling', (tester) async {
    for (final tray in [true, false]) {
      await pumpWelcome(tester, traySupported: tray);
      final position = tester.state<ScrollableState>(find.byType(Scrollable)).position;
      expect(position.maxScrollExtent, 0, reason: 'tray: $tray');
    }
  });

  testWidgets('with large text every action can still be reached', (tester) async {
    final l10n = await pumpWelcome(tester, textScale: 2);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text(l10n.welcomeTry));
    await tester.tap(find.text(l10n.welcomeTry));
    await tester.ensureVisible(find.text(l10n.welcomeStart));
    await tester.tap(find.text(l10n.welcomeStart));
    expect((starts, tries), (1, 1));
  });

  for (final brightness in Brightness.values) {
    // No textContrastGuideline: it samples pixels and mistakes the antialiasing
    // of small text for its color. `weitblick_ui` tests the token pairs instead.
    testWidgets('meets the tap target guidelines, ${brightness.name}', (tester) async {
      await pumpWelcome(tester, brightness: brightness);
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    });
  }

  testWidgets('keeps amber for the break', (tester) async {
    await pumpWelcome(tester);
    final colors = tester.element(find.byType(WelcomePage)).weitblickColors;
    final boxes = tester.widgetList<DecoratedBox>(find.byType(DecoratedBox));
    final fills = boxes.map((b) => b.decoration).whereType<BoxDecoration>().map((d) => d.color);
    expect(fills, contains(colors.sky));
    expect(fills, isNot(contains(colors.horizon)));
    expect(fills, isNot(contains(colors.horizonSoft)));
  });
}
