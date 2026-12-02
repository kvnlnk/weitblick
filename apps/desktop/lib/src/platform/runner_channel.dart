import 'dart:async';

import 'package:flutter/services.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';

/// [RunnerPort] over the method channel of `linux/runner/my_application.cc`.
final class MethodChannelRunner implements RunnerPort {
  /// Connects to the runner.
  new([this._channel = const MethodChannel(channelName)]) {
    _channel.setMethodCallHandler(_onCall);
  }

  /// Name of the channel, shared with the runner.
  static const channelName = 'de.weitblick/runner';

  final MethodChannel _channel;
  final _events = StreamController<RunnerEvent>.broadcast();

  @override
  Stream<RunnerEvent> get events => _events.stream;

  Future<void> _onCall(MethodCall call) async {
    final event = switch (call.method) {
      'activated' => RunnerEvent.activated,
      'closeRequested' => RunnerEvent.closeRequested,
      'focusLost' => RunnerEvent.focusLost,
      _ => null,
    };
    if (event != null) _events.add(event);
  }

  /// Sets the window frame and type; call only while the window is hidden.
  ///
  /// [decorated] shows the window manager's title bar (settings).
  /// [notification] makes it a notification window (the break card), which
  /// window managers keep on top and never focus.
  Future<void> configureWindow({required bool decorated, required bool notification}) async {
    try {
      await _channel.invokeMethod<void>('configureWindow', {
        'decorated': decorated,
        'notification': notification,
      });
    } on MissingPluginException {
      // Another runner without the channel: keep its defaults.
    }
  }

  @override
  Future<void> beep() async {
    try {
      await _channel.invokeMethod<void>('beep');
    } on MissingPluginException {
      // Another runner (Windows, tests) without the channel: stay silent.
    }
  }
}
