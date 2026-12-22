import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// The app language: the system's, German or English.
///
/// The choices sit side by side and become a list when the space is too narrow
/// for them, for example with a large system text size.
class LanguagePicker extends StatelessWidget {
  /// Creates the picker.
  const new({required this.value, required this.onChanged, super.key});

  /// Width the choices need side by side at the default text size.
  static const double _rowWidth = 360;

  /// The selected language.
  final LanguagePreference value;

  /// Reports a newly picked language.
  final ValueChanged<LanguagePreference> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.weitblickColors;
    final choices = [
      (LanguagePreference.system, l10n.languageSystem),
      (LanguagePreference.de, l10n.languageGerman),
      (LanguagePreference.en, l10n.languageEnglish),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.settingLanguage, style: WeitblickTextStyles.bodySm.copyWith(color: colors.ink)),
        const SizedBox(height: WeitblickSpacing.space2),
        LayoutBuilder(
          builder: (context, constraints) {
            final fitsInRow =
                constraints.maxWidth >= MediaQuery.textScalerOf(context).scale(_rowWidth);
            if (fitsInRow) {
              return KeyboardFocusRing(
                child: SegmentedButton<LanguagePreference>(
                  showSelectedIcon: false,
                  segments: [
                    for (final (language, label) in choices)
                      ButtonSegment(value: language, label: Text(label)),
                  ],
                  selected: {value},
                  onSelectionChanged: (v) => onChanged(v.single),
                ),
              );
            }
            return RadioGroup<LanguagePreference>(
              groupValue: value,
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
              child: Column(
                children: [
                  for (final (language, label) in choices)
                    KeyboardFocusRing(
                      child: RadioListTile(
                        contentPadding: EdgeInsets.zero,
                        value: language,
                        title: Text(label),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
