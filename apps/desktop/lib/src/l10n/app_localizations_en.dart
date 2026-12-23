// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Weitblick';

  @override
  String get owlLabel => 'The Weitblick owl';

  @override
  String get trayOpen => 'Open Weitblick';

  @override
  String get trayBreakNow => 'Take a break now';

  @override
  String get trayOffHour => 'Off for 1 hour';

  @override
  String get trayOffTomorrow => 'Off until tomorrow';

  @override
  String get trayResume => 'Resume';

  @override
  String get traySettings => 'Settings';

  @override
  String get trayQuit => 'Quit';

  @override
  String tooltipFocus(String time) {
    return 'Weitblick: $time until your break';
  }

  @override
  String tooltipOff(String time) {
    return 'Weitblick is off until $time';
  }

  @override
  String get tooltipBreak => 'Weitblick: Time to rest your eyes';

  @override
  String get tooltipResting => 'Weitblick: Your eyes are resting';

  @override
  String get tooltipQuiet => 'Weitblick: Quiet hours';

  @override
  String get chipFocus => 'Focus';

  @override
  String get chipOff => 'Off';

  @override
  String get chipBreak => 'Break';

  @override
  String get chipResting => 'Resting';

  @override
  String get chipQuiet => 'Quiet hours';

  @override
  String get subtitleFocus => 'You\'re in focus';

  @override
  String get subtitleBreak => 'The owl is already looking outside.';

  @override
  String get subtitleResting => 'Your eyes are resting';

  @override
  String get subtitleQuiet => 'Quiet hours, no reminders';

  @override
  String get untilBreakTitle => 'until your next break';

  @override
  String nextBreakAt(String time, int seconds) {
    return 'At $time, look into the distance for $seconds seconds.';
  }

  @override
  String get pausedTitle => 'no reminders until then';

  @override
  String get pausedBody => 'After that, Weitblick starts counting again.';

  @override
  String get breakTitle => 'Break in progress';

  @override
  String get breakBody => 'Look at something at least 6 meters (20 feet) away.';

  @override
  String get restingTitle => 'Your eyes are resting';

  @override
  String get restingBody => 'A new interval starts when you\'re back.';

  @override
  String get quietTitle => 'Quiet hours';

  @override
  String get quietBody => 'Weitblick doesn\'t count during your quiet hours.';

  @override
  String get ringLabel => 'Time until your next break';

  @override
  String get ringLabelPaused => 'Reminders back on at';

  @override
  String get startBreakNow => 'Start a break now';

  @override
  String get offOneHour => 'Reminders off for 1 hour';

  @override
  String get resume => 'Resume';

  @override
  String get skip => 'Skip';

  @override
  String get snooze => 'Remind me in 5 min';

  @override
  String get openSettings => 'Settings';

  @override
  String get statBreaksToday => 'Breaks today';

  @override
  String get statScreenTime => 'Screen time';

  @override
  String screenTimeValue(int hours, String minutes) {
    return '$hours:$minutes';
  }

  @override
  String get screenTimeUnit => 'hrs';

  @override
  String get cardTitle => 'Time to rest your eyes';

  @override
  String cardBody(int seconds) {
    return 'Look at something at least 6 meters (20 feet) away for $seconds seconds.';
  }

  @override
  String get cardDoneTitle => 'Well done';

  @override
  String cardDoneBody(int minutes) {
    return 'Next break in $minutes minutes.';
  }

  @override
  String get cardProgressLabel => 'Time left in your break';

  @override
  String get settingsTitle => 'Weitblick: Settings';

  @override
  String get sectionRhythm => 'Rhythm';

  @override
  String get settingInterval => 'Work interval';

  @override
  String minutesValue(int minutes) {
    return '$minutes min';
  }

  @override
  String get settingBreakLength => 'Break length';

  @override
  String secondsValue(int seconds) {
    return '$seconds sec';
  }

  @override
  String get settingRestThreshold => 'Idle time counts as a break after';

  @override
  String get sectionQuiet => 'Quiet hours';

  @override
  String get settingQuietEnabled => 'Use quiet hours';

  @override
  String get settingQuietHint => 'During quiet hours, Weitblick doesn\'t count or remind you.';

  @override
  String get settingQuietFrom => 'From';

  @override
  String get settingQuietTo => 'To';

  @override
  String get weekdayMon => 'Mon';

  @override
  String get weekdayTue => 'Tue';

  @override
  String get weekdayWed => 'Wed';

  @override
  String get weekdayThu => 'Thu';

  @override
  String get weekdayFri => 'Fri';

  @override
  String get weekdaySat => 'Sat';

  @override
  String get weekdaySun => 'Sun';

  @override
  String get sectionBehavior => 'Behavior';

  @override
  String get settingAutostart => 'Start with the system';

  @override
  String get settingFullscreen => 'Delay reminders during full-screen apps';

  @override
  String get settingFullscreenHint => 'By 10 minutes at most.';

  @override
  String get settingSound => 'Play a sound with reminders';

  @override
  String get sectionAppearance => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get settingLanguage => 'Language';

  @override
  String get languageSystem => 'Automatic';

  @override
  String get languageGerman => 'Deutsch';

  @override
  String get languageEnglish => 'English';

  @override
  String get sectionPairing => 'Pair your phone (optional)';

  @override
  String get pairingBody =>
      'When paired, screen time on your PC and phone is counted together. Weitblick works fine without it, too.';

  @override
  String get comingSoon => 'coming soon';

  @override
  String get sectionAbout => 'About Weitblick';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutOwlFact => 'Owls are farsighted. That\'s why one is our mascot.';

  @override
  String get aboutPrivacy => 'All data stays on this device.';

  @override
  String aboutIdleBackend(String backend) {
    return 'Idle detection: $backend';
  }

  @override
  String aboutLockBackend(String backend) {
    return 'Lock detection: $backend';
  }

  @override
  String aboutFullscreenBackend(String backend) {
    return 'Full-screen detection: $backend';
  }

  @override
  String get aboutBackendNone => 'not available';

  @override
  String get aboutTechnicalDetails => 'Technical details';

  @override
  String get aboutIdleMissing =>
      'Weitblick can\'t tell when you\'re away from your computer and keeps counting.';

  @override
  String get aboutLockMissing => 'Weitblick can\'t tell when you lock your screen.';

  @override
  String get aboutFullscreenMissing =>
      'Weitblick can\'t recognize every full-screen app here. Reminders may appear on top of one.';

  @override
  String get aboutLicenses => 'Show licenses';

  @override
  String get welcomeTitle => 'Welcome to Weitblick';

  @override
  String get welcomeBody =>
      'Every 20 minutes, Weitblick reminds you to look at something at least 6 meters (20 feet) away for 20 seconds. That gives your eyes a rest.';

  @override
  String get welcomeTray =>
      'Find the owl in your system tray and choose “Open Weitblick” from its menu.';

  @override
  String get welcomeSaveError =>
      'Weitblick couldn’t save your settings. Check your write permissions and try again.';

  @override
  String get welcomeNoTray =>
      'Your system doesn\'t show a tray icon. Just start Weitblick again to open its window.';

  @override
  String get welcomeTry => 'Try a break';

  @override
  String get welcomeStart => 'Get started';
}
