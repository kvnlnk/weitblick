import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

/// Local time of day without a date, minute precision.
@immutable
final class DayTime implements Comparable<DayTime> {
  /// Creates a time of day. [hour] 0..23, [minute] 0..59.
  const new(this.hour, this.minute)
    : assert(hour >= 0 && hour < 24, 'hour must be 0..23'),
      assert(minute >= 0 && minute < 60, 'minute must be 0..59');

  /// Time of day of [t].
  new of(DateTime t) : this(t.hour, t.minute);

  /// Hour 0..23.
  final int hour;

  /// Minute 0..59.
  final int minute;

  /// Minutes since midnight.
  int get minutesOfDay => hour * 60 + minute;

  @override
  int compareTo(DayTime other) => minutesOfDay.compareTo(other.minutesOfDay);

  /// Earlier than [other].
  bool operator <(DayTime other) => minutesOfDay < other.minutesOfDay;

  /// Earlier than or equal to [other].
  bool operator <=(DayTime other) => minutesOfDay <= other.minutesOfDay;

  /// Later than [other].
  bool operator >(DayTime other) => minutesOfDay > other.minutesOfDay;

  /// Later than or equal to [other].
  bool operator >=(DayTime other) => minutesOfDay >= other.minutesOfDay;

  @override
  bool operator ==(Object other) =>
      other is DayTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  /// Formatted as `HH:MM`.
  @override
  String toString() => '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
}

/// Recurring time window on certain weekdays, e.g. quiet hours
/// "22:00 to 07:00, every day" or active hours "08:00 to 18:00, Mon to Fri".
@immutable
final class TimeWindow {
  /// Creates a window.
  ///
  /// [weekdays] uses `DateTime.monday` (1) to `DateTime.sunday` (7) and refers
  /// to the day the window **starts**. If [end] is before [start], the window
  /// spans midnight. If both are equal, it covers the whole day.
  const new({required this.start, required this.end, required this.weekdays});

  /// Start (inclusive).
  final DayTime start;

  /// End (exclusive).
  final DayTime end;

  /// Weekdays the window starts on (1 = Monday … 7 = Sunday). Must not be
  /// mutated after construction.
  final Set<int> weekdays;

  /// All seven weekdays.
  static const Set<int> everyDay = {1, 2, 3, 4, 5, 6, 7};

  /// Monday to Friday.
  static const Set<int> workdays = {1, 2, 3, 4, 5};

  /// Whether [t] lies inside this window.
  bool contains(DateTime t) {
    final now = DayTime.of(t);
    if (start == end) return weekdays.contains(t.weekday);
    if (start < end) {
      return weekdays.contains(t.weekday) && now >= start && now < end;
    }
    // Spans midnight: the evening part belongs to today, the morning part to
    // the previous day.
    if (now >= start) return weekdays.contains(t.weekday);
    if (now < end) return weekdays.contains(_previousWeekday(t.weekday));
    return false;
  }

  static int _previousWeekday(int weekday) => weekday == 1 ? 7 : weekday - 1;

  @override
  bool operator ==(Object other) =>
      other is TimeWindow &&
      other.start == start &&
      other.end == end &&
      const SetEquality<int>().equals(other.weekdays, weekdays);

  @override
  int get hashCode => Object.hash(start, end, Object.hashAllUnordered(weekdays));

  @override
  String toString() => 'TimeWindow($start-$end, ${weekdays.toList()..sort()})';
}

/// App appearance.
enum ThemePreference {
  /// Follow the system.
  system,

  /// Always light.
  light,

  /// Always dark.
  dark,
}

/// App language.
enum LanguagePreference {
  /// Follow the system.
  system,

  /// Always German.
  de,

  /// Always English.
  en,
}

/// All Weitblick settings. Immutable; change them via [copyWith].
///
/// The constructors stay `const`, so the lists and sets passed in are stored
/// as given. Callers must not mutate them afterwards; build new ones instead.
@immutable
final class WeitblickSettings {
  /// Creates settings. Without arguments: the defaults.
  const new({
    this.interval = const Duration(minutes: 20),
    this.breakLength = const Duration(seconds: 20),
    this.restThreshold = const Duration(minutes: 5),
    this.quietHours = const [],
    this.activeHours = const [
      TimeWindow(start: DayTime(8, 0), end: DayTime(18, 0), weekdays: TimeWindow.workdays),
    ],
    this.postponeOnFullscreen = true,
    this.sound = true,
    this.theme = ThemePreference.system,
    this.launchAtStartup = true,
    this.language = LanguagePreference.system,
    this.onboardingCompleted = false,
  });

  /// Lower bound of [interval].
  static const intervalMin = Duration(minutes: 15);

