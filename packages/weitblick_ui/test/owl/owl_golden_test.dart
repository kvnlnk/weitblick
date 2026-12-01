import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import 'owl_test_helpers.dart';

// Every still pose and the first and last frame of every animation, at 4x
// (80 px), so each sprite pixel must be an exact 4x4 square.
void main() {
  late OwlAssets assets;
  setUpAll(() async => assets = await loadOwlAssetsForTest());

  final animations = OwlAnimationSet.parse(
    File('assets/owl/weitblick-owl-animations.json').readAsStringSync(),
  ).animations;

  for (final pose in OwlPose.values) {
    testWidgets('pose ${pose.name}', (tester) async {
      useOneXView(tester);
      await tester.pumpWidget(owlHost(OwlSprite.pose(pose, assets: assets)));
      await expectLater(find.byType(OwlSprite), matchesGoldenFile('goldens/pose_${pose.name}.png'));
    });
  }

  for (final MapEntry(key: name, value: animation) in animations.entries) {
    testWidgets('animation $name, first and last frame', (tester) async {
      useOneXView(tester);
      await tester.pumpWidget(owlHost(OwlSprite.animation(name, loop: false, assets: assets)));
      await expectLater(
        find.byType(OwlSprite),
        matchesGoldenFile('goldens/animation_${name}_first.png'),
      );
      await tester.pump();
      await tester.pump(animation.totalDuration + const Duration(milliseconds: 1));
      await expectLater(
        find.byType(OwlSprite),
        matchesGoldenFile('goldens/animation_${name}_last.png'),
      );
    });
  }
}
