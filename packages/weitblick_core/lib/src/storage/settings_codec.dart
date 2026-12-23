import 'package:weitblick_core/src/contracts/settings.dart';

/// Converts [WeitblickSettings] to JSON and back (schema version 1).
abstract final class SettingsCodec {
  /// Encodes [s].
  static Map<String, Object?> encode(WeitblickSettings s) => {
    'intervalSeconds': s.interval.inSeconds,
    'breakLengthSeconds': s.breakLength.inSeconds,
    'restThresholdSeconds': s.restThreshold.inSeconds,
    'quietHours': [for (final w in s.quietHours) _encodeWindow(w)],
    'activeHours': [for (final w in s.activeHours) _encodeWindow(w)],
    'postponeOnFullscreen': s.postponeOnFullscreen,
    'sound': s.sound,
    'theme': s.theme.name,
    'launchAtStartup': s.launchAtStartup,
    'language': s.language.name,
    'onboardingCompleted': s.onboardingCompleted,
  };

  /// Decodes [json]. Throws [FormatException] if it is malformed.
  ///
  /// `language` and `onboardingCompleted` were added later within version 1. A
  /// file without `onboardingCompleted` comes from an existing install, which
  /// must not see the welcome again.
  static WeitblickSettings decode(Map<String, Object?> json) => WeitblickSettings(
    interval: Duration(seconds: _int(json, 'intervalSeconds')),
    breakLength: Duration(seconds: _int(json, 'breakLengthSeconds')),
    restThreshold: Duration(seconds: _int(json, 'restThresholdSeconds')),
    quietHours: _windows(json, 'quietHours'),
    activeHours: _windows(json, 'activeHours'),
    postponeOnFullscreen: _bool(json, 'postponeOnFullscreen'),
    sound: _bool(json, 'sound'),
    theme: ThemePreference.values.byName(_string(json, 'theme')),
    launchAtStartup: _bool(json, 'launchAtStartup'),
    language: LanguagePreference.values.asNameMap()[json['language']] ?? LanguagePreference.system,
    onboardingCompleted:
        !json.containsKey('onboardingCompleted') || _bool(json, 'onboardingCompleted'),
  );

  static Map<String, Object?> _encodeWindow(TimeWindow w) => {
    'start': w.start.toString(),
    'end': w.end.toString(),
    'weekdays': w.weekdays.toList()..sort(),
  };

  static List<TimeWindow> _windows(Map<String, Object?> json, String key) {
    final list = json[key];
    if (list is! List<Object?>) throw FormatException('"$key" must be a list');
    return [
      for (final item in list)
        if (item is Map<String, Object?>)
          TimeWindow(
            start: _dayTime(_string(item, 'start')),
            end: _dayTime(_string(item, 'end')),
            weekdays: {for (final d in item['weekdays']! as List<Object?>) d! as int},
          )
        else
          throw FormatException('"$key" contains a non-object entry'),
    ];
  }

  static DayTime _dayTime(String value) {
    final parts = value.split(':');
    if (parts.length != 2) throw FormatException('Invalid time "$value"');
    return DayTime(int.parse(parts[0]), int.parse(parts[1]));
  }

  static int _int(Map<String, Object?> json, String key) =>
      json[key] is int ? json[key]! as int : throw FormatException('"$key" must be an int');

  static bool _bool(Map<String, Object?> json, String key) =>
      json[key] is bool ? json[key]! as bool : throw FormatException('"$key" must be a bool');

  static String _string(Map<String, Object?> json, String key) =>
      json[key] is String ? json[key]! as String : throw FormatException('"$key" must be a string');
}
