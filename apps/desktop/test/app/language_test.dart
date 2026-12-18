import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';

import '../helpers/fakes.dart';

void main() {
  test('a saved English override wins before the first tray update', () async {
    final h = Harness(
      settings: const WeitblickSettings(language: LanguagePreference.en, onboardingCompleted: true),
    );
    await h.start();
    addTearDown(h.controller.shutdown);
    expect(h.tray.labels, isNot(contains(l10nDe.trayOpen)));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(h.tray.labels, contains(en.trayOpen));
    expect(h.tray.tooltip, en.tooltipFocus('20:00'));
  });

  test('switching languages refreshes the same menu, tooltip and open title', () async {
    final h = Harness();
    await h.start();
    addTearDown(h.controller.shutdown);
    await h.controller.openSettings();
    await h.work(const Duration(minutes: 2));
    await h.controller.updateSettings(
      h.controller.settings.copyWith(language: LanguagePreference.en),
    );
    await h.settle();
    final en = lookupAppLocalizations(const Locale('en'));
    expect(h.tray.labels, contains(en.traySettings));
    expect(h.tray.tooltip, en.tooltipFocus('18:00'));
    expect(h.window.title, en.settingsTitle);
    expect(h.controller.state.worked, const Duration(minutes: 2));
    h.tray.click(en.trayOffHour);
    await h.settle();
    await h.controller.updateSettings(
      h.controller.settings.copyWith(language: LanguagePreference.system),
    );
    await h.settle();
    expect(h.tray.labels, contains(l10nDe.trayResume));
    expect(h.window.title, l10nDe.settingsTitle);
  });

  test(
    'automatic follows supported languages in preference order and falls back to English',
    () async {
      final h = Harness(systemLocales: const [Locale('fr'), Locale('de', 'AT')]);
      await h.start();
      addTearDown(h.controller.shutdown);
      expect(h.controller.locale, const Locale('de'));
      h.controller.updateSystemLocales(const [Locale('fr')]);
      await h.settle();
      expect(h.controller.locale, const Locale('en'));
      expect(h.tray.labels, contains('Open Weitblick'));
      h.controller.updateSystemLocales(const [Locale('de', 'CH')]);
      await h.settle();
      expect(h.tray.labels, contains(l10nDe.trayOpen));
      await h.controller.updateSettings(
        h.controller.settings.copyWith(language: LanguagePreference.de),
      );
      h.controller.updateSystemLocales(const [Locale('en', 'US')]);
      await h.settle();
      expect(h.controller.locale, const Locale('de'));
      expect(h.tray.labels, contains(l10nDe.trayOpen));
    },
  );
}
