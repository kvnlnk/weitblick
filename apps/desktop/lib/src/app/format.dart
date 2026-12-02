/// Text formats for times shown in the desktop app.
abstract final class TimeFormat {
  /// Remaining time until the break, `MM:SS` (e.g. `07:36`); hours fold into
  /// the minutes. Rounded up to whole seconds, so `00:00` means "now".
  static String countdown(Duration d) {
    final seconds = _ceilSeconds(d);
    return '${_two(seconds ~/ 60)}:${_two(seconds % 60)}';
  }

  /// Remaining break time, `M:SS` (e.g. `0:14`).
  static String breakRemaining(Duration d) {
    final seconds = _ceilSeconds(d);
    return '${seconds ~/ 60}:${_two(seconds % 60)}';
  }

  /// Time of day, `HH:MM` (e.g. `15:12`).
  static String clock(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

  /// Hours and two-digit minutes of [d] (e.g. `(4, '52')`).
  static (int, String) hoursMinutes(Duration d) => (d.inHours, _two(d.inMinutes % 60));

  static int _ceilSeconds(Duration d) {
    if (d <= Duration.zero) return 0;
    const perSecond = Duration.microsecondsPerSecond;
    return (d.inMicroseconds + perSecond - 1) ~/ perSecond;
  }

  static String _two(int n) => n.toString().padLeft(2, '0');
}
