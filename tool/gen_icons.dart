// Generates the tray and app icons from the mascot sources in `design/` and
// syncs the owl sprite sheet and animations JSON into `weitblick_ui`.
//
// Usage (from the repository root):
//
//     dart run tool/gen_icons.dart [--out <dir>]
//
// Inputs (never changed):
//   design/mascot/weitblick-owl-sprites.png       17 frames of 20x20 px
//   design/mascot/weitblick-owl-animations.json   frames and animations
//   design/mascot/static/weitblick-app-icon-1024.png
//   design/tokens.json                            ring and background colors
//
// Outputs (relative to --out, default: the repository root):
//   packages/weitblick_ui/assets/owl/             byte copies of sprite sheet and JSON
//   assets/icons/tray/<theme>/                    tray icons, theme light or dark
//     weitblick-tray-focus-<k>-<size>.png         ring filled k/8 (k = 0..7), owl "focus"
//     weitblick-tray-break-<size>.png             full ring in horizon, owl "far"
//     weitblick-tray-paused-<size>.png            empty dashed track, owl "blink"
//     weitblick-tray-<state>.ico                  16, 24 and 32 px in one file
//   assets/icons/app/                             app icons
//     weitblick-app-icon-1024.png                 rounded icon with alpha (copy of the source)
//     weitblick-app-icon-ios-1024.png             full-bleed on sky, no alpha (iOS masks it)
//     weitblick-app-icon-android-foreground.png   adaptive icon foreground, 432 px
//     linux/weitblick-<size>.png                  hicolor sizes 16 to 512
//     windows/weitblick.ico                       16 to 256 px
//     flutter_launcher_icons-mobile.yaml          prepared config for apps/mobile (T08)
//     flutter_launcher_icons-desktop.yaml         prepared config for apps/desktop (T07)
//
// The output is deterministic: running it twice yields identical bytes.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

const _spritePath = 'design/mascot/weitblick-owl-sprites.png';
const _animationsPath = 'design/mascot/weitblick-owl-animations.json';
const _appIconPath = 'design/mascot/static/weitblick-app-icon-1024.png';
const _tokensPath = 'design/tokens.json';

const _trayDir = 'assets/icons/tray';
const _appDir = 'assets/icons/app';
const _uiOwlDir = 'packages/weitblick_ui/assets/owl';

const _traySizes = [16, 24, 32];
const _ringSteps = 8;
const _linuxSizes = [16, 24, 32, 48, 64, 128, 256, 512];
const _windowsSizes = [16, 24, 32, 48, 64, 128, 256];

/// Supersampling grid per pixel edge for the anti-aliased ring.
const _ringSamples = 8;

void main(List<String> args) {
  var out = '.';
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--out' && i + 1 < args.length) {
      out = args[++i];
    } else {
      stderr.writeln('Usage: dart run tool/gen_icons.dart [--out <dir>]');
      exitCode = 64;
      return;
    }
  }
  if (!File(_spritePath).existsSync()) {
    stderr.writeln('Run from the repository root (missing $_spritePath).');
    exitCode = 66;
    return;
  }

  final written = generate(out);
  stdout.writeln('Wrote ${written.length} files to $out.');
}

/// Generates every output below [out] and returns the written paths.
List<String> generate(String out) {
  final written = <String>[];
  void write(String path, List<int> bytes) {
    final file = File('$out/$path');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes);
    written.add(path);
  }

  // Owl assets for weitblick_ui: one source of truth in design/, copied.
  final spriteBytes = File(_spritePath).readAsBytesSync();
  write('$_uiOwlDir/weitblick-owl-sprites.png', spriteBytes);
  write('$_uiOwlDir/weitblick-owl-animations.json', File(_animationsPath).readAsBytesSync());

  final tokens = _Tokens.read(_tokensPath);
  final sprite = _Rgba.decode(spriteBytes);
  final poses = _poseFrames(File(_animationsPath).readAsStringSync());

  _writeTrayIcons(sprite, poses, tokens, write);
  _writeAppIcons(tokens, write);
  return written;
}

// ---------------------------------------------------------------------------
// Tray icons

