import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:weitblick_core/testing.dart';
import 'package:weitblick_core/weitblick_core.dart';

void main() {
  late Directory dir;

  setUp(() async => dir = await Directory.systemTemp.createTemp('weitblick_storage_'));
  tearDown(() => dir.delete(recursive: true));

  BreakRecord record(DateTime at) =>
      BreakRecord(at: at, outcome: BreakOutcome.done, animation: 'wink', deviceId: 'pc');

  test('exportAll contains the settings and every month', () async {
    final storage = WeitblickStorage(dir, clock: FakeClock(DateTime.utc(2026, 12, 1, 12)));
    await storage.settings.save(const WeitblickSettings(sound: false));
    await storage.stats.addBreak(record(DateTime.utc(2026, 11, 30, 10)));
    await storage.stats.addBreak(record(DateTime.utc(2026, 12, 1, 10)));
    await storage.stats.addActiveTime(DateTime.utc(2026, 12, 1, 10), const Duration(minutes: 1));

    final export = jsonDecode(await storage.exportAll()) as Map<String, Object?>;
    expect(export['app'], 'weitblick');
    expect(export['exportedAt'], '2026-12-01T12:00:00.000Z');
    expect((export['settings']! as Map<String, Object?>)['sound'], false);
    final stats = export['stats']! as Map<String, Object?>;
    expect(stats.keys, ['2026-11', '2026-12']);
    final december = stats['2026-12']! as Map<String, Object?>;
    expect(december['breaks'], hasLength(1));
    expect(december['activeMs'], {'2026-12-01': 60000});
  });

  test('exportAll without any data has defaults and no months', () async {
    final export = jsonDecode(await WeitblickStorage(dir).exportAll()) as Map<String, Object?>;
    expect(export['settings'], isA<Map<String, Object?>>());
    expect(export['stats'], <String, Object?>{});
  });

  test('deleteAll removes every file and reports the default settings', () async {
    final storage = WeitblickStorage(dir);
    await storage.settings.save(const WeitblickSettings(sound: false));
    await storage.stats.addBreak(record(DateTime(2026, 12, 1, 10)));
    await File('${dir.path}/settings.json.corrupt-1').writeAsString('old');
    await File('${dir.path}/paused-until').writeAsString('2026-12-02T04:00:00');
    await File('${dir.path}/paused-until.tmp').writeAsString('unfinished');
    final seen = <WeitblickSettings>[];
    final sub = storage.settings.watch().listen(seen.add);

    await storage.deleteAll();
    await pumpEventQueue();
    await sub.cancel();

    expect(dir.listSync(), isEmpty);
    expect(seen, [const WeitblickSettings()]);
    expect(await storage.settings.load(), const WeitblickSettings());
    final day = DateTime(2026, 12);
    expect((await storage.stats.range(day, day)).single, DayStats(day: day));
  });
}
