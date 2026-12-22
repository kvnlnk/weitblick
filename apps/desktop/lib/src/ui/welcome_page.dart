import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';
import 'package:weitblick_desktop/src/ui/language_picker.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// The first-start page: what Weitblick does, where it lives and the two
/// choices worth making right away.
class WelcomePage extends StatelessWidget {
  /// Creates the page.
  const new({
    required this.settings,
    required this.onChanged,
    required this.onStart,
    required this.onTryBreak,
    required this.traySupported,
    super.key,
    this.owlAssets,
    this.saving = false,
    this.saveFailed = false,
  });

  /// Disable input while preferences are applied.
  final bool saving;

  /// Offer a retry when the initial settings could not be saved.
  final bool saveFailed;

  /// The current draft.
  final WeitblickSettings settings;

  /// Previews changed settings until the user confirms.
  final ValueChanged<WeitblickSettings> onChanged;

  /// Finishes the welcome and starts counting.
  final VoidCallback onStart;

  /// Shows a break right away.
  final VoidCallback onTryBreak;

  /// Whether the desktop shows tray icons; decides which hint is shown.
  final bool traySupported;

  /// Preloaded owl assets (tests); loaded from the bundle if `null`.
  final OwlAssets? owlAssets;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.weitblickColors;

    final intro = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: colors.sky,
            borderRadius: BorderRadius.circular(WeitblickRadii.md),
          ),
          child: Padding(
            padding: const EdgeInsets.all(WeitblickSpacing.space4),
            child: Center(
              child: OwlSprite.pose(
                OwlPose.far,
                size: 80,
                semanticLabel: l10n.owlLabel,
                assets: owlAssets,
              ),
            ),
          ),
        ),
        const SizedBox(height: WeitblickSpacing.space6),
        Semantics(
          header: true,
          child: Text(
            l10n.welcomeTitle,
            style: WeitblickTextStyles.title.copyWith(color: colors.ink),
          ),
        ),
        const SizedBox(height: WeitblickSpacing.space2),
        Text(l10n.welcomeBody, style: WeitblickTextStyles.body.copyWith(color: colors.ink)),
        const SizedBox(height: WeitblickSpacing.space2),
        Text(
          traySupported ? l10n.welcomeTray : l10n.welcomeNoTray,
          style: WeitblickTextStyles.bodySm.copyWith(color: colors.inkMuted),
        ),
        const SizedBox(height: WeitblickSpacing.space4),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(WeitblickSpacing.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LanguagePicker(
                  value: settings.language,
                  onChanged: (v) => onChanged(settings.copyWith(language: v)),
                ),
                const SizedBox(height: WeitblickSpacing.space2),
                KeyboardFocusRing(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(l10n.settingAutostart),
                    value: settings.launchAtStartup,
                    onChanged: (v) => onChanged(settings.copyWith(launchAtStartup: v)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );

    final actions = OverflowBar(
      alignment: MainAxisAlignment.end,
      overflowAlignment: OverflowBarAlignment.end,
      spacing: WeitblickSpacing.space2,
      overflowSpacing: WeitblickSpacing.space2,
      children: [
        OutlinedButton(onPressed: onTryBreak, child: Text(l10n.welcomeTry)),
        FilledButton(onPressed: onStart, child: Text(l10n.welcomeStart)),
      ],
    );

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: FocusRingReveal(
            child: ConstrainedBox(
              // The actions sit at the bottom of the window; longer content scrolls.
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.all(WeitblickSpacing.space6),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ExcludeFocus(
                      excluding: saving,
                      child: AbsorbPointer(absorbing: saving, child: intro),
                    ),
                    if (saveFailed)
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          l10n.welcomeSaveError,
                          style: WeitblickTextStyles.bodySm.copyWith(color: colors.danger),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: WeitblickSpacing.space4),
                      child: saving ? const LinearProgressIndicator() : actions,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