void _writeTrayIcons(
  _Rgba sprite,
  Map<String, int> poses,
  _Tokens tokens,
  void Function(String, List<int>) write,
) {
  for (final theme in ['light', 'dark']) {
    final track = tokens.color('pine-soft', theme);
    final pine = tokens.color('pine', theme);
    final horizon = tokens.color('horizon', theme);

    // Paused gets a dashed track, so its outline differs from focus-0 (the
    // closed eyes alone are two pixels at 24 px).
    final states = <String, ({int filled, int ring, int frame, bool dashed})>{
      for (var k = 0; k < _ringSteps; k++)
        'focus-$k': (filled: k, ring: pine, frame: poses['focus']!, dashed: false),
      'break': (filled: _ringSteps, ring: horizon, frame: poses['far']!, dashed: false),
      'paused': (filled: 0, ring: pine, frame: poses['blink']!, dashed: true),
    };

    for (final MapEntry(key: state, value: s) in states.entries) {
      final pngs = <int, Uint8List>{};
      for (final size in _traySizes) {
        final icon = _trayIcon(size, sprite, s.frame, s.filled, s.ring, track, dashed: s.dashed);
        final png = icon.encode();
        pngs[size] = png;
        write('$_trayDir/$theme/weitblick-tray-$state-$size.png', png);
      }
      write('$_trayDir/$theme/weitblick-tray-$state.ico', _ico(pngs));
    }
  }
}

/// One tray icon: a ring at the edge, filled [filled] eighths clockwise from
/// 12 o'clock in [ringColor] on [trackColor], with the owl frame on top.
/// A [dashed] track is drawn in 8 dashes of 1/16 turn with gaps between.
///
/// The owl is drawn 1:1 from the sprite (pixel-exact) at 24 and 32 px. At
/// 16 px there is no room for a 16 px owl inside a ring, so the owl is reduced
/// to 8 px by averaging 2x2 blocks (an integer factor).
_Rgba _trayIcon(
  int size,
  _Rgba sprite,
  int frame,
  int filled,
  int ringColor,
  int trackColor, {
  bool dashed = false,
}) {
  final icon = _Rgba(size, size);
  final stroke = size >= 32 ? 3 : 2;
  final outer = size / 2;
  final inner = outer - stroke;
  const n = _ringSamples;
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      var ring = 0;
      var track = 0;
      for (var sy = 0; sy < n; sy++) {
        for (var sx = 0; sx < n; sx++) {
          final dx = x + (sx + 0.5) / n - outer;
          final dy = y + (sy + 0.5) / n - outer;
          final d2 = dx * dx + dy * dy;
          if (d2 > outer * outer || d2 < inner * inner) continue;
          if (_octant(dx, -dy) < filled) {
            ring++;
          } else if (!dashed || _sixteenth(dx, -dy).isEven) {
            track++;
          }
        }
      }
      icon.setPremultipliedMix(x, y, [(ringColor, ring), (trackColor, track)], n * n);
    }
  }

  // The owl body fills x 2..17, y 4..19 of a 20x20 frame; centre that area.
  final owl = sprite.crop(frame * 20 + 2, 4, 16, 16);
  if (size >= 24) {
    icon.drawOver(owl, (size - 16) ~/ 2, (size - 16) ~/ 2);
  } else {
    icon.drawOver(owl.halve(), (size - 8) ~/ 2, (size - 8) ~/ 2);
  }
  return icon;
}

/// Clockwise octant (0..7) from 12 o'clock of the vector ([u] right, [v] up).
///
/// Uses only comparisons, so the result is exact on every platform.
int _octant(double u, double v) {
  final au = u.abs();
  final av = v.abs();
  if (u >= 0) {
    if (v > 0) return au < av ? 0 : 1;
    return au > av ? 2 : 3;
  }
  if (v <= 0) return au < av ? 4 : 5;
  return au > av ? 6 : 7;
}

/// Clockwise sixteenth (0..15) from 12 o'clock of the vector ([u] right, [v] up).
///
/// Splits each octant at 22.5 degrees with `tan(22.5°) = sqrt(2) - 1`; only
/// correctly rounded operations, so the result is exact on every platform.
int _sixteenth(double u, double v) {
  final octant = _octant(u, v);
  final au = u.abs();
  final av = v.abs();
  final nearAxis = math.min(au, av) < math.max(au, av) * (math.sqrt(2) - 1);
  // Even octants start at an axis, odd ones at a diagonal.
  final second = octant.isEven ? !nearAxis : nearAxis;
  return octant * 2 + (second ? 1 : 0);
}