  /// Upper bound of [interval].
  static const intervalMax = Duration(minutes: 60);

  /// Lower bound of [breakLength].
  static const breakLengthMin = Duration(seconds: 10);

  /// Upper bound of [breakLength].
  static const breakLengthMax = Duration(seconds: 60);

  /// Lower bound of [restThreshold].
  static const restThresholdMin = Duration(minutes: 2);

  /// Upper bound of [restThreshold].
  static const restThresholdMax = Duration(minutes: 30);

  /// Work interval, default 20 min (15..60).
  final Duration interval;

  /// Break length, default 20 s (10..60).
  final Duration breakLength;

  /// Idle time from which the user counts as rested, default 5 min (2..30).
  final Duration restThreshold;

  /// Quiet hours: nothing is counted and there are no reminders.
  final List<TimeWindow> quietHours;

  /// Active hours. On iOS, reminders are only scheduled inside them.
  final List<TimeWindow> activeHours;

  /// Postpone a break by at most 10 minutes while a fullscreen app is active.
  final bool postponeOnFullscreen;

  /// Play a sound with the reminder.
  final bool sound;

  /// Appearance.
  final ThemePreference theme;

  /// Start with the system (desktop).
  final bool launchAtStartup;

  /// App language.
  final LanguagePreference language;

  /// Whether the user has finished the first-run welcome.
  final bool onboardingCompleted;

  // Pairing (`pairing`) is added in phase 2 (T09) with its own contract PR.

  /// Whether [t] lies inside quiet hours.
  bool isQuiet(DateTime t) => quietHours.any((w) => w.contains(t));

  /// Copy with every duration forced into its allowed range.
  WeitblickSettings clamped() => copyWith(
    interval: _clamp(interval, intervalMin, intervalMax),
    breakLength: _clamp(breakLength, breakLengthMin, breakLengthMax),
    restThreshold: _clamp(restThreshold, restThresholdMin, restThresholdMax),
  );

  static Duration _clamp(Duration v, Duration min, Duration max) =>
      v < min ? min : (v > max ? max : v);

  /// Copy with changed fields.
  WeitblickSettings copyWith({
    Duration? interval,
    Duration? breakLength,
    Duration? restThreshold,
    List<TimeWindow>? quietHours,
    List<TimeWindow>? activeHours,
    bool? postponeOnFullscreen,
    bool? sound,
    ThemePreference? theme,
    bool? launchAtStartup,
    LanguagePreference? language,
    bool? onboardingCompleted,
  }) => WeitblickSettings(
    interval: interval ?? this.interval,
    breakLength: breakLength ?? this.breakLength,
    restThreshold: restThreshold ?? this.restThreshold,
    quietHours: quietHours ?? this.quietHours,
    activeHours: activeHours ?? this.activeHours,
    postponeOnFullscreen: postponeOnFullscreen ?? this.postponeOnFullscreen,
    sound: sound ?? this.sound,
    theme: theme ?? this.theme,
    launchAtStartup: launchAtStartup ?? this.launchAtStartup,
    language: language ?? this.language,
    onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
  );

  @override
  bool operator ==(Object other) =>
      other is WeitblickSettings &&
      other.interval == interval &&
      other.breakLength == breakLength &&
      other.restThreshold == restThreshold &&
      const ListEquality<TimeWindow>().equals(other.quietHours, quietHours) &&
      const ListEquality<TimeWindow>().equals(other.activeHours, activeHours) &&
      other.postponeOnFullscreen == postponeOnFullscreen &&
      other.sound == sound &&
      other.theme == theme &&
      other.launchAtStartup == launchAtStartup &&
      other.language == language &&
      other.onboardingCompleted == onboardingCompleted;

  @override
  int get hashCode => Object.hash(
    interval,
    breakLength,
    restThreshold,
    Object.hashAll(quietHours),
    Object.hashAll(activeHours),
    postponeOnFullscreen,
    sound,
    theme,
    launchAtStartup,
    language,
    onboardingCompleted,
  );

  @override
  String toString() =>
      'WeitblickSettings(interval: $interval, break: $breakLength, rest: $restThreshold, '
      'quiet: $quietHours, active: $activeHours, fullscreen: $postponeOnFullscreen, '
      'sound: $sound, theme: $theme, autostart: $launchAtStartup, '
      'language: $language, onboarded: $onboardingCompleted)';
}

/// Loads and stores [WeitblickSettings] locally.
abstract interface class SettingsRepository {
  /// Loads the settings. Returns the defaults if nothing was stored yet.
  Future<WeitblickSettings> load();

  /// Stores the settings and reports them via [watch].
  Future<void> save(WeitblickSettings s);

  /// Reports every saved change (broadcast, no initial value).
  Stream<WeitblickSettings> watch();
}
