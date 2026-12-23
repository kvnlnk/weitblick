import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';

import '../helpers/fakes.dart';

void main() {
  test('a fresh install waits for setup before autostart and reminders', () async {
    final h = Harness(settings: const WeitblickSettings());
    await h.start();
    addTearDown(h.controller.shutdown);

    expect(h.window.visible, WindowMode.welcome);
    expect(h.autostart.changes, 0);
    expect(h.source.isRunning, isFalse);
    h.runner.emit(RunnerEvent.activated);
    await h.settle();
    expect(h.window.visible, WindowMode.welcome);
  });

  test('confirmation applies draft preferences once and skips setup on restart', () async {
    final h = Harness(settings: const WeitblickSettings());
    await h.start();
    addTearDown(h.controller.shutdown);
    h.controller.editWelcome(
      h.controller.settings.copyWith(launchAtStartup: false, language: LanguagePreference.en),
    );
    expect(h.window.title, 'Welcome to Weitblick');
    expect(h.settingsRepository.current.language, LanguagePreference.system);

    await Future.wait([h.controller.finishWelcome(), h.controller.finishWelcome()]);
    await h.settle();
    expect(h.source.startCount, 1);
    expect(h.window.visible, WindowMode.hidden);
    expect(h.autostart.changes, 0);
    final saved = h.settingsRepository.current;
    expect(saved.onboardingCompleted, isTrue);
    expect(saved.language, LanguagePreference.en);
    expect(saved.launchAtStartup, isFalse);

    final next = Harness(settings: saved);
    await next.start();
    addTearDown(next.controller.shutdown);
    expect(next.window.visible, WindowMode.hidden);
    expect(next.tray.labels, contains('Open Weitblick'));
  });

  test('without a tray the popover is available after setup', () async {
    final h = Harness(settings: const WeitblickSettings(), traySupported: false);
    await h.start();
    addTearDown(h.controller.shutdown);
    expect(h.window.visible, WindowMode.welcome);
    await h.controller.finishWelcome();
    expect(h.window.visible, WindowMode.popover);
    expect(h.autostart.enabled, isTrue);
  });

  test('closing setup exits without registering autostart or completing setup', () async {
    final h = Harness(settings: const WeitblickSettings());
    await h.start();
    h.runner.emit(RunnerEvent.closeRequested);
    await h.settle();
    expect(h.tray.disposed, isTrue);
    expect(h.autostart.changes, 0);
    expect(h.settingsRepository.current.onboardingCompleted, isFalse);
  });

  test('the installer can end the app during setup', () async {
    final h = Harness(settings: const WeitblickSettings());
    await h.start();
    h.runner.emit(RunnerEvent.quitRequested);
    await h.settle();
    expect(h.tray.disposed, isTrue);
    expect(h.settingsRepository.current.onboardingCompleted, isFalse);
  });

  test('autostart failure does not block reminders or start a second engine', () async {
    final h = Harness(settings: const WeitblickSettings());
    h.autostart.fail = true;
    await h.start();
    addTearDown(h.controller.shutdown);
    await h.controller.finishWelcome();
    await h.controller.finishWelcome();
    expect(h.window.visible, WindowMode.hidden);
    expect(h.source.startCount, 1);
    expect(h.clock.activeTickers, 1);
  });

  test('a broken tray falls back to the popover', () async {
    final h = Harness(settings: const WeitblickSettings());
    h.tray.fail = true;
    await h.start();
    addTearDown(h.controller.shutdown);
    await h.controller.finishWelcome();
    expect(h.window.visible, WindowMode.popover);
    expect(h.controller.traySupported, isFalse);
  });

  test('losing focus when removing the welcome frame keeps the new popover', () async {
    final h = Harness(settings: const WeitblickSettings(), traySupported: false);
    await h.start();
    addTearDown(h.controller.shutdown);
    h.window.onShow = () => h.runner.emit(RunnerEvent.focusLost);
    await h.controller.finishWelcome();
    expect(h.controller.mode, WindowMode.popover);
    h.runner.emit(RunnerEvent.focusLost);
    await h.settle();
    expect(h.controller.mode, WindowMode.hidden);
  });

  test('a save error allows retry without registering autostart first', () async {
    final h = Harness(repository: _FailOnceRepository());
    await h.start();
    addTearDown(h.controller.shutdown);
    await h.controller.finishWelcome();
    expect(h.window.visible, WindowMode.welcome);
    expect(h.autostart.changes, 0);
    expect(h.source.startCount, 0);
    expect(h.controller.welcomeSaveFailed, isTrue);
    await h.controller.finishWelcome();
    expect(h.window.visible, WindowMode.hidden);
    expect(h.controller.welcomeSaveFailed, isFalse);
    expect(h.source.startCount, 1);
  });
}

final class _FailOnceRepository implements SettingsRepository {
  bool fail = true;

  @override
  Future<WeitblickSettings> load() async => const WeitblickSettings();

  @override
  Future<void> save(WeitblickSettings settings) async {
    if (!fail) return;
    fail = false;
    throw Exception('save failed');
  }

  @override
  Stream<WeitblickSettings> watch() => const Stream.empty();
}