/// Sprite indices of the still poses: the first plain frame per eye state.
Map<String, int> _poseFrames(String animationsJson) {
  final json = jsonDecode(animationsJson) as Map<String, Object?>;
  final frames = (json['frames']! as List<Object?>).cast<Map<String, Object?>>();
  final poses = <String, int>{};
  for (final (i, f) in frames.indexed) {
    final plain = f.keys.every((k) => k == 'eyes');
    if (plain) poses.putIfAbsent(f['eyes']! as String, () => i);
  }
  return poses;
}

// ---------------------------------------------------------------------------
// App icons

void _writeAppIcons(_Tokens tokens, void Function(String, List<int>) write) {
  final sourceBytes = File(_appIconPath).readAsBytesSync();
  final source = _Rgba.decode(sourceBytes);
  final sky = tokens.color('sky', 'light');

  write('$_appDir/weitblick-app-icon-1024.png', sourceBytes);
  write('$_appDir/weitblick-app-icon-ios-1024.png', source.flattenOnto(sky).encode(rgb: true));
  write(
    '$_appDir/weitblick-app-icon-android-foreground.png',
    _androidForeground(source, sky).encode(),
  );

  for (final size in _linuxSizes) {
    write('$_appDir/linux/weitblick-$size.png', source.resize(size).encode());
  }
  write(
    '$_appDir/windows/weitblick.ico',
    _ico({for (final size in _windowsSizes) size: source.resize(size).encode()}),
  );

  final skyHex = '#${(sky & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
  write('$_appDir/flutter_launcher_icons-mobile.yaml', utf8.encode(_mobileConfig(skyHex)));
  write('$_appDir/flutter_launcher_icons-desktop.yaml', utf8.encode(_desktopConfig));
}

/// The owl of the app icon on a transparent 432 px canvas (108 dp at 4x).
///
/// The source draws a 16x16 pixel owl in 48 px cells from (128, 128); every
/// sky pixel becomes transparent and the owl is reduced by exactly 3 to 16 px
/// cells (256 px), which stays inside the 66 dp safe zone (264 px).
_Rgba _androidForeground(_Rgba source, int sky) {
  final owl = source.crop(128, 128, 768, 768)..clearColor(sky);
  final small = owl.resize(256);
  return _Rgba(432, 432)..drawOver(small, 88, 88);
}

String _mobileConfig(String skyHex) =>
    '''
# Generated by tool/gen_icons.dart. Do not edit.
# Prepared for apps/mobile (T08). Run from apps/mobile:
#   dart run flutter_launcher_icons -f ../../assets/icons/app/flutter_launcher_icons-mobile.yaml
flutter_launcher_icons:
  image_path: "../../assets/icons/app/weitblick-app-icon-1024.png"
  android: "ic_launcher"
  min_sdk_android: 21
  adaptive_icon_background: "$skyHex"
  adaptive_icon_foreground: "../../assets/icons/app/weitblick-app-icon-android-foreground.png"
  ios: true
  image_path_ios: "../../assets/icons/app/weitblick-app-icon-ios-1024.png"
  remove_alpha_ios: true
''';

const _desktopConfig = '''
# Generated by tool/gen_icons.dart. Do not edit.
# Prepared for apps/desktop (T07). Run from apps/desktop:
#   dart run flutter_launcher_icons -f ../../assets/icons/app/flutter_launcher_icons-desktop.yaml
# Linux is not supported by flutter_launcher_icons: install
# assets/icons/app/linux/weitblick-<size>.png as
# share/icons/hicolor/<size>x<size>/apps/weitblick.png (see T10 packaging).
# For the Windows runner, assets/icons/app/windows/weitblick.ico can also be
# copied directly to windows/runner/resources/app_icon.ico.
flutter_launcher_icons:
  image_path: "../../assets/icons/app/weitblick-app-icon-1024.png"
  android: false
  ios: false
  windows:
    generate: true
    image_path: "../../assets/icons/app/weitblick-app-icon-1024.png"
    icon_size: 256
''';

// ---------------------------------------------------------------------------
// ICO

