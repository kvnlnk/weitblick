import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';
import 'package:weitblick_desktop/src/ui/language_picker.dart';
import 'package:weitblick_desktop/src/ui/settings_page.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import '../helpers/host.dart';

void main() {
  late OwlAssets owl;
  setUpAll(() async => owl = await loadOwlAssetsForTest());

  /// Pumps the page in a tall view (everything visible) and returns the saves.
  Future<List<WeitblickSettings>> pumpSettings(
    WidgetTester tester, [
    WeitblickSettings settings = const WeitblickSettings(),
  ]) async {
    useView(tester, const Size(560, 1800));
    final saved = <WeitblickSettings>[];
    await tester.pumpWidget(
      host(
        SizedBox(
          width: 560,
          height: 1800,
          child: StatefulBuilder(
            builder: (context, setState) => SettingsPage(
              settings: saved.lastOrNull ?? settings,
              onChanged: (s) => setState(() => saved.add(s)),
              version: '0.1.0',
              diagnostics: const ActivityDiagnostics(
                idleBackend: 'GNOME Mutter',
                lockBackend: null,
                fullscreenBackend: null,
              ),
              owlAssets: owl,
            ),
          ),
        ),
      ),
    );
    return saved;
  }

  testWidgets('shows every section and field of D4', (tester) async {
    await pumpSettings(tester);

    for (final text in [
      'Rhythmus',
      'Arbeitsintervall',
      '20 Min.',
      'Pausenlänge',
      '20 Sek.',
      'Leerlauf zählt als Pause ab',
      '5 Min.',
      'Ruhezeiten',
      'Ruhezeiten nutzen',
      'Verhalten',
      'Mit dem System starten',
      'Erinnerung bei Vollbild-Apps verschieben',
      'Ton bei der Erinnerung',
      'Darstellung',
      'System',
      'Hell',
      'Dunkel',
      'Handy koppeln (optional)',
      'kommt bald',
      'Über Weitblick',
      'Version 0.1.0',
      'Eulen sind weitsichtig. Darum ist sie unser Maskottchen.',
      'Technische Details',
      'Lizenzen anzeigen',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.byType(Slider), findsNWidgets(3));
  });

  testWidgets('pairing is explained, with no dead button', (tester) async {
    await pumpSettings(tester);
    expect(find.text('kommt bald'), findsOneWidget);
    expect(find.text('Koppeln'), findsNothing);
  });

  testWidgets('section titles stand out from the values', (tester) async {
    await pumpSettings(tester);
    final title = tester.widget<Text>(find.text('Rhythmus'));
    expect(title.style!.fontSize, WeitblickTextStyles.heading.fontSize);
    expect(title.style!.fontFamily, WeitblickTextStyles.heading.fontFamily);
  });

  testWidgets('backend names sit in "Technische Details", gaps in plain words', (tester) async {
    await pumpSettings(tester);
    // Lock detection is missing in this sample: say what that means.
    expect(find.text('Weitblick merkt nicht, wenn du den Bildschirm sperrst.'), findsOneWidget);
    expect(
      find.text(
        'Weitblick erkennt hier nicht jede Vollbild-App. Erinnerungen können darüber erscheinen.',
      ),
      findsOneWidget,
    );
    expect(find.text('Leerlauf-Erkennung: GNOME Mutter'), findsNothing, reason: 'collapsed');

    await tester.tap(find.text('Technische Details'));
    await tester.pumpAndSettle();
    expect(find.text('Leerlauf-Erkennung: GNOME Mutter'), findsOneWidget);
    expect(find.text('Sperr-Erkennung: nicht verfügbar'), findsOneWidget);
    expect(find.text('Vollbild-Erkennung: nicht verfügbar'), findsOneWidget);
  });

  testWidgets('the licenses link starts flush with the text above it', (tester) async {
    await pumpSettings(tester);
    final text = tester.getRect(find.text('Version 0.1.0'));
    final owl = tester.getRect(find.byType(OwlSprite));
    final link = tester.getRect(find.text('Lizenzen anzeigen'));
    expect(link.left, moreOrLessEquals(owl.left, epsilon: 0.5));
    expect(text.left, greaterThan(link.left));
  });

  testWidgets('switches save at once', (tester) async {
    final saved = await pumpSettings(tester);

    await tester.tap(find.text('Mit dem System starten'));
    await tester.pump();
    expect(saved.last.launchAtStartup, isFalse);

    await tester.tap(find.text('Ton bei der Erinnerung'));
    await tester.pump();
    expect(saved.last.sound, isFalse);

    await tester.tap(find.text('Dunkel'));
    await tester.pump();
    expect(saved.last.theme, ThemePreference.dark);
  });

  testWidgets('the language is picked under "Darstellung" and saved at once', (tester) async {
    final saved = await pumpSettings(tester);
    final l10n = AppLocalizations.of(tester.element(find.byType(SettingsPage)));
    final card = find.ancestor(of: find.text('Darstellung'), matching: find.byType(Card));
    final picker = find.descendant(of: card, matching: find.byType(LanguagePicker));
    expect(picker, findsOneWidget);

    await tester.tap(find.descendant(of: picker, matching: find.text(l10n.languageEnglish)));
    await tester.pump();
    expect(saved.single, const WeitblickSettings(language: LanguagePreference.en));
    expect(tester.widget<LanguagePicker>(picker).value, LanguagePreference.en);
  });

  testWidgets('the interval slider saves whole minutes when released', (tester) async {
    final saved = await pumpSettings(tester);
    final slider = find.byType(Slider).first;
    // Drag to the right end: 60 minutes.
    await tester.drag(slider, const Offset(600, 0));
    await tester.pump();
    expect(saved.single.interval, WeitblickSettings.intervalMax);
  });

  testWidgets('quiet hours: on with a sensible default, weekdays toggle', (tester) async {
    final saved = await pumpSettings(tester);
    expect(find.text('Von'), findsNothing);

    await tester.tap(find.text('Ruhezeiten nutzen'));
    await tester.pump();
    expect(saved.last.quietHours, [SettingsPage.defaultQuietHours]);
    expect(find.text('22:00'), findsOneWidget);
    expect(find.text('07:00'), findsOneWidget);

    await tester.tap(find.text('So'));
    await tester.pump();
    expect(saved.last.quietHours.single.weekdays, {1, 2, 3, 4, 5, 6});
  });

  testWidgets('quiet hours: the last weekday cannot be deselected', (tester) async {
    final saved = await pumpSettings(
      tester,
      const WeitblickSettings(
        quietHours: [
          TimeWindow(start: DayTime(22, 0), end: DayTime(7, 0), weekdays: {7}),
        ],
      ),
    );
    await tester.tap(find.text('So'));
    await tester.pump();
    expect(saved, isEmpty, reason: 'quiet hours without a day would never apply');
    expect(tester.widget<FilterChip>(find.widgetWithText(FilterChip, 'So')).selected, isTrue);
  });

  testWidgets('weekday chips are at least 44 px high', (tester) async {
    await pumpSettings(
      tester,
      const WeitblickSettings(quietHours: [SettingsPage.defaultQuietHours]),
    );
    expect(tester.getSize(find.byType(FilterChip).first).height, greaterThanOrEqualTo(44));
  });
}
