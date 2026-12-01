import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:weitblick_core/weitblick_core.dart';

/// The owl's sprite sheet and animations, loaded from this package's assets.
///
/// The files in `assets/owl/` are copies of `design/mascot/`, kept in sync by
/// `tool/gen_icons.dart` (a test fails if they drift).
final class OwlAssets {
  /// Creates the assets from an already decoded [sheet] and [animations].
  const new({required this.sheet, required this.animations});

  /// Asset key of the sprite sheet (17 frames of 20x20 px side by side).
  static const spriteKey = 'packages/weitblick_ui/assets/owl/weitblick-owl-sprites.png';

  /// Asset key of the animations JSON.
  static const animationsKey = 'packages/weitblick_ui/assets/owl/weitblick-owl-animations.json';

  static final Expando<Future<OwlAssets>> _cache = Expando('OwlAssets');

  /// The decoded sprite sheet.
  final ui.Image sheet;

  /// Frames, animations and selection weights.
  final OwlAnimationSet animations;

  /// Loads and decodes the assets from [bundle] (default: [rootBundle]).
  ///
  /// The result is cached per bundle, so every `OwlSprite` shares one image.
  /// Use [animations] to build the break picker:
  /// `WeightedOwlPicker.fromSet((await OwlAssets.load()).animations)`.
  static Future<OwlAssets> load([AssetBundle? bundle]) {
    final source = bundle ?? rootBundle;
    return _cache[source] ??= _load(source).catchError((Object error, StackTrace stack) {
      _cache[source] = null;
      Error.throwWithStackTrace(error, stack);
    });
  }

  static Future<OwlAssets> _load(AssetBundle bundle) async {
    final json = await bundle.loadString(animationsKey);
    final data = await bundle.load(spriteKey);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    return OwlAssets(sheet: frame.image, animations: OwlAnimationSet.parse(json));
  }
}
