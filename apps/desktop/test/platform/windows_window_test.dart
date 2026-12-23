import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_desktop/src/platform/native_tray.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/platform/runner_channel.dart';
import 'package:weitblick_desktop/src/platform/window_placement.dart';
import 'package:weitblick_desktop/src/platform/windows_window.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(MethodChannelRunner.channelName);
  const display = Rect.fromLTWH(0, 0, 1920, 1080);
  const work = Rect.fromLTRB(0, 0, 1920, 1032);
  const m = WindowPlacement.margin;
  final calls = <MethodCall>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async {
        calls.add(call);
        return null;
      },
    );
  });

  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null),
  );

  WindowsWindowPort port() => WindowsWindowPort(
    MethodChannelRunner(),
    trayBounds: () => const Rect.fromLTWH(1500, 1044, 24, 24),
    primaryDisplay: () => (display, work),
  );

  Rect boundsOf(MethodCall call) {
    final args = call.arguments as Map<Object?, Object?>;
    double value(String key) => args[key]! as double;
    return Rect.fromLTWH(value('x'), value('y'), value('width'), value('height'));
  }

  test('the popover opens above the tray icon', () async {
    final edge = await port().show(WindowMode.popover, title: 'Weitblick');
    expect(edge, PanelEdge.bottom);
    expect([for (final c in calls) c.method], ['setInputRegion', 'showWindow']);
    expect(calls.last.arguments, containsPair('mode', 'popover'));
    expect(calls.last.arguments, containsPair('title', 'Weitblick'));
    expect(boundsOf(calls.last).center.dx, 1512);
    expect(boundsOf(calls.last).bottom, 1032 - m);
  });

  test('the card grows with its content and keeps its corner', () async {
    final window = port();
    await window.show(WindowMode.card, title: 'Weitblick');
    calls.clear();

    await window.fitContent(WindowMode.card, const Size(432, 300));
    expect([for (final c in calls) c.method], ['setInputRegion', 'moveWindow']);
    expect(boundsOf(calls.last), const Rect.fromLTRB(1920 - 432 - m, 732 - m, 1920 - m, 1032 - m));

    calls.clear();
    await window.fitContent(WindowMode.card, const Size(432, 200));
    expect(calls.single.method, 'setInputRegion', reason: 'the window never shrinks');
    expect(calls.single.arguments, {'x': 16, 'y': 116, 'width': 400, 'height': 168});
  });

  test('the settings take input everywhere and ignore content sizes', () async {
    final window = port();
    await window.show(WindowMode.settings, title: 'Einstellungen');
    expect(calls.first.arguments, isNull);
    expect(boundsOf(calls.last).center, work.center);

    calls.clear();
    await window.fitContent(WindowMode.settings, const Size(10, 10));
    expect(calls, isEmpty);
  });

  test('the welcome window is framed like the settings', () async {
    final window = port();
    await window.show(WindowMode.welcome, title: 'Willkommen');
    expect(calls.first.arguments, isNull);
    expect(calls.last.arguments, containsPair('mode', 'welcome'));
    expect(boundsOf(calls.last).center, work.center);

    calls.clear();
    await window.fitContent(WindowMode.welcome, const Size(10, 10));
    expect(calls, isEmpty);

    window.updateTitle('Welcome');
    await pumpEventQueue();
    expect(calls.single.method, 'setTitle');
    expect(calls.single.arguments, {'title': 'Welcome'});
  });

  test('a size measured while hidden does not show the window', () async {
    final window = port();
    await window.hide();
    expect(calls.single.method, 'hideWindow');
    calls.clear();
    await window.fitContent(WindowMode.card, const Size(432, 300));
    expect(calls, isEmpty);
  });

  test('tray icons: the next size up for the display scale', () {
    expect([1.0, 1.25, 1.5, 1.75, 2.0, 3.0].map(NativeTray.windowsIconSize), [
      16,
      24,
      24,
      32,
      32,
      32,
    ]);
  });
}
