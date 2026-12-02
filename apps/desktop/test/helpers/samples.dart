import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/desktop_break_presenter.dart';
import 'package:weitblick_desktop/src/ui/break_card.dart';
import 'package:weitblick_desktop/src/ui/popover.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

/// Engine states for every phase, as in the D2 mockup.
EngineState popoverState(EnginePhase phase) => EngineState(
  phase: phase,
  worked: const Duration(minutes: 12, seconds: 24),
  interval: const Duration(minutes: 20),
  pausedUntil: phase == EnginePhase.paused ? DateTime(2026, 12, 1, 15, 12) : null,
  breakAnimation: phase == EnginePhase.inBreak ? 'hop' : null,
  breakRemaining: phase == EnginePhase.inBreak ? const Duration(seconds: 14) : Duration.zero,
);

/// The popover with the D2 sample numbers; [log] collects button presses.
TrayPopover samplePopover(EnginePhase phase, OwlAssets owl, {List<String>? log}) => TrayPopover(
  state: popoverState(phase),
  today: DayStats(
    day: DateTime(2026, 12),
    done: 14,
    activeScreenTime: const Duration(hours: 4, minutes: 52),
  ),
  now: DateTime(2026, 12, 1, 14, 12, 24),
  breakLength: const Duration(seconds: 20),
  onStartBreak: () => log?.add('start'),
  onPauseHour: () => log?.add('pause'),
  onResume: () => log?.add('resume'),
  onSkip: () => log?.add('skip'),
  onOpenSettings: () => log?.add('settings'),
  owlAssets: owl,
);

/// A card 6 seconds into a 20 second break.
const runningCard = BreakCardState(
  animation: 'lookAround',
  length: Duration(seconds: 20),
  remaining: Duration(seconds: 14),
);

/// The card after the break.
const doneCard = BreakCardState(
  animation: 'lookAround',
  length: Duration(seconds: 20),
  remaining: Duration.zero,
  done: true,
);

/// The card with sample values; [log] collects button presses.
BreakCard sampleCard(BreakCardState state, OwlAssets owl, {List<String>? log}) => BreakCard(
  state: state,
  interval: const Duration(minutes: 20),
  onSkip: () => log?.add('skip'),
  onSnooze: () => log?.add('snooze'),
  owlAssets: owl,
);
