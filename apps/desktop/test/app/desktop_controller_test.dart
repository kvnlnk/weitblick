import 'dart:ui';

import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/desktop_break_presenter.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';

import '../helpers/fakes.dart';

void main() {
  const interval = Duration(minutes: 20);
  const breakLength = Duration(seconds: 20);

  group('start', () {
    test('sets up the tray, autostart and the activity source', () async {
      final h = Harness();
      await h.start();

      expect(h.source.isRunning, isTrue);
      expect(h.tray.icon, 'assets/tray/light/weitblick-tray-focus-0-24.png');
      expect(h.tray.tooltip, 'Weitblick: noch 20:00 bis zur Pause');
      expect(h.tray.labels, [
        'Weitblick öffnen',
        '---',
        'Pause jetzt',
        '1 Stunde aus',
        'Bis morgen aus',
        '---',
        'Einstellungen',
        'Beenden',
      ]);
      expect(h.autostart.enabled, isTrue, reason: 'autostart is on by default');
      expect(h.window.visible, WindowMode.hidden, reason: 'the window starts hidden');
    });

    test('keeps autostart off when the user switched it off', () async {
      final h = Harness(
        settings: const WeitblickSettings(onboardingCompleted: true, launchAtStartup: false),
      );
      h.autostart.enabled = true;
      await h.start();
      expect(h.autostart.enabled, isFalse);
    });

    test('opens the popover when there is no tray', () async {
      final h = Harness(traySupported: false);
      await h.start();
      expect(h.window.visible, WindowMode.popover);
    });
  });

  group('tray icon', () {
    test('fills the ring in 8 steps over the interval', () async {
      final h = Harness();
      await h.start();
      await h.work(interval ~/ 2);
      expect(h.tray.icon, 'assets/tray/light/weitblick-tray-focus-4-24.png');
      expect(h.tray.tooltip, 'Weitblick: noch 10:00 bis zur Pause');
    });

    test('uses the dark set when the system is dark', () async {
      final h = Harness();
      await h.start();
      h.controller.platformBrightness = Brightness.dark;
      await h.settle();
      expect(h.tray.icon, 'assets/tray/dark/weitblick-tray-focus-0-24.png');
    });

    test('uses the size and the brightness of the panel', () async {
      final h = Harness();
      h.tray
        ..iconSize = 16
        ..panelBrightness = Brightness.dark;
      await h.start();
      expect(h.tray.icon, 'assets/tray/dark/weitblick-tray-focus-0-16.png');
    });

    test('shows the break and the paused state', () async {
      final h = Harness();
      await h.start();
      h.controller.startBreakNow();
      await h.settle();
      expect(h.tray.icon, endsWith('weitblick-tray-break-24.png'));
      expect(h.tray.tooltip, 'Weitblick: Zeit für Weitblick');

      h.controller.skip();
      await h.settle();
      h.tray.click('1 Stunde aus');
      await h.settle();
      expect(h.tray.icon, endsWith('weitblick-tray-paused-24.png'));
      expect(h.tray.tooltip, 'Weitblick ist aus bis 10:00');
      expect(h.tray.labels, contains('Fortsetzen'));
      expect(h.tray.labels, isNot(contains('Pause jetzt')));

      h.tray.click('Fortsetzen');
      await h.settle();
      expect(h.controller.state.phase, EnginePhase.focusing);
      expect(h.tray.labels, contains('Pause jetzt'));
    });

    test('the menu offers skip and snooze during a break, reachable without the card', () async {
      final h = Harness();
      await h.start();
      await h.work(interval);
      expect(h.controller.state.phase, EnginePhase.inBreak);
      expect(h.tray.labels, [
        'Weitblick öffnen',
        '---',
        'Überspringen',
        'In 5 Min. erinnern',
        '1 Stunde aus',
        'Bis morgen aus',
        '---',
        'Einstellungen',
        'Beenden',
      ]);

      h.tray.click('Überspringen');
      await h.settle();
      expect(h.stats.breaks.single.outcome, BreakOutcome.skipped);
      expect(h.window.visible, WindowMode.hidden);
      expect(h.tray.labels, contains('Pause jetzt'), reason: 'back to the focus menu');
      expect(h.tray.labels, isNot(contains('Überspringen')));
    });

    test('snooze from the menu postpones the break', () async {
      final h = Harness();
      await h.start();
      await h.work(interval);
      h.tray.click('In 5 Min. erinnern');
      await h.settle();
      expect(h.controller.state.phase, EnginePhase.focusing);
      expect(h.controller.state.worked, interval - const Duration(minutes: 5));
    });

    test('resting keeps the focus menu', () async {
      final h = Harness();
      await h.start();
      final focusMenu = h.tray.labels;
      h.source.emitState(ActivityState.locked);
      h.clock.advance(const Duration(seconds: 5));
      await h.settle();
      expect(h.controller.state.phase, EnginePhase.resting);
      expect(h.tray.labels, focusMenu);
    });

    test('does not resend an unchanged icon and tooltip', () async {
      final h = Harness();
      await h.start();
      final before = h.tray.updates;
      h.controller.platformBrightness = Brightness.light;
      await h.settle();
      expect(h.tray.updates, before);
    });
  });

  group('break card', () {
    test('appears when the interval runs out, with a beep', () async {
      final h = Harness();
      await h.start();
      await h.work(interval);

      expect(h.controller.state.phase, EnginePhase.inBreak);
      expect(h.window.visible, WindowMode.card);
      expect(h.controller.mode, WindowMode.card);
      expect(
        h.controller.presenter.card.value,
        const BreakCardState(animation: 'hop', length: breakLength, remaining: breakLength),
      );
      expect(h.runner.beeps, 1);
    });

    test('stays silent with the sound off', () async {
      final h = Harness(settings: const WeitblickSettings(onboardingCompleted: true, sound: false));
      await h.start();
      await h.work(interval);
      expect(h.window.visible, WindowMode.card);
      expect(h.runner.beeps, 0);
    });

    test('counts down, says "done" and hides itself after 4 seconds', () async {
      final h = Harness();
      await h.start();
      await h.work(interval);
      await h.work(const Duration(seconds: 6));
      expect(h.controller.presenter.card.value?.remaining, const Duration(seconds: 14));

      await h.work(const Duration(seconds: 14));
      expect(h.controller.presenter.card.value?.done, isTrue);
      expect(h.window.visible, WindowMode.card);

      await h.work(DefaultBreakEngine.doneVisibleFor);
      expect(h.controller.presenter.card.value, isNull);
      expect(h.window.visible, WindowMode.hidden);
      expect(h.controller.today.done, 1);
    });

    test('skip hides the card and records the skip', () async {
      final h = Harness();
      await h.start();
      await h.work(interval);
      h.controller.skip();
      await h.settle();

      expect(h.window.visible, WindowMode.hidden);
      expect(h.stats.breaks.single.outcome, BreakOutcome.skipped);
      expect(h.controller.state.worked, Duration.zero);
      expect(h.controller.today.skipped, 1);
    });

    test('snooze brings the card back after 5 minutes', () async {
      final h = Harness();
      await h.start();
      await h.work(interval);
      h.controller.snooze();
      await h.settle();

      expect(h.window.visible, WindowMode.hidden);
      expect(h.controller.state.worked, interval - const Duration(minutes: 5));

      await h.work(const Duration(minutes: 5));
      expect(h.window.visible, WindowMode.card);
      expect(h.controller.presenter.card.value?.animation, 'wink');
    });

    test('replaces an open popover and comes back after closing the settings', () async {
      final h = Harness();
      await h.start();
      await h.controller.openPopover();
      await h.work(interval);
      expect(h.window.visible, WindowMode.card);

      await h.controller.openSettings();
      expect(h.window.visible, WindowMode.settings);
      h.runner.emit(RunnerEvent.closeRequested);
      await h.settle();
      expect(h.window.visible, WindowMode.card, reason: 'the break is still running');
    });
  });

  group('popover', () {
    test('opens from the tray and from a second app start', () async {
      final h = Harness();
      await h.start();
      h.tray.click('Weitblick öffnen');
      await h.settle();
      expect(h.window.visible, WindowMode.popover);
      expect(h.window.title, 'Weitblick');

      await h.controller.closeWindow();
      h.runner.emit(RunnerEvent.activated);
      await h.settle();
      expect(h.window.visible, WindowMode.popover);
    });

    test('closes when it loses the focus', () async {
      final h = Harness();
      await h.start();
      await h.controller.openPopover();
      h.runner.emit(RunnerEvent.focusLost);
      await h.settle();
      expect(h.window.visible, WindowMode.hidden);
    });

    test('a click on the tray icon opens it', () async {
      final h = Harness();
      await h.start();
      h.tray.clickIcon();
      await h.settle();
      expect(h.window.visible, WindowMode.popover);
    });

    test('the click on the tray icon that takes its focus closes it', () async {
      final h = Harness();
      await h.start();
      await h.controller.openPopover();
      h.runner.emit(RunnerEvent.focusLost);
      h.clock.advance(const Duration(milliseconds: 120));
      h.tray.clickIcon();
      await h.settle();
      expect(h.window.visible, WindowMode.hidden);

      h.tray.clickIcon();
      await h.settle();
      expect(h.window.visible, WindowMode.popover, reason: 'the next click opens it again');
    });

    test('a later click on the tray icon opens it again', () async {
      final h = Harness();
      await h.start();
      await h.controller.openPopover();
      h.runner.emit(RunnerEvent.focusLost);
      h.clock.advance(const Duration(seconds: 1));
      h.tray.clickIcon();
      await h.settle();
      expect(h.window.visible, WindowMode.popover);
    });

    test('remembers the panel edge', () async {
      final h = Harness();
      h.window.edge = PanelEdge.bottom;
      await h.start();
      await h.controller.openPopover();
      expect(h.controller.panelEdge, PanelEdge.bottom);
    });

    test('the window follows the measured content', () async {
      final h = Harness();
      await h.start();
      await h.controller.openPopover();
      h.controller.contentSized(WindowMode.popover, const Size(372, 480));
      await h.settle();
      expect(h.window.calls.last, 'fitContent(popover, 372.0x480.0)');
    });

    test('settings ignore focus loss', () async {
      final h = Harness();
      await h.start();
      await h.controller.openSettings();
      expect(h.window.title, 'Weitblick: Einstellungen');
      h.runner.emit(RunnerEvent.focusLost);
      await h.settle();
      expect(h.window.visible, WindowMode.settings);
    });
  });

  group('settings', () {
    test('apply to the engine and to autostart at once', () async {
      final h = Harness();
      await h.start();
      await h.controller.updateSettings(
        h.controller.settings.copyWith(
          interval: const Duration(minutes: 30),
          launchAtStartup: false,
        ),
      );
      await h.settle();

      expect(h.settingsRepository.current.interval, const Duration(minutes: 30));
      expect(h.controller.settings.interval, const Duration(minutes: 30));
      expect(h.controller.state.interval, const Duration(minutes: 30));
      expect(h.autostart.enabled, isFalse);
    });

    test('are clamped before saving', () async {
      final h = Harness();
      await h.start();
      await h.controller.updateSettings(
        h.controller.settings.copyWith(interval: const Duration(minutes: 90)),
      );
      expect(h.settingsRepository.current.interval, WeitblickSettings.intervalMax);
    });
  });

  test('a start with --quit ends the running app', () async {
    final h = Harness();
    await h.start();
    h.runner.emit(RunnerEvent.quitRequested);
    await h.settle();
    expect(h.tray.disposed, isTrue);
    expect(h.source.isRunning, isFalse);
  });

  test('quit removes the tray icon and stops the source', () async {
    final h = Harness();
    await h.start();
    h.tray.click('Beenden');
    await h.settle();
    expect(h.tray.disposed, isTrue);
    expect(h.source.isRunning, isFalse);
    expect(h.clock.activeTickers, 0);
  });
}
