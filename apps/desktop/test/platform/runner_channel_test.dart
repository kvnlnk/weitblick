import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_desktop/src/platform/runner_channel.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(MethodChannelRunner.channelName);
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

  test('sends the input region in whole pixels', () async {
    await MethodChannelRunner().setInputRegion(const Rect.fromLTWH(16, 16, 400.4, 130.2));
    expect(calls.single.method, 'setInputRegion');
    expect(calls.single.arguments, {'x': 16, 'y': 16, 'width': 401, 'height': 131});
  });

  test('clears the input region with null', () async {
    await MethodChannelRunner().setInputRegion(null);
    expect(calls.single.method, 'setInputRegion');
    expect(calls.single.arguments, isNull);
  });
}
