import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';
import 'package:weitblick_core/weitblick_core.dart';

void main() {
  late Directory dir;

  setUp(() async => dir = await Directory.systemTemp.createTemp('weitblick_stats_'));
  tearDown(() => dir.delete(recursive: true));

  BreakRecord record(DateTime at, BreakOutcome outcome, [String animation = 'hop']) =>
      BreakRecord(at: at, outcome: outcome, animation: animation, deviceId: 'pc');

  test('breaks and screen time survive a restart', () async {
    final repo = JsonStatsRepository(dir);
    await repo.addBreak(record(DateTime(2026, 12, 1, 9, 20), BreakOutcome.done));
    await repo.addBreak(record(DateTime(2026, 12, 1, 9, 40), BreakOutcome.skipped));
    await repo.addBreak(record(DateTime(2026, 12, 1, 10), BreakOutcome.snoozed));
    await repo.addBreak(record(DateTime(2026, 12, 1, 11), BreakOutcome.rested, ''));
    await repo.addBreak(record(DateTime(2026, 12, 3, 8), BreakOutcome.done));
    await repo.addActiveTime(DateTime(2026, 12, 1, 9, 1), const Duration(minutes: 1));
    await repo.addActiveTime(
      DateTime(2026, 12, 1, 9, 2),
      const Duration(seconds: 59, milliseconds: 500),
    );

    final days = await JsonStatsRepository(dir)
        .range(DateTime(2026, 12), DateTime(2026, 12, 3, 23));
    expect(days, [
      DayStats(
        day: DateTime(2026, 12),
        done: 1,
        skipped: 1,
        snoozed: 1,
        activeScreenTime: const Duration(minutes: 1, seconds: 59, milliseconds: 500),
      ),
      DayStats(day: DateTime(2026, 12, 2)),
      DayStats(day: DateTime(2026, 12, 3), done: 1),
    ]);
  });

  test('drain waits for writes that nobody awaited', () async {
    final repo = JsonStatsRepository(dir);
    final day = DateTime(2026, 12, 1, 10);
    unawaited(repo.addActiveTime(day, const Duration(seconds: 40)));
    unawaited(repo.addBreak(record(day, BreakOutcome.done)));
    await repo.drain();

    // Read the file directly: a second repository would hide a late write.
    final file = File('${dir.path}/stats/2026-12.json');
    final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    expect(json['activeMs'], {'2026-12-01': 40000});
    expect(json['breaks'], hasLength(1));
  });

  test('drain completes even if an earlier write failed', () async {
    File('${dir.path}/stats').writeAsStringSync('not a directory');
    final repo = JsonStatsRepository(dir);
    final write = repo.addActiveTime(DateTime(2026, 12), const Duration(seconds: 1));
    final failed = expectLater(write, throwsA(isA<FileSystemException>()));
    await repo.drain();
    await failed;
  });

  group('month boundaries', () {
    test('each month has its own file, ranges span months and years', () async {
      final repo = JsonStatsRepository(dir);
      await repo.addBreak(record(DateTime(2026, 11, 30, 23, 59), BreakOutcome.done));
      await repo.addBreak(record(DateTime(2026, 12), BreakOutcome.skipped));
      await repo.addActiveTime(DateTime(2026, 12, 31, 23, 59, 30), const Duration(seconds: 30));
      await repo.addActiveTime(DateTime(2027), const Duration(seconds: 45));

      final files = Directory(
        '${dir.path}/stats',
      ).listSync().map((f) => f.uri.pathSegments.last).toList()..sort();
      expect(files, ['2026-11.json', '2026-12.json', '2027-01.json']);

      final days = await repo.range(DateTime(2026, 11, 30), DateTime(2027));
      expect(days.first, DayStats(day: DateTime(2026, 11, 30), done: 1));
      expect(days[1], DayStats(day: DateTime(2026, 12), skipped: 1));
      expect(days[days.length - 2].activeScreenTime, const Duration(seconds: 30));
      expect(
        days.last,
        DayStats(day: DateTime(2027), activeScreenTime: const Duration(seconds: 45)),
      );
      expect(days, hasLength(33));
    });
  });

  group('daylight saving time (Europe/Berlin)', () {
    // Only meaningful in a zone with DST changes on these dates (CI runs with
    // TZ=Europe/Berlin).
    final berlin =
        DateTime(2026, 3, 28).timeZoneOffset != DateTime(2026, 3, 30).timeZoneOffset &&
        DateTime(2026, 10, 24).timeZoneOffset != DateTime(2026, 10, 26).timeZoneOffset;
    final skip = berlin ? null : 'local time zone has no DST changes on 2026-03-29/2026-10-25';

    test('the short spring day keeps breaks before and after the gap', () async {
      final repo = JsonStatsRepository(dir);
      await repo.addBreak(record(DateTime(2026, 3, 29, 1, 59), BreakOutcome.done));
      await repo.addBreak(record(DateTime(2026, 3, 29, 3), BreakOutcome.done));
      await repo.addBreak(record(DateTime(2026, 3, 30, 0, 1), BreakOutcome.done));

      final days = await JsonStatsRepository(dir)
          .range(DateTime(2026, 3, 28), DateTime(2026, 3, 30));
      expect(days.map((d) => (d.day.day, d.done)), [(28, 0), (29, 2), (30, 1)]);
    }, skip: skip);

    test('the repeated autumn hour keeps both 02:30 breaks on the same day', () async {
      final repo = JsonStatsRepository(dir);
      // 02:30 summer time and 02:30 winter time on 2026-10-25.
      await repo.addBreak(record(DateTime.utc(2026, 10, 25, 0, 30).toLocal(), BreakOutcome.done));
      await repo.addBreak(
        record(DateTime.utc(2026, 10, 25, 1, 30).toLocal(), BreakOutcome.skipped),
      );
      await repo.addActiveTime(
        DateTime.utc(2026, 10, 25, 22, 59).toLocal(),
        const Duration(minutes: 1),
      );

      final days = await JsonStatsRepository(dir)
          .range(DateTime(2026, 10, 25), DateTime(2026, 10, 26));
      expect(days, [
        DayStats(
          day: DateTime(2026, 10, 25),
          done: 1,
          skipped: 1,
          activeScreenTime: const Duration(minutes: 1),
        ),
        DayStats(day: DateTime(2026, 10, 26)),
      ]);
    }, skip: skip);
  });

  test('concurrent writes are all kept', () async {
    final repo = JsonStatsRepository(dir);
    final start = DateTime(2026, 12, 1, 9);
    await Future.wait([
      for (var i = 0; i < 100; i++) ...[
        repo.addBreak(record(start.add(Duration(minutes: i)), BreakOutcome.done)),
        repo.addActiveTime(start.add(Duration(minutes: i)), const Duration(seconds: 1)),
      ],
    ]);

    final day = (await JsonStatsRepository(dir).range(start, start)).single;
    expect(day.done, 100);
    expect(day.activeScreenTime, const Duration(seconds: 100));
  });

  group('file format', () {
    test('month files carry the schema version and instants in UTC', () async {
      await JsonStatsRepository(dir)
          .addBreak(record(DateTime.utc(2026, 12, 1, 8, 20).toLocal(), BreakOutcome.done));
      final json = jsonDecode(
        await File('${dir.path}/stats/2026-12.json').readAsString(),
      ) as Map<String, Object?>;
      expect(json['schemaVersion'], 1);
      expect((json['breaks']! as List<Object?>).single, {
        'at': '2026-12-01T08:20:00.000Z',
        'outcome': 'done',
        'animation': 'hop',
        'deviceId': 'pc',
      });
    });

    test('a corrupt month file is backed up and the month starts empty', () async {
      final file = File('${dir.path}/stats/2026-12.json');
      await file.parent.create(recursive: true);
      await file.writeAsString('{"schemaVersion": 1, "breaks": [');
      final logs = <String>[];
      final repo = JsonStatsRepository(dir, log: logs.add);

      final day = DateTime(2026, 12, 1, 10);
      expect((await repo.range(day, day)).single, DayStats(day: DateTime(2026, 12)));
      expect(logs.single, contains('2026-12.json'));
      final backups = file.parent.listSync().where((f) => f.path.contains('.corrupt-'));
      expect(backups, hasLength(1));

      await repo.addBreak(record(day, BreakOutcome.done));
      expect((await repo.range(day, day)).single.done, 1);
    });
  });
}
