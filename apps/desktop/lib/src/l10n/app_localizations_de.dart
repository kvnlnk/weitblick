// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Weitblick';

  @override
  String get owlLabel => 'Die Weitblick-Eule';

  @override
  String get trayOpen => 'Weitblick öffnen';

  @override
  String get trayBreakNow => 'Pause jetzt';

  @override
  String get trayOffHour => '1 Stunde aus';

  @override
  String get trayOffTomorrow => 'Bis morgen aus';

  @override
  String get trayResume => 'Fortsetzen';

  @override
  String get traySettings => 'Einstellungen';

  @override
  String get trayQuit => 'Beenden';

  @override
  String tooltipFocus(String time) {
    return 'Weitblick: noch $time bis zur Pause';
  }

  @override
  String tooltipOff(String time) {
    return 'Weitblick ist aus bis $time';
  }

  @override
  String get tooltipBreak => 'Weitblick: Zeit für Weitblick';

  @override
  String get tooltipResting => 'Weitblick: Deine Augen ruhen';

  @override
  String get tooltipQuiet => 'Weitblick: Ruhezeit';

  @override
  String get chipFocus => 'Fokus';

  @override
  String get chipOff => 'Aus';

  @override
  String get chipBreak => 'Pause';

  @override
  String get chipResting => 'Erholung';

  @override
  String get chipQuiet => 'Ruhezeit';

  @override
  String get subtitleFocus => 'Du bist im Fokus';

  @override
  String get subtitleBreak => 'Die Eule schaut schon raus.';

  @override
  String get subtitleResting => 'Deine Augen ruhen gerade';

  @override
  String get subtitleQuiet => 'Ruhezeit, keine Erinnerungen';

  @override
  String get untilBreakTitle => 'bis zur nächsten Pause';

  @override
  String nextBreakAt(String time, int seconds) {
    return 'um $time Uhr schaust du $seconds Sekunden in die Ferne.';
  }

  @override
  String get pausedTitle => 'bis dahin keine Erinnerungen';

  @override
  String get pausedBody => 'Danach zählt Weitblick wieder mit.';

  @override
  String get breakTitle => 'Pause läuft';

  @override
  String get breakBody => 'Schau auf etwas, das mindestens 6 Meter weg ist.';

  @override
  String get restingTitle => 'Deine Augen ruhen';

  @override
  String get restingBody => 'Wenn du zurück bist, beginnt ein neues Intervall.';

  @override
  String get quietTitle => 'Ruhezeit';

  @override
  String get quietBody => 'In deinen Ruhezeiten zählt Weitblick nicht mit.';

  @override
  String get ringLabel => 'Zeit bis zur nächsten Pause';

  @override
  String get ringLabelPaused => 'Erinnerungen wieder ab';

  @override
  String get startBreakNow => 'Pause jetzt starten';

  @override
  String get offOneHour => 'Erinnerungen 1 Stunde aus';

  @override
  String get resume => 'Fortsetzen';

  @override
  String get skip => 'Überspringen';

  @override
  String get snooze => 'In 5 Min. erinnern';

  @override
  String get openSettings => 'Einstellungen';

  @override
  String get statBreaksToday => 'Pausen heute';

  @override
  String get statScreenTime => 'Bildschirmzeit';

  @override
  String screenTimeValue(int hours, String minutes) {
    return '$hours:$minutes';
  }

  @override
  String get screenTimeUnit => 'Std.';

  @override
  String get cardTitle => 'Zeit für Weitblick';

  @override
  String cardBody(int seconds) {
    return 'Schau $seconds Sekunden auf etwas, das mindestens 6 Meter weg ist.';
  }

  @override
  String get cardDoneTitle => 'Gut gemacht';

  @override
  String cardDoneBody(int minutes) {
    return 'Weiter geht\'s in $minutes Minuten.';
  }

  @override
  String get cardProgressLabel => 'Restzeit der Pause';

  @override
  String get settingsTitle => 'Weitblick: Einstellungen';

  @override
  String get sectionRhythm => 'Rhythmus';

  @override
  String get settingInterval => 'Arbeitsintervall';

  @override
  String minutesValue(int minutes) {
    return '$minutes Min.';
  }

  @override
  String get settingBreakLength => 'Pausenlänge';

  @override
  String secondsValue(int seconds) {
    return '$seconds Sek.';
  }

  @override
  String get settingRestThreshold => 'Leerlauf zählt als Pause ab';

  @override
  String get sectionQuiet => 'Ruhezeiten';

  @override
  String get settingQuietEnabled => 'Ruhezeiten nutzen';

  @override
  String get settingQuietHint => 'In den Ruhezeiten zählt Weitblick nicht und erinnert nicht.';

  @override
  String get settingQuietFrom => 'Von';

  @override
  String get settingQuietTo => 'Bis';

  @override
  String get weekdayMon => 'Mo';

  @override
  String get weekdayTue => 'Di';

  @override
  String get weekdayWed => 'Mi';

  @override
  String get weekdayThu => 'Do';

  @override
  String get weekdayFri => 'Fr';

  @override
  String get weekdaySat => 'Sa';

  @override
  String get weekdaySun => 'So';

  @override
  String get sectionBehavior => 'Verhalten';

  @override
  String get settingAutostart => 'Mit dem System starten';

  @override
  String get settingFullscreen => 'Erinnerung bei Vollbild-Apps verschieben';

  @override
  String get settingFullscreenHint => 'Höchstens 10 Minuten.';

  @override
  String get settingSound => 'Ton bei der Erinnerung';

  @override
  String get sectionAppearance => 'Darstellung';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get settingLanguage => 'Sprache';

  @override
  String get languageSystem => 'Automatisch';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String get languageEnglish => 'English';

  @override
  String get sectionPairing => 'Handy koppeln (optional)';

  @override
  String get pairingBody =>
      'Gekoppelt zählt die Bildschirmzeit von PC und Handy zusammen. Weitblick funktioniert auch ohne.';

  @override
  String get comingSoon => 'kommt bald';

  @override
  String get sectionAbout => 'Über Weitblick';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutOwlFact => 'Eulen sind weitsichtig. Darum ist sie unser Maskottchen.';

  @override
  String get aboutPrivacy => 'Alle Daten bleiben auf diesem Gerät.';

  @override
  String aboutIdleBackend(String backend) {
    return 'Leerlauf-Erkennung: $backend';
  }

  @override
  String aboutLockBackend(String backend) {
    return 'Sperr-Erkennung: $backend';
  }

  @override
  String aboutFullscreenBackend(String backend) {
    return 'Vollbild-Erkennung: $backend';
  }

  @override
  String get aboutBackendNone => 'nicht verfügbar';

  @override
  String get aboutTechnicalDetails => 'Technische Details';

  @override
  String get aboutIdleMissing =>
      'Weitblick merkt nicht, wenn du nicht am Rechner bist, und zählt weiter.';

  @override
  String get aboutLockMissing => 'Weitblick merkt nicht, wenn du den Bildschirm sperrst.';

  @override
  String get aboutFullscreenMissing =>
      'Weitblick erkennt hier nicht jede Vollbild-App. Erinnerungen können darüber erscheinen.';

  @override
  String get aboutLicenses => 'Lizenzen anzeigen';

  @override
  String get welcomeTitle => 'Willkommen bei Weitblick';

  @override
  String get welcomeBody =>
      'Alle 20 Minuten erinnert dich Weitblick daran, 20 Sekunden auf etwas zu schauen, das mindestens 6 Meter weg ist. So ruhen sich deine Augen aus.';

  @override
  String get welcomeTray =>
      'Die Eule sitzt im Infobereich deiner Taskleiste. Wähle in ihrem Menü „Weitblick öffnen“.';

  @override
  String get welcomeSaveError =>
      'Weitblick konnte deine Einstellungen nicht speichern. Prüfe die Schreibrechte und versuche es erneut.';

  @override
  String get welcomeNoTray =>
      'Dein System zeigt kein Tray-Symbol an. Starte Weitblick einfach noch einmal, dann öffnet sich das Fenster.';

  @override
  String get welcomeTry => 'Pause ausprobieren';

  @override
  String get welcomeStart => 'Loslegen';
}
