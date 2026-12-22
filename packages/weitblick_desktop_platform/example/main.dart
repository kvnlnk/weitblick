// Prints idle, lock and fullscreen samples of the running Linux session every 5 seconds.
//
//   dart run example/main.dart [seconds]

// A command line tool reports on stdout.
// ignore_for_file: avoid_print
import 'dart:async';

import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';

Future<void> main(List<String> args) async {
  final seconds = args.isEmpty ? 30 : int.parse(args.first);
  final source = LinuxActivitySource.forSession();
  var first = true;
  source.samples.listen((s) {
    if (first) {
      final d = source.diagnostics();
      print('idle backend: ${d.idleBackend ?? 'none (always active)'}');
      print('lock backend: ${d.lockBackend ?? 'none'}');
      print('fullscreen backend: ${d.fullscreenBackend ?? 'none'}');
      first = false;
    }
    final time = s.at.toIso8601String().substring(11, 19);
    print(
      '$time  ${s.state.name.padRight(6)}  idle ${s.idleFor.inMilliseconds / 1000} s'
      '${s.fullscreenAppActive ? '  fullscreen' : ''}',
    );
  });
  await source.start();
  await Future<void>.delayed(Duration(seconds: seconds));
  await source.close();
}
