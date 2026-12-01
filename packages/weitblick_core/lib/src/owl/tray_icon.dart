/// Number of ring steps of the tray icon during the focus phase.
///
/// `tool/gen_icons.dart` writes one icon per step: step `k` shows a ring filled
/// to `k / trayRingSteps` (so step 0 is an empty ring, step 7 is 7/8). The full
/// ring is the break icon.
const trayRingSteps = 8;

/// The tray ring step (0 to [trayRingSteps] - 1) for an interval [progress]
/// from 0 to 1. Values outside that range are clamped.
int trayRingStep(double progress) {
  if (progress.isNaN || progress <= 0) return 0;
  return (progress.clamp(0.0, 1.0) * trayRingSteps).floor().clamp(0, trayRingSteps - 1);
}
