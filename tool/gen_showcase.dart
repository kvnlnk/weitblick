// Generates the pictures of the README from the real widgets of the app.
//
// Usage (from the repository root, with Flutter on the PATH):
//
//     dart run tool/gen_showcase.dart
//
// Runs apps/desktop/test/showcase/render_showcase.dart and writes, per theme:
//   assets/showcase/break-<theme>.gif     the break card on a desktop, as a loop
//   assets/showcase/windows-<theme>.png   popover and settings
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

const _appDir = 'apps/desktop';
const _outDir = 'assets/showcase';

/// Colors per GIF frame; one more entry is "same as before".
const _maxColors = 255;

Future<void> main() async {
  final frames = Directory('build/showcase').absolute;
  final flutter = await Process.start(
    'flutter',
    ['test', 'test/showcase/render_showcase.dart'],
    workingDirectory: _appDir,
    environment: {'SHOWCASE_FRAMES': frames.path},
    mode: ProcessStartMode.inheritStdio,
    runInShell: true,
  );
  if (await flutter.exitCode != 0) {
    stderr.writeln('Rendering failed.');
    exitCode = 1;
    return;
  }

  Directory(_outDir).createSync(recursive: true);
  for (final theme in ['light', 'dark']) {
    _write('break-$theme.gif', _encodeGif(Directory('${frames.path}/break_$theme')));
    final windows = img.decodePng(File('${frames.path}/windows_$theme.png').readAsBytesSync())!;
    _write('windows-$theme.png', img.encodePng(windows.convert(numChannels: 3), level: 9));
  }
}

void _write(String name, List<int> bytes) {
  File('$_outDir/$name').writeAsBytesSync(bytes);
  stdout.writeln('$_outDir/$name: ${bytes.length ~/ 1024} KiB');
}

/// Encodes the frames in [dir] as a looping GIF. Every frame stores only the
/// pixels that changed, and equal frames become one longer frame.
Uint8List _encodeGif(Directory dir) {
  final info =
      jsonDecode(File('${dir.path}/showcase.json').readAsStringSync()) as Map<String, dynamic>;
  final files = [
    for (final entry in dir.listSync())
      if (entry is File && entry.path.endsWith('.png')) entry,
  ]..sort((a, b) => a.path.compareTo(b.path));
  final first = info['firstFrame'] as int;
  final duration = (info['frameMs'] as int) ~/ 10;

  final encoder = img.GifEncoder(dispose: 1);
  img.Image? pending;
  var pendingDuration = 0;
  Uint32List? shown;
  for (final file in [...files.skip(first), ...files.take(first)]) {
    final source = img.decodePng(file.readAsBytesSync())!.convert(numChannels: 4);
    final pixels = source.buffer.asUint32List();
    final changed = shown == null || _differ(shown, pixels);
    if (changed) {
      if (pending != null) encoder.addFrame(pending, duration: pendingDuration);
      pending = _changes(shown, pixels, source.width, source.height);
      pendingDuration = 0;
      shown = pixels;
    }
    pendingDuration += duration;
  }
  encoder.addFrame(pending!, duration: pendingDuration);
  return encoder.finish()!;
}

bool _differ(Uint32List a, Uint32List b) {
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return true;
  }
  return false;
}

/// The pixels of [current] that differ from [previous] as a palette image;
/// all others are transparent. Rare colors map to the closest frequent one.
img.Image _changes(Uint32List? previous, Uint32List current, int width, int height) {
  final counts = <int, int>{};
  for (var i = 0; i < current.length; i++) {
    if (previous != null && previous[i] == current[i]) continue;
    counts.update(current[i], (n) => n + 1, ifAbsent: () => 1);
  }
  // Ties broken by value, so the output does not depend on the map order.
  final colors = counts.keys.toList()
    ..sort((a, b) {
      final byCount = counts[b]!.compareTo(counts[a]!);
      return byCount != 0 ? byCount : a.compareTo(b);
    });
  final kept = colors.take(_maxColors).toList();
  final index = <int, int>{for (var i = 0; i < kept.length; i++) kept[i]: i + 1};
  for (final color in colors.skip(_maxColors)) {
    var best = 0;
    var bestDistance = 1 << 30;
    for (var i = 0; i < kept.length; i++) {
      final distance = _distance(color, kept[i]);
      if (distance < bestDistance) {
        best = i;
        bestDistance = distance;
      }
    }
    index[color] = best + 1;
  }

  final palette = img.PaletteUint8(_maxColors + 1, 4)..setRgba(0, 0, 0, 0, 0);
  for (var i = 1; i <= _maxColors; i++) {
    final color = i <= kept.length ? kept[i - 1] : 0;
    palette.setRgba(i, color & 0xff, (color >> 8) & 0xff, (color >> 16) & 0xff, 255);
  }
  final result = img.Image(width: width, height: height, numChannels: 4, palette: palette);
  final data = result.toUint8List();
  for (var i = 0; i < current.length; i++) {
    data[i] = previous != null && previous[i] == current[i] ? 0 : index[current[i]]!;
  }
  return result;
}

/// Squared distance of two RGBA pixels (little endian, alpha ignored).
int _distance(int a, int b) {
  var sum = 0;
  for (var shift = 0; shift < 24; shift += 8) {
    final d = ((a >> shift) & 0xff) - ((b >> shift) & 0xff);
    sum += d * d;
  }
  return sum;
}
