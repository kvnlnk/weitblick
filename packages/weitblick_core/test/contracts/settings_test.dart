import 'package:test/test.dart';
import 'package:weitblick_core/weitblick_core.dart';

void main() {
  group('DayTime', () {
    test('compares by minutes of day', () {
      expect(const DayTime(8, 30) < const DayTime(9, 0), isTrue);
      expect(const DayTime(9, 0) >= const DayTime(9, 0), isTrue);
      expect(const DayTime(23, 59).minutesOfDay, 1439);
      expect(const DayTime(7, 5).toString(), '07:05');
    });

    test('of() takes hour and minute from a DateTime', () {
      expect(DayTime.of(DateTime(2026, 12, 1, 14, 20, 59)), const DayTime(14, 20));
    });
  });

  group('TimeWindow.contains', () {
    // 2026-12-01 is a Tuesday.
    DateTime tue(int h, [int m = 0]) => DateTime(2026, 12, 1, h, m);
    DateTime wed(int h, [int m = 0]) => DateTime(2026, 12, 2, h, m);
    DateTime sat(int h, [int m = 0]) => DateTime(2026, 12, 5, h, m);
    DateTime mon(int h, [int m = 0]) => DateTime(2026, 12, 7, h, m);

    const office = TimeWindow(
      start: DayTime(8, 0),
      end: DayTime(18, 0),
      weekdays: TimeWindow.workdays,
    );

    test('same-day window: start inclusive, end exclusive', () {
      expect(office.contains(tue(7, 59)), isFalse);
      expect(office.contains(tue(8)), isTrue);
      expect(office.contains(tue(17, 59)), isTrue);
      expect(office.contains(tue(18)), isFalse);
    });

    test('same-day window respects weekdays', () {
      expect(office.contains(sat(10)), isFalse);
    });

    const night = TimeWindow(
      start: DayTime(22, 0),
      end: DayTime(7, 0),
      weekdays: {DateTime.tuesday},
    );

    test('window over midnight belongs to its start day', () {
      expect(night.contains(tue(21, 59)), isFalse);
      expect(night.contains(tue(22)), isTrue);
      expect(night.contains(wed(3)), isTrue);
      expect(night.contains(wed(7)), isFalse);
      // Tuesday morning belongs to Monday night, which is not enabled.
      expect(night.contains(tue(3)), isFalse);
    });

    test('Monday morning belongs to a Sunday night window', () {
      const sundayNight = TimeWindow(
        start: DayTime(23, 0),
        end: DayTime(6, 0),
        weekdays: {DateTime.sunday},
      );
      expect(sundayNight.contains(mon(5)), isTrue);
      expect(sundayNight.contains(mon(6)), isFalse);
    });

    test('equal start and end cover the whole day', () {
      const allDay = TimeWindow(start: DayTime(0, 0), end: DayTime(0, 0), weekdays: {6});
      expect(allDay.contains(sat(0)), isTrue);
      expect(allDay.contains(sat(23, 59)), isTrue);
      expect(allDay.contains(tue(12)), isFalse);
    });

    test('equality ignores weekday order', () {
      const a = TimeWindow(start: DayTime(1, 0), end: DayTime(2, 0), weekdays: {1, 2});
      const b = TimeWindow(start: DayTime(1, 0), end: DayTime(2, 0), weekdays: {2, 1});
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });
  });

  group('WeitblickSettings', () {
    test('defaults match the product spec', () {
      const s = WeitblickSettings();
      expect(s.interval, const Duration(minutes: 20));
      expect(s.breakLength, const Duration(seconds: 20));
      expect(s.restThreshold, const Duration(minutes: 5));
      expect(s.quietHours, isEmpty);
      expect(s.postponeOnFullscreen, isTrue);
      expect(s.sound, isTrue);
      expect(s.theme, ThemePreference.system);
      expect(s.launchAtStartup, isTrue);
      expect(s.language, LanguagePreference.system);
      expect(s.onboardingCompleted, isFalse);
    });

    test('clamped() forces durations into their ranges', () {
      final s = const WeitblickSettings(
        interval: Duration(minutes: 5),
        breakLength: Duration(minutes: 5),
        restThreshold: Duration(minutes: 3),
      ).clamped();
      expect(s.interval, WeitblickSettings.intervalMin);
      expect(s.breakLength, WeitblickSettings.breakLengthMax);
      expect(s.restThreshold, const Duration(minutes: 3));
    });

    test('copyWith changes only the given fields', () {
      const s = WeitblickSettings();
      final c = s.copyWith(sound: false);
      expect(c.sound, isFalse);
      expect(c.copyWith(sound: true), s);
    });

    test('copyWith changes and keeps language and onboardingCompleted', () {
      final c = const WeitblickSettings().copyWith(
        language: LanguagePreference.en,
        onboardingCompleted: true,
      );
      expect(c.language, LanguagePreference.en);
      expect(c.onboardingCompleted, isTrue);

      final unrelated = c.copyWith(sound: false);
      expect(unrelated.language, LanguagePreference.en);
      expect(unrelated.onboardingCompleted, isTrue);
    });

    test('clamped() keeps language and onboardingCompleted', () {
      final s = const WeitblickSettings(
        interval: Duration(minutes: 5),
        language: LanguagePreference.de,
        onboardingCompleted: true,
      ).clamped();
      expect(s.language, LanguagePreference.de);
      expect(s.onboardingCompleted, isTrue);
    });

    test('value equality includes language and onboardingCompleted', () {
      const defaults = WeitblickSettings();
      const german = WeitblickSettings(language: LanguagePreference.de);
      const onboarded = WeitblickSettings(onboardingCompleted: true);
      expect(german, isNot(defaults));
      expect(onboarded, isNot(defaults));
      expect(defaults.copyWith(language: LanguagePreference.de), german);
      expect(defaults.copyWith(language: LanguagePreference.de).hashCode, german.hashCode);
      expect(defaults.copyWith(onboardingCompleted: true).hashCode, onboarded.hashCode);
    });

    test('value equality includes time windows', () {
      const window = TimeWindow(start: DayTime(22, 0), end: DayTime(7, 0), weekdays: {1});
      const a = WeitblickSettings(quietHours: [window]);
      const b = WeitblickSettings(quietHours: [window]);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a == const WeitblickSettings(), isFalse);
    });

    test('isQuiet checks all quiet windows', () {
      const s = WeitblickSettings(
        quietHours: [
          TimeWindow(start: DayTime(12, 0), end: DayTime(13, 0), weekdays: TimeWindow.everyDay),
        ],
      );
      expect(s.isQuiet(DateTime(2026, 12, 1, 12, 30)), isTrue);
      expect(s.isQuiet(DateTime(2026, 12, 1, 13)), isFalse);
    });
  });
}
