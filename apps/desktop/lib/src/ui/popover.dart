import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/format.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';
import 'package:weitblick_desktop/src/ui/flush_text_button.dart';
import 'package:weitblick_desktop/src/ui/surface_card.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// The tray popover (D2): state, countdown, quick actions and today's numbers.
class TrayPopover extends StatelessWidget {
  /// Creates the popover.
  const new({
    required this.state,
    required this.today,
    required this.now,
    required this.breakLength,
    required this.onStartBreak,
    required this.onPauseHour,
    required this.onResume,
    required this.onSkip,
    required this.onOpenSettings,
    super.key,
    this.owlAssets,
  });

  /// Content width from design/screens.md D2.
  static const double width = 340;

  /// The engine state to show.
  final EngineState state;

  /// Today's statistics.
  final DayStats today;

  /// The current time (for "um 14:20 Uhr").
  final DateTime now;

  /// Configured break length (for "20 Sekunden").
  final Duration breakLength;

  /// "Pause jetzt starten".
  final VoidCallback onStartBreak;

  /// "Für 1 Stunde pausieren" (not during a break).
  final VoidCallback onPauseHour;

  /// "Fortsetzen".
  final VoidCallback onResume;

  /// "Überspringen" while a break runs.
  final VoidCallback onSkip;

  /// The "Einstellungen" link.
  final VoidCallback onOpenSettings;

  /// Preloaded owl assets (tests); loaded from the bundle if `null`.
  final OwlAssets? owlAssets;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.weitblickColors;
    final phase = state.phase;
    final inBreak = phase == EnginePhase.inBreak;

    // Paused has no subtitle: chip and ring already say it.
    final (chip, tone, subtitle) = switch (phase) {
      EnginePhase.focusing => (l10n.chipFocus, WeitblickChipTone.focus, l10n.subtitleFocus),
      EnginePhase.inBreak => (l10n.chipBreak, WeitblickChipTone.breakTime, l10n.subtitleBreak),
      EnginePhase.paused => (l10n.chipPaused, WeitblickChipTone.neutral, null),
      EnginePhase.resting => (l10n.chipResting, WeitblickChipTone.neutral, l10n.subtitleResting),
      EnginePhase.quietHours => (l10n.chipQuiet, WeitblickChipTone.neutral, l10n.subtitleQuiet),
    };

    final owl = switch (phase) {
      EnginePhase.inBreak when state.breakAnimation != null => OwlSprite.animation(
        state.breakAnimation!,
        size: 40,
        semanticLabel: l10n.owlLabel,
        assets: owlAssets,
      ),
      EnginePhase.focusing => OwlSprite.pose(
        OwlPose.focus,
        size: 40,
        semanticLabel: l10n.owlLabel,
        assets: owlAssets,
      ),
      _ => OwlSprite.pose(OwlPose.blink, size: 40, semanticLabel: l10n.owlLabel, assets: owlAssets),
    };

    final header = Row(
      children: [
        owl,
        const SizedBox(width: WeitblickSpacing.space3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.appTitle, style: WeitblickTextStyles.heading.copyWith(color: colors.ink)),
              if (subtitle != null)
                Text(subtitle, style: WeitblickTextStyles.bodySm.copyWith(color: colors.inkMuted)),
            ],
          ),
        ),
        const SizedBox(width: WeitblickSpacing.space2),
        WeitblickChip(label: chip, tone: tone),
      ],
    );

    final (title, body) = switch (phase) {
      EnginePhase.focusing => (
        l10n.untilBreakTitle,
        l10n.nextBreakAt(TimeFormat.clock(now.add(state.untilBreak)), breakLength.inSeconds),
      ),
      EnginePhase.inBreak => (l10n.breakTitle, l10n.breakBody),
      EnginePhase.paused => (l10n.pausedTitle, l10n.pausedBody),
      EnginePhase.resting => (l10n.restingTitle, l10n.restingBody),
      EnginePhase.quietHours => (l10n.quietTitle, l10n.quietBody),
    };
    final ringValue = switch (phase) {
      EnginePhase.focusing => state.progress,
      EnginePhase.inBreak => _breakProgress,
      _ => 0.0,
    };
    final pausedUntil = state.pausedUntil;
    final ringText = switch (phase) {
      EnginePhase.inBreak => TimeFormat.breakRemaining(state.breakRemaining),
      EnginePhase.focusing => TimeFormat.countdown(state.untilBreak),
      // The resume time, said once: the title next to the ring reads "bis dahin".
      EnginePhase.paused when pausedUntil != null => TimeFormat.clock(pausedUntil),
      _ => '–',
    };

    final progress = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(WeitblickRadii.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(WeitblickSpacing.space4),
        child: Row(
          children: [
            ProgressRing(
              value: ringValue,
              color: inBreak ? colors.horizon : null,
              trackColor: inBreak ? colors.horizonSoft : null,
              semanticsLabel: phase == EnginePhase.paused ? l10n.ringLabelPaused : l10n.ringLabel,
              semanticsValue: ringText,
              child: ExcludeSemantics(
                // The ring has a fixed size; large system text shrinks to fit inside it.
                child: Padding(
                  padding: const EdgeInsets.all(WeitblickSpacing.space3),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      ringText,
                      style: WeitblickTextStyles.timerSm.copyWith(color: colors.ink),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: WeitblickSpacing.space4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: WeitblickTextStyles.body.copyWith(
                      color: colors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: WeitblickSpacing.space1),
                  Text(body, style: WeitblickTextStyles.bodySm.copyWith(color: colors.inkMuted)),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final buttons = switch (phase) {
      EnginePhase.paused => [FilledButton(onPressed: onResume, child: Text(l10n.resume))],
      // Like the card (D3), which shows the same break: the countdown leads,
      // skipping is a quiet text button.
      EnginePhase.inBreak => [FlushTextButton(onPressed: onSkip, label: l10n.skip, atEnd: true)],
      _ => [
        FilledButton(onPressed: onStartBreak, child: Text(l10n.startBreakNow)),
        OutlinedButton(onPressed: onPauseHour, child: Text(l10n.pauseOneHour)),
      ],
    };

    final (hours, minutes) = TimeFormat.hoursMinutes(today.activeScreenTime);
    final stats = Row(
      children: [
        Expanded(
          child: StatTile(value: '${today.done}', label: l10n.statBreaksToday),
        ),
        const SizedBox(width: WeitblickSpacing.space3),
        Expanded(
          child: StatTile(
            value: l10n.screenTimeValue(hours, minutes),
            unit: l10n.screenTimeUnit,
            label: l10n.statScreenTime,
          ),
        ),
      ],
    );

    return SurfaceCard(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: WeitblickSpacing.space4),
          progress,
          const SizedBox(height: WeitblickSpacing.space4),
          for (final (i, button) in buttons.indexed) ...[
            if (i > 0) const SizedBox(height: WeitblickSpacing.space2),
            button,
          ],
          const SizedBox(height: WeitblickSpacing.space4),
          stats,
          const SizedBox(height: WeitblickSpacing.space2),
          // Pairing status goes on the left once phones can be paired (phase 2).
          FlushTextButton(onPressed: onOpenSettings, label: l10n.openSettings, atEnd: true),
        ],
      ),
    );
  }

  double get _breakProgress {
    if (breakLength <= Duration.zero) return 1;
    final value = 1 - state.breakRemaining.inMicroseconds / breakLength.inMicroseconds;
    return value.clamp(0, 1).toDouble();
  }
}