/// An `.ico` file with one PNG-compressed entry per size (Windows Vista+).
Uint8List _ico(Map<int, Uint8List> pngs) {
  final sizes = pngs.keys.toList()..sort();
  final header = ByteData(6 + 16 * sizes.length)
    ..setUint16(0, 0, Endian.little)
    ..setUint16(2, 1, Endian.little)
    ..setUint16(4, sizes.length, Endian.little);
  var offset = header.lengthInBytes;
  for (final (i, size) in sizes.indexed) {
    final entry = 6 + 16 * i;
    final length = pngs[size]!.length;
    header
      ..setUint8(entry, size >= 256 ? 0 : size)
      ..setUint8(entry + 1, size >= 256 ? 0 : size)
      ..setUint8(entry + 2, 0)
      ..setUint8(entry + 3, 0)
      ..setUint16(entry + 4, 1, Endian.little)
      ..setUint16(entry + 6, 32, Endian.little)
      ..setUint32(entry + 8, length, Endian.little)
      ..setUint32(entry + 12, offset, Endian.little);
    offset += length;
  }
  return Uint8List.fromList([
    ...header.buffer.asUint8List(),
    for (final size in sizes) ...pngs[size]!,
  ]);
}

// ---------------------------------------------------------------------------
// Tokens

final class _Tokens {
  new(this._colors);

  factory read(String path) {
    final json = jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
    final color = json['color']! as Map<String, Object?>;
    final tokens = (color['tokens']! as List<Object?>).cast<Map<String, Object?>>();
    return _Tokens({
      // Aliases such as `{pine}` are skipped; only literal theme values are needed here.
      for (final t in tokens)
        if (t['value'] case final Map<String, Object?> value)
          t['name']! as String: value.cast<String, String>(),
    });
  }

  final Map<String, Map<String, String>> _colors;

  /// The color [name] in [theme] as 0xAARRGGBB.
  int color(String name, String theme) {
    final hex = _colors[name]?[theme];
    if (hex == null || !RegExp(r'^#[0-9A-Fa-f]{6}$').hasMatch(hex)) {
      throw StateError('token $name/$theme missing or not #RRGGBB');
    }
    return 0xFF000000 | int.parse(hex.substring(1), radix: 16);
  }
}

// ---------------------------------------------------------------------------
// Pixels

/// A straight-alpha RGBA image, small and deterministic.
final class _Rgba {
  new(this.width, this.height) : data = Uint8List(width * height * 4);

  factory decode(Uint8List png) {
    final decoded = img.decodePng(png);
    if (decoded == null) throw const FormatException('not a PNG');
    final image = decoded.convert(format: img.Format.uint8, numChannels: 4);
    final rgba = _Rgba(image.width, image.height);
    rgba.data.setAll(0, image.getBytes(order: img.ChannelOrder.rgba));
    return rgba;
  }

  final int width;
  final int height;
  final Uint8List data;

  Uint8List encode({bool rgb = false}) {
    final image = img.Image.fromBytes(
      width: width,
      height: height,
      bytes: data.buffer,
      numChannels: 4,
      order: img.ChannelOrder.rgba,
    );
    return img.encodePng(rgb ? image.convert(numChannels: 3) : image);
  }

  _Rgba crop(int left, int top, int w, int h) {
    final out = _Rgba(w, h);
    for (var y = 0; y < h; y++) {
      final from = ((top + y) * width + left) * 4;
      out.data.setRange(y * w * 4, (y + 1) * w * 4, data, from);
    }
    return out;
  }

  /// Copies the opaque and translucent pixels of [src] over this image at
  /// ([left], [top]) with source-over compositing.
  void drawOver(_Rgba src, int left, int top) {
    for (var y = 0; y < src.height; y++) {
      for (var x = 0; x < src.width; x++) {
        final s = (y * src.width + x) * 4;
        final sa = src.data[s + 3];
        if (sa == 0) continue;
        final d = ((top + y) * width + left + x) * 4;
        final da = data[d + 3];
        final outA = sa + da * (255 - sa) / 255;
        for (var c = 0; c < 3; c++) {
          final premul = src.data[s + c] * sa + data[d + c] * da * (255 - sa) / 255;
          data[d + c] = (premul / outA).round();
        }
        data[d + 3] = outA.round();
      }
    }
  }

