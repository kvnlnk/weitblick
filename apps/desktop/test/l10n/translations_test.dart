import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';

void main() {
  final german = _Arb.read('de');

  group('English translation', () {
    late _Arb english;
    setUp(() => english = _Arb.read('en'));

    test('covers exactly the German messages', () {
      expect(english.messages.keys, unorderedEquals(german.messages.keys));
    });

    test('has no empty messages', () {
      final empty = english.messages.entries.where((entry) => entry.value.trim().isEmpty);
      expect(empty, isEmpty);
    });

    test('uses the same placeholders as the German messages', () {
      expect(english.placeholders, german.placeholders);
    });

    test('declares its locale', () {
      expect(english.locale, 'en');
    });

    test('is available at runtime next to German', () {
      expect(
        AppLocalizations.supportedLocales,
        unorderedEquals(const [Locale('de'), Locale('en')]),
      );
      expect(lookupAppLocalizations(const Locale('en')).startBreakNow, 'Start a break now');
    });
  });

  test('German messages declare every placeholder they use', () {
    expect(german.placeholders, german.declaredPlaceholders);
  });

  group('language setting and welcome texts', () {
    const expected = {
      'settingLanguage': ('Sprache', 'Language'),
      'languageSystem': ('Automatisch', 'Automatic'),
      'languageGerman': ('Deutsch', 'Deutsch'),
      'languageEnglish': ('English', 'English'),
      'welcomeTitle': ('Willkommen bei Weitblick', 'Welcome to Weitblick'),
      'welcomeTry': ('Pause ausprobieren', 'Try a break'),
      'welcomeStart': ('Loslegen', 'Get started'),
    };
    for (final MapEntry(key: name, value: (de, en)) in expected.entries) {
      test('$name is worded as agreed', () {
        expect(german.messages[name], de);
        expect(_Arb.read('en').messages[name], en);
      });
    }

    test('the welcome explains the rule and where to find the app', () {
      for (final arb in [german, _Arb.read('en')]) {
        expect(arb.messages['welcomeBody'], allOf(contains('20'), contains('6')));
        expect(arb.messages['welcomeTray'], contains(arb.messages['trayOpen']));
        expect(arb.messages['welcomeSaveError'], isNotEmpty);
        expect(arb.messages['welcomeNoTray'], contains('Weitblick'));
      }
    });
  });

  group('Linux desktop entry', () {
    final entry = _readDesktopEntry('../../packaging/linux/de.weitblick.weitblick.desktop');

    test('defaults to English', () {
      expect(entry['GenericName'], 'Eye Breaks');
      expect(entry['Comment'], 'Reminds you to rest your eyes every 20 minutes');
      expect(entry['Keywords'], 'eyes;break;20-20-20;screen;reminder;');
    });

    test('is localized in German', () {
      expect(entry['GenericName[de]'], 'Augenpausen');
      expect(
        entry['Comment[de]'],
        'Erinnert dich alle 20 Minuten an eine kurze Pause für deine Augen',
      );
      expect(entry['Keywords[de]'], 'Augen;Pause;20-20-20;Bildschirm;Erinnerung;');
    });
  });
}

/// The messages of one ARB file, without its metadata.
class _Arb {
  new read(String locale)
    : _json =
          jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync()) as Map<String, dynamic>;

  final Map<String, dynamic> _json;

  String? get locale => _json['@@locale'] as String?;

  late final Map<String, String> messages = {
    for (final MapEntry(:key, :value) in _json.entries)
      if (!key.startsWith('@')) key: value as String,
  };

  /// Placeholder names each message uses in its text.
  late final Map<String, Set<String>> placeholders = {
    for (final MapEntry(:key, :value) in messages.entries)
      key: {for (final match in RegExp(r'\{(\w+)').allMatches(value)) match.group(1)!},
  };

  /// Placeholder names each message declares in its metadata.
  late final Map<String, Set<String>> declaredPlaceholders = {
    for (final key in messages.keys)
      key: {
        ...?((_json['@$key'] as Map<String, dynamic>?)?['placeholders'] as Map<String, dynamic>?)
            ?.keys,
      },
  };
}

Map<String, String> _readDesktopEntry(String path) => {
  for (final line in File(path).readAsLinesSync())
    if (line.contains('='))
      line.substring(0, line.indexOf('=')): line.substring(line.indexOf('=') + 1),
};
