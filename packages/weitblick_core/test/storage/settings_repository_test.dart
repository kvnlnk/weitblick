import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:weitblick_core/weitblick_core.dart';

void main() {
  late Directory dir;

  setUp(() async => dir = await Directory.systemTemp.createTemp('weitblick_settings_'));
  tearDown(() => dir.delete(recursive: true));

  test('without a file, load returns the defaults', () async {
    final repo = JsonSettingsRepository(dir);
    expect(await repo.load(), const WeitblickSettings());
  });

  test('without a file, the onboarding is still pending', () async {
    expect((await JsonSettingsRepository(dir).load()).onboardingCompleted, isFalse);
  });

  test('an upgrade with statistics but no settings skips the welcome', () async {
    final storage = WeitblickStorage(dir);
    await storage.stats.addActiveTime(DateTime(2026, 12, 17), const Duration(minutes: 5));
    expect((await storage.settings.load()).onboardingCompleted, isTrue);
    await storage.deleteAll();
    expect((await storage.settings.load()).onboardingCompleted, isFalse);
  });

  test('saved settings survive a restart', () async {
    const settings = WeitblickSettings(
      interval: Duration(minutes: 25),
      breakLength: Duration(seconds: 30),
      restThreshold: Duration(minutes: 7),
      quietHours: [
        TimeWindow(start: DayTime(22, 0), end: DayTime(7, 30), weekdays: TimeWindow.everyDay),
      ],
      activeHours: [
        TimeWindow(start: DayTime(9, 15), end: DayTime(17, 45), weekdays: {1, 3, 5}),
      ],
      postponeOnFullscreen: false,
      sound: false,
      theme: ThemePreference.dark,
      launchAtStartup: false,
      language: LanguagePreference.en,
      onboardingCompleted: true,
    );
    await JsonSettingsRepository(dir).save(settings);

    expect(await JsonSettingsRepository(dir).load(), settings);
  });

  for (final language in LanguagePreference.values) {
    test('language ${language.name} survives a restart', () async {
      final settings = WeitblickSettings(language: language);
      await JsonSettingsRepository(dir).save(settings);

      expect(await JsonSettingsRepository(dir).load(), settings);
    });
  }

  test('a pending onboarding survives a restart', () async {
    await JsonSettingsRepository(dir).save(const WeitblickSettings(sound: false));

    expect((await JsonSettingsRepository(dir).load()).onboardingCompleted, isFalse);
  });

  test('watch reports every saved change', () async {
    final repo = JsonSettingsRepository(dir);
    final seen = <WeitblickSettings>[];
    final sub = repo.watch().listen(seen.add);

    const a = WeitblickSettings(sound: false);
    const b = WeitblickSettings(theme: ThemePreference.light);
    await repo.save(a);
    await repo.save(b);
    await pumpEventQueue();
    await sub.cancel();

    expect(seen, [a, b]);
  });

  group('file format', () {
    File settingsFile() => File('${dir.path}/settings.json');

    /// Settings as written before `language` and `onboardingCompleted` existed.
    Map<String, Object?> legacySettings() => {
      'intervalSeconds': 1500,
      'breakLengthSeconds': 30,
      'restThresholdSeconds': 420,
      'quietHours': <Object?>[],
      'activeHours': <Object?>[],
      'postponeOnFullscreen': false,
      'sound': false,
      'theme': 'dark',
      'launchAtStartup': false,
    };
    const decodedLegacySettings = WeitblickSettings(
      interval: Duration(minutes: 25),
      breakLength: Duration(seconds: 30),
      restThreshold: Duration(minutes: 7),
      activeHours: [],
      postponeOnFullscreen: false,
      sound: false,
      theme: ThemePreference.dark,
      launchAtStartup: false,
      onboardingCompleted: true,
    );

    Future<void> writeSettings(Map<String, Object?> settings) =>
        settingsFile().writeAsString(jsonEncode({'schemaVersion': 1, 'settings': settings}));

    test('a file from before the new fields keeps its preferences and skips onboarding', () async {
      await writeSettings(legacySettings());
      final logs = <String>[];

      expect(await JsonSettingsRepository(dir, log: logs.add).load(), decodedLegacySettings);
      expect(logs, isEmpty);
      expect(settingsFile().existsSync(), isTrue);
    });

    for (final language in <Object?>['fr', '', 42, null]) {
      test('unknown language ${jsonEncode(language)} falls back to system', () async {
        await writeSettings({
          ...legacySettings(),
          'language': language,
          'onboardingCompleted': true,
        });
        final logs = <String>[];

        expect(await JsonSettingsRepository(dir, log: logs.add).load(), decodedLegacySettings);
        expect(logs, isEmpty);
      });
    }

    test('a corrupt file that cannot be backed up still yields the defaults', () async {
      await settingsFile().writeAsString('not json');
      // A read-only directory makes the backup rename fail.
      await Process.run('chmod', ['555', dir.path]);
      addTearDown(() => Process.run('chmod', ['755', dir.path]));
      final logs = <String>[];

      expect(await JsonSettingsRepository(dir, log: logs.add).load(), const WeitblickSettings());
      expect(settingsFile().readAsStringSync(), 'not json');
      expect(logs.single, contains('could not back it up'));
    }, testOn: 'posix');

    test('the file carries the schema version', () async {
      await JsonSettingsRepository(dir).save(const WeitblickSettings());
      final json = jsonDecode(await settingsFile().readAsString()) as Map<String, Object?>;
      expect(json['schemaVersion'], 1);
      expect(json['settings'], isA<Map<String, Object?>>());
    });

    for (final (name, content) in [
      ('invalid JSON', '{"schemaVersion": 1, "settings": {'),
      ('wrong types', '{"schemaVersion": 1, "settings": {"intervalSeconds": "20"}}'),
      ('missing version', '{"settings": {}}'),
      ('a newer schema version', '{"schemaVersion": 99, "settings": {}}'),
    ]) {
      test('a file with $name is backed up and the defaults are used', () async {
        await settingsFile().writeAsString(content);
        final logs = <String>[];
        final repo = JsonSettingsRepository(dir, log: logs.add);

        expect(await repo.load(), const WeitblickSettings());
        expect(settingsFile().existsSync(), isFalse);
        final backups = dir
            .listSync()
            .whereType<File>()
            .where((f) => f.path.contains('settings.json.corrupt-'))
            .toList();
        expect(backups, hasLength(1));
        expect(await backups.single.readAsString(), content);
        expect(logs.single, contains('settings.json'));

        // Saving afterwards works normally.
        await repo.save(const WeitblickSettings(sound: false));
        expect(await JsonSettingsRepository(dir).load(), const WeitblickSettings(sound: false));
      });
    }
  });

  test('concurrent saves end with the last one and leave a valid file', () async {
    final repo = JsonSettingsRepository(dir);
    await Future.wait([
      for (var m = 15; m <= 60; m++) repo.save(WeitblickSettings(interval: Duration(minutes: m))),
    ]);
    expect(
      await JsonSettingsRepository(dir).load(),
      const WeitblickSettings(interval: Duration(minutes: 60)),
    );
  });
}
