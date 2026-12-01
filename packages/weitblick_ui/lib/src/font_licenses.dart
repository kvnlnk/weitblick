import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:weitblick_ui/src/tokens.g.dart';

/// Bundled font families and the asset folder holding their OFL license.
const Map<String, String> bundledFontLicenseFolders = {
  WeitblickFonts.display: 'bricolage_grotesque',
  WeitblickFonts.sans: 'atkinson_hyperlegible_next',
  WeitblickFonts.mono: 'atkinson_hyperlegible_mono',
};

/// Asset key of the OFL license of the font in [folder].
String fontLicenseAsset(String folder) =>
    'packages/${WeitblickFonts.package}/assets/fonts/$folder/OFL.txt';

/// Adds the SIL Open Font License of every bundled font to the [LicenseRegistry].
///
/// Call once at app start so the fonts appear on the licenses page.
void registerWeitblickFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final MapEntry(key: family, value: folder) in bundledFontLicenseFolders.entries) {
      final text = await rootBundle.loadString(fontLicenseAsset(folder));
      yield LicenseEntryWithLineBreaks([family], text);
    }
  });
}
