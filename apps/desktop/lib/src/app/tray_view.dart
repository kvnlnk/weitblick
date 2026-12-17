import 'package:flutter/foundation.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/format.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';

/// Icon and tooltip of the tray icon for one engine state.
@immutable
final class TrayView {
  /// Creates a tray view.
  const new({required this.iconAsset, required this.tooltip});

  /// The icon and tooltip for [state]. The icon set follows the system
  /// [brightness] (the panel), not the app theme; [iconSize] is the edge length
  /// the tray wants.
  factory of(
    EngineState state, {
    required Brightness brightness,
    required AppLocalizations l10n,
    int iconSize = TrayView.iconSize,
  }) {
    final set = brightness == Brightness.dark ? 'dark' : 'light';
    String icon(String name) => 'assets/tray/$set/weitblick-tray-$name-$iconSize.png';
    return switch (state.phase) {
      EnginePhase.focusing => TrayView(
        iconAsset: icon('focus-${trayRingStep(state.progress)}'),
        tooltip: l10n.tooltipFocus(TimeFormat.countdown(state.untilBreak)),
      ),
      EnginePhase.inBreak => TrayView(iconAsset: icon('break'), tooltip: l10n.tooltipBreak),
      EnginePhase.paused => TrayView(
        iconAsset: icon('paused'),
        tooltip: l10n.tooltipOff(
          state.pausedUntil == null ? '' : TimeFormat.clock(state.pausedUntil!),
        ),
      ),
      EnginePhase.resting => TrayView(iconAsset: icon('focus-0'), tooltip: l10n.tooltipResting),
      EnginePhase.quietHours => TrayView(iconAsset: icon('paused'), tooltip: l10n.tooltipQuiet),
    };
  }

  /// Asset key of the icon (a copy of `assets/icons/tray/`).
  final String iconAsset;

  /// Tooltip text.
  final String tooltip;

  /// Edge length of the tray icons used on Linux.
  static const iconSize = 24;

  /// Every edge length the icons come in.
  static const iconSizes = [16, 24, 32];

  @override
  bool operator ==(Object other) =>
      other is TrayView && other.iconAsset == iconAsset && other.tooltip == tooltip;

  @override
  int get hashCode => Object.hash(iconAsset, tooltip);

  @override
  String toString() => 'TrayView($iconAsset, $tooltip)';
}