  /// Sets pixel ([x], [y]) to a mix of opaque colors with sample counts out of
  /// [total] samples; uncovered samples are transparent.
  void setPremultipliedMix(int x, int y, List<(int, int)> colors, int total) {
    var covered = 0;
    final sum = [0, 0, 0];
    for (final (color, count) in colors) {
      covered += count;
      sum[0] += ((color >> 16) & 0xFF) * count;
      sum[1] += ((color >> 8) & 0xFF) * count;
      sum[2] += (color & 0xFF) * count;
    }
    final i = (y * width + x) * 4;
    if (covered == 0) return;
    for (var c = 0; c < 3; c++) {
      data[i + c] = (sum[c] / covered).round();
    }
    data[i + 3] = (255 * covered / total).round();
  }

  /// Halves the size by averaging 2x2 blocks (premultiplied alpha).
  _Rgba halve() => _boxDown(2);

  _Rgba _boxDown(int f) {
    final out = _Rgba(width ~/ f, height ~/ f);
    for (var y = 0; y < out.height; y++) {
      for (var x = 0; x < out.width; x++) {
        var a = 0;
        final c = [0, 0, 0];
        for (var sy = 0; sy < f; sy++) {
          for (var sx = 0; sx < f; sx++) {
            final i = ((y * f + sy) * width + x * f + sx) * 4;
            final alpha = data[i + 3];
            a += alpha;
            for (var k = 0; k < 3; k++) {
              c[k] += data[i + k] * alpha;
            }
          }
        }
        final o = (y * out.width + x) * 4;
        if (a == 0) continue;
        for (var k = 0; k < 3; k++) {
          out.data[o + k] = (c[k] / a).round();
        }
        out.data[o + 3] = (a / (f * f)).round();
      }
    }
    return out;
  }

  /// Area-averaging resize of a square image to [size] (premultiplied alpha),
  /// so transparent corners do not darken the edges.
  _Rgba resize(int size) {
    if (size == width && size == height) return crop(0, 0, width, height);
    final out = _Rgba(size, size);
    final scale = width / size;
    for (var y = 0; y < size; y++) {
      final y0 = y * scale;
      final y1 = (y + 1) * scale;
      for (var x = 0; x < size; x++) {
        final x0 = x * scale;
        final x1 = (x + 1) * scale;
        var a = 0.0;
        final c = [0.0, 0.0, 0.0];
        for (var sy = y0.floor(); sy < y1.ceil() && sy < height; sy++) {
          final wy = _overlap(sy, y0, y1);
          for (var sx = x0.floor(); sx < x1.ceil() && sx < width; sx++) {
            final w = wy * _overlap(sx, x0, x1);
            final i = (sy * width + sx) * 4;
            final alpha = data[i + 3] * w;
            a += alpha;
            for (var k = 0; k < 3; k++) {
              c[k] += data[i + k] * alpha;
            }
          }
        }
        if (a <= 0) continue;
        final o = (y * size + x) * 4;
        for (var k = 0; k < 3; k++) {
          out.data[o + k] = (c[k] / a).round().clamp(0, 255);
        }
        out.data[o + 3] = (a / (scale * scale)).round().clamp(0, 255);
      }
    }
    return out;
  }

  static double _overlap(int pixel, double from, double to) {
    final lo = pixel < from ? from : pixel.toDouble();
    final hi = pixel + 1 > to ? to : pixel + 1.0;
    return hi > lo ? hi - lo : 0;
  }

  /// Composites this image over an opaque [background] color.
  _Rgba flattenOnto(int background) {
    final out = _Rgba(width, height);
    final bg = [(background >> 16) & 0xFF, (background >> 8) & 0xFF, background & 0xFF];
    for (var i = 0; i < data.length; i += 4) {
      final a = data[i + 3];
      for (var k = 0; k < 3; k++) {
        out.data[i + k] = ((data[i + k] * a + bg[k] * (255 - a)) / 255).round();
      }
      out.data[i + 3] = 255;
    }
    return out;
  }

  /// Makes every pixel of exactly [color] (opaque) fully transparent.
  void clearColor(int color) {
    final r = (color >> 16) & 0xFF;
    final g = (color >> 8) & 0xFF;
    final b = color & 0xFF;
    for (var i = 0; i < data.length; i += 4) {
      if (data[i] == r && data[i + 1] == g && data[i + 2] == b && data[i + 3] == 255) {
        data.fillRange(i, i + 4, 0);
      }
    }
  }
}
