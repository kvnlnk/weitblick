import 'dart:ui';

import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/format.dart';
import 'package:weitblick_desktop/src/app/tray_view.dart';

import '../helpers/fakes.dart';

void main() {
  const interval = Duration(minutes: 20);
  TrayView view(EngineState s, [Brightness b = Brightness.light]) =>
      TrayView.of(s, brightness: b, l10n: l10nDe);
  EngineState focus(Duration worked) =>
      EngineState(phase: EnginePhase.focusing, worked: worked, interval: interval);

  test('focus: one of 8 ring steps and the remaining time', () {
    expect(view(focus(Duration.zero)).iconAsset, 'assets/tray/light/weitblick-tray-focus-0-24.png');
    expect(
      view(focus(const Duration(minutes: 12, seconds: 24))),
      const TrayView(
        iconAsset: 'assets/tray/light/weitblick-tray-focus-4-24.png',
        tooltip: 'Weitblick: noch 07:36 bis zur Pause',
      ),
    );
    expect(
      view(focus(const Duration(minutes: 19, seconds: 59))).iconAsset,
      endsWith('focus-7-24.png'),
    );
  });

  test('break, pause, rest and quiet hours', () {
    final base = focus(Duration.zero);
    expect(view(base.copyWith(phase: EnginePhase.inBreak)).iconAsset, endsWith('break-24.png'));
    final paused = view(
      base.copyWith(phase: EnginePhase.paused, pausedUntil: DateTime(2026, 12, 1, 15, 12)),
    );
    expect(paused.iconAsset, endsWith('paused-24.png'));
    expect(paused.tooltip, 'Weitblick ist pausiert bis 15:12');
    expect(view(base.copyWith(phase: EnginePhase.resting)).tooltip, 'Weitblick: Deine Augen ruhen');
    expect(view(base.copyWith(phase: EnginePhase.quietHours)).iconAsset, endsWith('paused-24.png'));
  });

  test('dark system: dark icon set', () {
    expect(view(focus(Duration.zero), Brightness.dark).iconAsset, startsWith('assets/tray/dark/'));
  });

  test('time formats', () {
    expect(TimeFormat.countdown(const Duration(minutes: 7, seconds: 36)), '07:36');
    expect(TimeFormat.countdown(const Duration(minutes: 7, seconds: 35, milliseconds: 1)), '07:36');
    expect(TimeFormat.countdown(const Duration(minutes: 60)), '60:00');
    expect(TimeFormat.countdown(-const Duration(seconds: 1)), '00:00');
    expect(TimeFormat.breakRemaining(const Duration(seconds: 14)), '0:14');
    expect(TimeFormat.clock(DateTime(2026, 12, 1, 9, 5)), '09:05');
    expect(TimeFormat.hoursMinutes(const Duration(hours: 4, minutes: 52, seconds: 59)), (4, '52'));
  });
}
