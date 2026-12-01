import 'package:material_ui/material_ui.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';

/// The app's texts plus the Material, Cupertino and widgets localizations of
/// `material_ui`.
///
/// `AppLocalizations.localizationsDelegates` lists the delegates of the
/// framework's built-in Material library, which the `material_ui` widgets do
/// not look up, so use this list instead.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates = [
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

/// The only language so far.
const Locale appLocale = Locale('de');
