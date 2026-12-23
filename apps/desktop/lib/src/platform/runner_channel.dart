import 'dart:async';

import 'package:flutter/services.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';

/// [RunnerPort] over the method channel of the native runner
/// (`linux/runner/my_application.cc`, `windows/runner/flutter_window.cpp`).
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
      'quitRequested' => RunnerEvent.quitRequested,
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

  /// Windows: shows the window as [mode] with its content at [bounds] (logical
  /// pixels); the frame of the settings goes around them.
  Future<void> showWindow(WindowMode mode, {required String title, required Rect bounds}) =>
      _channel.invokeMethod<void>('showWindow', {
        'mode': mode.name,
        'title': title,
        ..._rect(bounds),
      });

  /// Windows: moves and resizes the visible popover or card to [bounds].
  Future<void> moveWindow(Rect bounds) => _channel.invokeMethod<void>('moveWindow', _rect(bounds));

  /// Windows: changes the title without moving or focusing the window.
  Future<void> setTitle(String title) => _channel.invokeMethod<void>('setTitle', {'title': title});

  /// Windows: hides the window.
  Future<void> hideWindow() => _channel.invokeMethod<void>('hideWindow');

  static Map<String, double> _rect(Rect r) => {
    'x': r.left,
    'y': r.top,
    'width': r.width,
    'height': r.height,
  };

  /// Limits mouse input to [region] (window coordinates, logical pixels);
  /// clicks elsewhere pass through to the windows below. `null` takes input
  /// on the whole window again.
  Future<void> setInputRegion(Rect? region) async {
    try {
      await _channel.invokeMethod<void>(
        'setInputRegion',
        region == null
            ? null
            : {
                'x': region.left.floor(),
                'y': region.top.floor(),
                'width': region.width.ceil(),
                'height': region.height.ceil(),
              },
      );
    } on MissingPluginException {
      // Another runner without the channel: the whole window takes input.
    }
  }

  @override
  Future<void> beep() async {
    try {
      await _channel.invokeMethod<void>('beep');
    } on MissingPluginException {
      // Another runner without the channel: stay silent.
    }
  }
}
