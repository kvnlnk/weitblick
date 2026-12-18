import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';
import 'package:weitblick_desktop/src/ui/language_picker.dart';

import '../helpers/host.dart';

void main() {
  AppLocalizations l10nOf(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(LanguagePicker)));

  Future<List<LanguagePreference>> pumpPicker(
    WidgetTester tester, {
    LanguagePreference value = LanguagePreference.system,
    double width = 480,
    double textScale = 1,
  }) async {
    useView(tester, const Size(560, 640));
    final picked = <LanguagePreference>[];
    await tester.pumpWidget(
      host(
        Material(
          child: SizedBox(
            width: width,
            child: LanguagePicker(value: value, onChanged: picked.add),
          ),
        ),
        textScale: textScale,
      ),
    );
    return picked;
  }

  testWidgets('offers the system language, German and English under a label', (tester) async {
    await pumpPicker(tester);
    final l10n = l10nOf(tester);
    for (final text in [
      l10n.settingLanguage,
      l10n.languageSystem,
      l10n.languageGerman,
      l10n.languageEnglish,
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });

  testWidgets('reports the picked language', (tester) async {
    final picked = await pumpPicker(tester);
    final l10n = l10nOf(tester);
    await tester.tap(find.text(l10n.languageEnglish));
    await tester.tap(find.text(l10n.languageGerman));
    expect(picked, [LanguagePreference.en, LanguagePreference.de]);
  });

  testWidgets('tells screen readers which language is selected', (tester) async {
    await pumpPicker(tester, value: LanguagePreference.de);
    final l10n = l10nOf(tester);
    expect(
      tester.getSemantics(find.text(l10n.languageGerman)),
      isSemantics(isButton: true, isSelected: true, isInMutuallyExclusiveGroup: true),
    );
    expect(tester.getSemantics(find.text(l10n.languageEnglish)), isSemantics(isSelected: false));
  });

  for (final (name, width, textScale) in [
    ('in a narrow space', 260.0, 1.0),
    ('with large text', 480.0, 2.0),
  ]) {
    testWidgets('stacks the choices $name, each at least 44 px high', (tester) async {
      final picked = await pumpPicker(tester, width: width, textScale: textScale);
      final l10n = l10nOf(tester);
      final system = tester.getCenter(find.text(l10n.languageSystem));
      final german = tester.getCenter(find.text(l10n.languageGerman));
      final english = tester.getCenter(find.text(l10n.languageEnglish));
      expect(german.dy - system.dy, greaterThanOrEqualTo(44));
      expect(english.dy - german.dy, greaterThanOrEqualTo(44));
      expect(tester.takeException(), isNull);
      expect(find.byType(RadioListTile<LanguagePreference>), findsNWidgets(3));
      expect(
        tester
            .widget<RadioGroup<LanguagePreference>>(find.byType(RadioGroup<LanguagePreference>))
            .groupValue,
        LanguagePreference.system,
      );

      await tester.tap(find.text(l10n.languageEnglish));
      expect(picked, [LanguagePreference.en]);
    });
  }

  testWidgets('keeps the choices side by side when they fit', (tester) async {
    await pumpPicker(tester);
    final l10n = l10nOf(tester);
    expect(
      tester.getCenter(find.text(l10n.languageSystem)).dy,
      tester.getCenter(find.text(l10n.languageEnglish)).dy,
    );
  });
}
