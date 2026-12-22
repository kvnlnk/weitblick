import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('de'), Locale('en')];

  /// Name of the app.
  ///
  /// In de, this message translates to:
  /// **'Weitblick'**
  String get appTitle;

  /// Screen reader label of the owl.
  ///
  /// In de, this message translates to:
  /// **'Die Weitblick-Eule'**
  String get owlLabel;

  /// Tray menu: opens the popover (Linux panels report no icon clicks).
  ///
  /// In de, this message translates to:
  /// **'Weitblick öffnen'**
  String get trayOpen;

  /// Tray menu: start a break now.
  ///
  /// In de, this message translates to:
  /// **'Pause jetzt'**
  String get trayBreakNow;

  /// Tray menu: reminders off for one hour. Never call this a pause: 'Pause' is only the 20-second eye break.
  ///
  /// In de, this message translates to:
  /// **'1 Stunde aus'**
  String get trayOffHour;

  /// Tray menu: reminders off until tomorrow morning.
  ///
  /// In de, this message translates to:
  /// **'Bis morgen aus'**
  String get trayOffTomorrow;

  /// Tray menu: switch the reminders back on.
  ///
  /// In de, this message translates to:
  /// **'Fortsetzen'**
  String get trayResume;

  /// Tray menu: open the settings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get traySettings;

  /// Tray menu: quit the app.
  ///
  /// In de, this message translates to:
  /// **'Beenden'**
  String get trayQuit;

  /// Tray tooltip while counting.
  ///
  /// In de, this message translates to:
  /// **'Weitblick: noch {time} bis zur Pause'**
  String tooltipFocus(String time);

  /// Tray tooltip while the reminders are off.
  ///
  /// In de, this message translates to:
  /// **'Weitblick ist aus bis {time}'**
  String tooltipOff(String time);

  /// Tray tooltip during a break.
  ///
  /// In de, this message translates to:
  /// **'Weitblick: Zeit für Weitblick'**
  String get tooltipBreak;

  /// Tray tooltip while the user is away.
  ///
  /// In de, this message translates to:
  /// **'Weitblick: Deine Augen ruhen'**
  String get tooltipResting;

  /// Tray tooltip during quiet hours.
  ///
  /// In de, this message translates to:
  /// **'Weitblick: Ruhezeit'**
  String get tooltipQuiet;

  /// Status chip: counting.
  ///
  /// In de, this message translates to:
  /// **'Fokus'**
  String get chipFocus;

  /// Status chip: reminders switched off by the user.
  ///
  /// In de, this message translates to:
  /// **'Aus'**
  String get chipOff;

  /// Status chip: break running.
  ///
  /// In de, this message translates to:
  /// **'Pause'**
  String get chipBreak;

  /// Status chip: user is away.
  ///
  /// In de, this message translates to:
  /// **'Erholung'**
  String get chipResting;

  /// Status chip: quiet hours.
  ///
  /// In de, this message translates to:
  /// **'Ruhezeit'**
  String get chipQuiet;

  /// Popover header subtitle while counting.
  ///
  /// In de, this message translates to:
  /// **'Du bist im Fokus'**
  String get subtitleFocus;

  /// Popover header subtitle during a break.
  ///
  /// In de, this message translates to:
  /// **'Die Eule schaut schon raus.'**
  String get subtitleBreak;

  /// Popover header subtitle while the user is away.
  ///
  /// In de, this message translates to:
  /// **'Deine Augen ruhen gerade'**
  String get subtitleResting;

  /// Popover header subtitle during quiet hours.
  ///
  /// In de, this message translates to:
  /// **'Ruhezeit, keine Erinnerungen'**
  String get subtitleQuiet;

  /// Popover: label next to the remaining time.
  ///
  /// In de, this message translates to:
  /// **'bis zur nächsten Pause'**
  String get untilBreakTitle;

  /// Popover: when the next break is due.
  ///
  /// In de, this message translates to:
  /// **'um {time} Uhr schaust du {seconds} Sekunden in die Ferne.'**
  String nextBreakAt(String time, int seconds);

  /// Popover: reminders off, label next to the time they come back (in the ring).
  ///
  /// In de, this message translates to:
  /// **'bis dahin keine Erinnerungen'**
  String get pausedTitle;

  /// Popover: paused state text.
  ///
  /// In de, this message translates to:
  /// **'Danach zählt Weitblick wieder mit.'**
  String get pausedBody;

  /// Popover: break running title.
  ///
  /// In de, this message translates to:
  /// **'Pause läuft'**
  String get breakTitle;

  /// Popover: break running text.
  ///
  /// In de, this message translates to:
  /// **'Schau auf etwas, das mindestens 6 Meter weg ist.'**
  String get breakBody;

  /// Popover: away state title.
  ///
  /// In de, this message translates to:
  /// **'Deine Augen ruhen'**
  String get restingTitle;

  /// Popover: away state text.
  ///
  /// In de, this message translates to:
  /// **'Wenn du zurück bist, beginnt ein neues Intervall.'**
  String get restingBody;

  /// Popover: quiet hours title.
  ///
  /// In de, this message translates to:
  /// **'Ruhezeit'**
  String get quietTitle;

  /// Popover: quiet hours text.
  ///
  /// In de, this message translates to:
  /// **'In deinen Ruhezeiten zählt Weitblick nicht mit.'**
  String get quietBody;

  /// Screen reader label of the progress ring.
  ///
  /// In de, this message translates to:
  /// **'Zeit bis zur nächsten Pause'**
  String get ringLabel;

  /// Screen reader label of the ring while the reminders are off; its value is the time they come back.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen wieder ab'**
  String get ringLabelPaused;

  /// Button: start a break now.
  ///
  /// In de, this message translates to:
  /// **'Pause jetzt starten'**
  String get startBreakNow;

  /// Button: reminders off for an hour. Never call this a pause: 'Pause' is only the 20-second eye break.
  ///
  /// In de, this message translates to:
  /// **'Erinnerungen 1 Stunde aus'**
  String get offOneHour;

  /// Button: switch the reminders back on.
  ///
  /// In de, this message translates to:
  /// **'Fortsetzen'**
  String get resume;

  /// Button: skip the break.
  ///
  /// In de, this message translates to:
  /// **'Überspringen'**
  String get skip;

  /// Button: remind again in five minutes.
  ///
  /// In de, this message translates to:
  /// **'In 5 Min. erinnern'**
  String get snooze;

  /// Popover footer link to the settings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get openSettings;

  /// Popover tile: breaks done today.
  ///
  /// In de, this message translates to:
  /// **'Pausen heute'**
  String get statBreaksToday;

  /// Popover tile: screen time today.
  ///
  /// In de, this message translates to:
  /// **'Bildschirmzeit'**
  String get statScreenTime;

  /// Screen time, hours and two-digit minutes.
  ///
  /// In de, this message translates to:
  /// **'{hours}:{minutes}'**
  String screenTimeValue(int hours, String minutes);

  /// Unit after the screen time (hours).
  ///
  /// In de, this message translates to:
  /// **'Std.'**
  String get screenTimeUnit;

  /// Break card title.
  ///
  /// In de, this message translates to:
  /// **'Zeit für Weitblick'**
  String get cardTitle;

  /// Break card text.
  ///
  /// In de, this message translates to:
  /// **'Schau {seconds} Sekunden auf etwas, das mindestens 6 Meter weg ist.'**
  String cardBody(int seconds);

  /// Break card title after the break.
  ///
  /// In de, this message translates to:
  /// **'Gut gemacht'**
  String get cardDoneTitle;

  /// Break card text after the break.
  ///
  /// In de, this message translates to:
  /// **'Weiter geht\'s in {minutes} Minuten.'**
  String cardDoneBody(int minutes);

  /// Screen reader label of the break progress bar.
  ///
  /// In de, this message translates to:
  /// **'Restzeit der Pause'**
  String get cardProgressLabel;

  /// Settings window title.
  ///
  /// In de, this message translates to:
  /// **'Weitblick: Einstellungen'**
  String get settingsTitle;

  /// Settings section.
  ///
  /// In de, this message translates to:
  /// **'Rhythmus'**
  String get sectionRhythm;

  /// Setting: work interval.
  ///
  /// In de, this message translates to:
  /// **'Arbeitsintervall'**
  String get settingInterval;

  /// A number of minutes.
  ///
  /// In de, this message translates to:
  /// **'{minutes} Min.'**
  String minutesValue(int minutes);

  /// Setting: break length.
  ///
  /// In de, this message translates to:
  /// **'Pausenlänge'**
  String get settingBreakLength;

  /// A number of seconds.
  ///
  /// In de, this message translates to:
  /// **'{seconds} Sek.'**
  String secondsValue(int seconds);

  /// Setting: idle time that counts as rest.
  ///
  /// In de, this message translates to:
  /// **'Leerlauf zählt als Pause ab'**
  String get settingRestThreshold;

  /// Settings section.
  ///
  /// In de, this message translates to:
  /// **'Ruhezeiten'**
  String get sectionQuiet;

  /// Setting: quiet hours on or off.
  ///
  /// In de, this message translates to:
  /// **'Ruhezeiten nutzen'**
  String get settingQuietEnabled;

  /// Settings: explains quiet hours.
  ///
  /// In de, this message translates to:
  /// **'In den Ruhezeiten zählt Weitblick nicht und erinnert nicht.'**
  String get settingQuietHint;

  /// Quiet hours start.
  ///
  /// In de, this message translates to:
  /// **'Von'**
  String get settingQuietFrom;

  /// Quiet hours end.
  ///
  /// In de, this message translates to:
  /// **'Bis'**
  String get settingQuietTo;

  /// Short weekday.
  ///
  /// In de, this message translates to:
  /// **'Mo'**
  String get weekdayMon;

  /// Short weekday.
  ///
  /// In de, this message translates to:
  /// **'Di'**
  String get weekdayTue;

  /// Short weekday.
  ///
  /// In de, this message translates to:
  /// **'Mi'**
  String get weekdayWed;

  /// Short weekday.
  ///
  /// In de, this message translates to:
  /// **'Do'**
  String get weekdayThu;

  /// Short weekday.
  ///
  /// In de, this message translates to:
  /// **'Fr'**
  String get weekdayFri;

  /// Short weekday.
  ///
  /// In de, this message translates to:
  /// **'Sa'**
  String get weekdaySat;

  /// Short weekday.
  ///
  /// In de, this message translates to:
  /// **'So'**
  String get weekdaySun;

  /// Settings section.
  ///
  /// In de, this message translates to:
  /// **'Verhalten'**
  String get sectionBehavior;

  /// Setting: launch at login.
  ///
  /// In de, this message translates to:
  /// **'Mit dem System starten'**
  String get settingAutostart;

  /// Setting: postpone during fullscreen apps.
  ///
  /// In de, this message translates to:
  /// **'Erinnerung bei Vollbild-Apps verschieben'**
  String get settingFullscreen;

  /// Setting hint: postpone limit.
  ///
  /// In de, this message translates to:
  /// **'Höchstens 10 Minuten.'**
  String get settingFullscreenHint;

  /// Setting: play a sound with the reminder.
  ///
  /// In de, this message translates to:
  /// **'Ton bei der Erinnerung'**
  String get settingSound;

  /// Settings section.
  ///
  /// In de, this message translates to:
  /// **'Darstellung'**
  String get sectionAppearance;

  /// Theme: follow the system.
  ///
  /// In de, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// Theme: light.
  ///
  /// In de, this message translates to:
  /// **'Hell'**
  String get themeLight;

  /// Theme: dark.
  ///
  /// In de, this message translates to:
  /// **'Dunkel'**
  String get themeDark;

  /// Setting: language of the app.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get settingLanguage;

  /// Language: follow the system.
  ///
  /// In de, this message translates to:
  /// **'Automatisch'**
  String get languageSystem;

  /// Language: German. Always in its own language.
  ///
  /// In de, this message translates to:
  /// **'Deutsch'**
  String get languageGerman;

  /// Language: English. Always in its own language.
  ///
  /// In de, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Settings section.
  ///
  /// In de, this message translates to:
  /// **'Handy koppeln (optional)'**
  String get sectionPairing;

  /// Settings: explains pairing.
  ///
  /// In de, this message translates to:
  /// **'Gekoppelt zählt die Bildschirmzeit von PC und Handy zusammen. Weitblick funktioniert auch ohne.'**
  String get pairingBody;

  /// Hint: feature arrives later.
  ///
  /// In de, this message translates to:
  /// **'kommt bald'**
  String get comingSoon;

  /// Settings section.
  ///
  /// In de, this message translates to:
  /// **'Über Weitblick'**
  String get sectionAbout;

  /// App version.
  ///
  /// In de, this message translates to:
  /// **'Version {version}'**
  String aboutVersion(String version);

  /// The owl fact, told once.
  ///
  /// In de, this message translates to:
  /// **'Eulen sind weitsichtig. Darum ist sie unser Maskottchen.'**
  String get aboutOwlFact;

  /// Privacy note.
  ///
  /// In de, this message translates to:
  /// **'Alle Daten bleiben auf diesem Gerät.'**
  String get aboutPrivacy;

  /// Which idle backend is in use.
  ///
  /// In de, this message translates to:
  /// **'Leerlauf-Erkennung: {backend}'**
  String aboutIdleBackend(String backend);

  /// Which lock backend is in use.
  ///
  /// In de, this message translates to:
  /// **'Sperr-Erkennung: {backend}'**
  String aboutLockBackend(String backend);

  /// Which fullscreen backend is in use.
  ///
  /// In de, this message translates to:
  /// **'Vollbild-Erkennung: {backend}'**
  String aboutFullscreenBackend(String backend);

  /// No backend answers.
  ///
  /// In de, this message translates to:
  /// **'nicht verfügbar'**
  String get aboutBackendNone;

  /// Collapsible row with the idle and lock backends.
  ///
  /// In de, this message translates to:
  /// **'Technische Details'**
  String get aboutTechnicalDetails;

  /// Consequence when no idle backend answers.
  ///
  /// In de, this message translates to:
  /// **'Weitblick merkt nicht, wenn du nicht am Rechner bist, und zählt weiter.'**
  String get aboutIdleMissing;

  /// Consequence when no lock backend answers.
  ///
  /// In de, this message translates to:
  /// **'Weitblick merkt nicht, wenn du den Bildschirm sperrst.'**
  String get aboutLockMissing;

  /// Consequence when no fullscreen backend answers.
  ///
  /// In de, this message translates to:
  /// **'Weitblick erkennt hier nicht jede Vollbild-App. Erinnerungen können darüber erscheinen.'**
  String get aboutFullscreenMissing;

  /// Button: show licenses.
  ///
  /// In de, this message translates to:
  /// **'Lizenzen anzeigen'**
  String get aboutLicenses;

  /// Welcome window title on the first start.
  ///
  /// In de, this message translates to:
  /// **'Willkommen bei Weitblick'**
  String get welcomeTitle;

  /// Welcome: explains the 20-20-20 rule.
  ///
  /// In de, this message translates to:
  /// **'Alle 20 Minuten erinnert dich Weitblick daran, 20 Sekunden auf etwas zu schauen, das mindestens 6 Meter weg ist. So ruhen sich deine Augen aus.'**
  String get welcomeBody;

  /// Welcome: where to find the app when the system has a tray.
  ///
  /// In de, this message translates to:
  /// **'Die Eule sitzt im Infobereich deiner Taskleiste. Wähle in ihrem Menü „Weitblick öffnen“.'**
  String get welcomeTray;

  /// First-run settings could not be written. The user can retry.
  ///
  /// In de, this message translates to:
  /// **'Weitblick konnte deine Einstellungen nicht speichern. Prüfe die Schreibrechte und versuche es erneut.'**
  String get welcomeSaveError;

  /// Welcome: how to reopen the app when the system has no tray.
  ///
  /// In de, this message translates to:
  /// **'Dein System zeigt kein Tray-Symbol an. Starte Weitblick einfach noch einmal, dann öffnet sich das Fenster.'**
  String get welcomeNoTray;

  /// Welcome button: start a first break.
  ///
  /// In de, this message translates to:
  /// **'Pause ausprobieren'**
  String get welcomeTry;

  /// Welcome button: close the welcome and start counting.
  ///
  /// In de, this message translates to:
  /// **'Loslegen'**
  String get welcomeStart;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['de', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
