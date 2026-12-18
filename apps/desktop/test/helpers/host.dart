import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';
import 'package:weitblick_desktop/src/ui/localization.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// Loads the real owl assets once, outside the fake-async zone of widget tests.
Future<OwlAssets> loadOwlAssetsForTest() {
  TestWidgetsFlutterBinding.ensureInitialized();
  return OwlAssets.load();
}

/// Wraps [child] in a themed, German app without a background of its own
/// (like the transparent popover and card windows). [textScale] simulates the
/// system text size (GNOME "large text" is 1.25).
Widget host(
  Widget child, {
  Brightness brightness = Brightness.light,
  bool disableAnimations = false,
  Alignment alignment = Alignment.topLeft,
  double textScale = 1,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: weitblickTheme(brightness),
  locale: const Locale('de'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: appLocalizationsDelegates,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(disableAnimations: disableAnimations, textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: Align(alignment: alignment, child: child),
);

/// Sets the test view to [size] at 1x, so goldens are one pixel per logical pixel.
void useView(WidgetTester tester, Size size) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// A golden backdrop: the window content on the theme's `surface`, so the
/// transparent window areas are visible in the PNG.
Widget backdrop(Widget child, {Brightness brightness = Brightness.light}) => ColoredBox(
  color: (brightness == Brightness.light ? WeitblickColors.light : WeitblickColors.dark).surface,
  child: child,
);
