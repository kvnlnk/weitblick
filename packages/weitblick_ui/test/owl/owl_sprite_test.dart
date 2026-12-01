import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_ui/src/owl/owl_sprite.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import 'owl_test_helpers.dart';

void main() {
  late OwlAssets assets;
  setUpAll(() async => assets = await loadOwlAssetsForTest());

  /// Sprite index currently painted by the only OwlSprite.
  int paintedFrame(WidgetTester tester) {
    final paint = tester.widget<CustomPaint>(
      find.descendant(of: find.byType(OwlSprite), matching: find.byType(CustomPaint)),
    );
    return (paint.painter! as OwlFramePainter).frame;
  }

  group('edgeFor', () {
    test('rounds down to whole multiples of 20 physical pixels', () {
      expect(OwlSprite.edgeFor(80, 1), 80);
      expect(OwlSprite.edgeFor(79, 1), 60);
      expect(OwlSprite.edgeFor(40, 1), 40);
      expect(OwlSprite.edgeFor(160, 1), 160);
      expect(OwlSprite.edgeFor(5, 1), 20, reason: 'at least one frame');
    });

    test('scales in physical pixels on high-density screens', () {
      expect(OwlSprite.edgeFor(40, 2), 40); // 80 physical px, 4x
      expect(OwlSprite.edgeFor(40, 1.5), 40); // 60 physical px, 3x
      expect(OwlSprite.edgeFor(40, 1.25), 32); // 50 -> 40 physical px, 2x
      expect(OwlSprite.edgeFor(50, 1.25) * 1.25 % 20, 0);
    });
  });

  testWidgets('a pose shows its plain frame at the rounded size', (tester) async {
    useOneXView(tester);
    await tester.pumpWidget(owlHost(OwlSprite.pose(OwlPose.far, size: 90, assets: assets)));
    expect(tester.getSize(find.byType(OwlSprite)), const Size.square(80));
    expect(paintedFrame(tester), assets.animations.frameOf(OwlPose.far));
  });

  testWidgets('a smaller parent keeps integer scaling instead of stretching', (tester) async {
    useOneXView(tester);
    await tester.pumpWidget(
      owlHost(
        SizedBox.square(
          dimension: 75,
          child: OwlSprite.pose(OwlPose.far, size: 80, assets: assets),
        ),
      ),
    );
    final canvas = find.byWidgetPredicate((w) => w is CustomPaint && w.painter is OwlFramePainter);
    expect(tester.getSize(canvas), const Size.square(60));
  });

  testWidgets('draws with FilterQuality.none', (tester) async {
    useOneXView(tester);
    await tester.pumpWidget(owlHost(OwlSprite.pose(OwlPose.focus, assets: assets)));
    final recorder = PaintRecorder();
    final paint = tester.widget<CustomPaint>(
      find.descendant(of: find.byType(OwlSprite), matching: find.byType(CustomPaint)),
    );
    paint.painter!.paint(recorder, const Size.square(80));
    expect(recorder.paints, isNotEmpty);
    for (final p in recorder.paints) {
      expect(p.filterQuality, FilterQuality.none);
      expect(p.isAntiAlias, isFalse);
    }
  });

  for (final MapEntry(key: name, value: animation) in OwlAnimationSet.parse(
    // The same file the widget loads, read synchronously for the test names.
    File('assets/owl/weitblick-owl-animations.json').readAsStringSync(),
  ).animations.entries) {
    testWidgets('$name plays once, frame by frame, and completes after '
        '${animation.totalDuration.inMilliseconds} ms', (tester) async {
      useOneXView(tester);
      var completed = 0;
      await tester.pumpWidget(
        owlHost(
          OwlSprite.animation(name, loop: false, onComplete: () => completed++, assets: assets),
        ),
      );
      expect(paintedFrame(tester), animation.firstFrame);
      await tester.pump(); // The ticker starts with the next frame.

      var elapsed = Duration.zero;
      for (final step in animation.steps) {
        // Middle of each step shows that step's frame.
        final half = step.duration ~/ 2;
        await tester.pump(half);
        expect(
          paintedFrame(tester),
          step.frame,
          reason: 'at ${(elapsed + half).inMilliseconds} ms',
        );
        await tester.pump(step.duration - half);
        elapsed += step.duration;
      }
      expect(elapsed, animation.totalDuration);
      // AnimationController finishes on the first frame after its duration.
      await tester.pump(const Duration(milliseconds: 1));
      expect(completed, 1);
      expect(paintedFrame(tester), animation.lastFrame);

      await tester.pump(const Duration(seconds: 5));
      expect(completed, 1, reason: 'onComplete fires once');
      expect(paintedFrame(tester), animation.lastFrame, reason: 'holds the last frame');
    });
  }

  testWidgets('does not complete before the total duration', (tester) async {
    useOneXView(tester);
    final total = assets.animations.animation('celebrate').totalDuration;
    var completed = false;
    await tester.pumpWidget(
      owlHost(
        OwlSprite.animation(
          'celebrate',
          loop: false,
          onComplete: () => completed = true,
          assets: assets,
        ),
      ),
    );
    await tester.pump(); // The ticker starts with the next frame.
    await tester.pump(total - const Duration(milliseconds: 1));
    expect(completed, isFalse);
    await tester.pump(const Duration(milliseconds: 2));
    expect(completed, isTrue);
  });

  testWidgets('a looping animation starts over and never completes', (tester) async {
    useOneXView(tester);
    final hop = assets.animations.animation('hop');
    var completed = false;
    await tester.pumpWidget(
      owlHost(OwlSprite.animation('hop', onComplete: () => completed = true, assets: assets)),
    );
    await tester.pump(); // The ticker starts with the next frame.
    await tester.pump(hop.totalDuration);
    await tester.pump(hop.steps.first.duration ~/ 2);
    expect(paintedFrame(tester), hop.firstFrame);
    await tester.pump(hop.totalDuration * 3);
    expect(completed, isFalse);
    await tester.pumpWidget(owlHost(const SizedBox()));
  });

  testWidgets('switching the animation restarts at its first frame', (tester) async {
    useOneXView(tester);
    await tester.pumpWidget(owlHost(OwlSprite.animation('hop', assets: assets)));
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pumpWidget(owlHost(OwlSprite.animation('celebrate', assets: assets)));
    expect(paintedFrame(tester), assets.animations.animation('celebrate').firstFrame);
    await tester.pumpWidget(owlHost(OwlSprite.pose(OwlPose.blink, assets: assets)));
    expect(paintedFrame(tester), assets.animations.frameOf(OwlPose.blink));
  });

  testWidgets('other MediaQuery changes do not restart the animation', (tester) async {
    useOneXView(tester);
    final hop = assets.animations.animation('hop');
    var completed = false;
    Widget host(Size size) => MediaQuery(
      data: MediaQueryData(size: size, devicePixelRatio: 1),
      child: Center(
        child: OwlSprite.animation(
          'hop',
          loop: false,
          onComplete: () => completed = true,
          assets: assets,
        ),
      ),
    );
    await tester.pumpWidget(host(const Size(200, 200)));
    await tester.pump();
    await tester.pump(hop.totalDuration ~/ 2);
    await tester.pumpWidget(host(const Size(300, 300)));
    await tester.pump(hop.totalDuration - hop.totalDuration ~/ 2 + const Duration(milliseconds: 1));
    expect(completed, isTrue, reason: 'finished on the original schedule');
    expect(paintedFrame(tester), hop.lastFrame);
  });

  testWidgets('turning on reduced motion while playing switches to "far"', (tester) async {
    useOneXView(tester);
    await tester.pumpWidget(owlHost(OwlSprite.animation('hop', assets: assets)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpWidget(
      owlHost(OwlSprite.animation('hop', assets: assets), disableAnimations: true),
    );
    expect(paintedFrame(tester), assets.animations.frameOf(OwlPose.far));
    expect(tester.hasRunningAnimations, isFalse);
  });

  group('reduced motion', () {
    testWidgets('a looping animation shows the still frame "far"', (tester) async {
      useOneXView(tester);
      final far = assets.animations.frameOf(OwlPose.far);
      await tester.pumpWidget(
        owlHost(OwlSprite.animation('lookAround', assets: assets), disableAnimations: true),
      );
      expect(paintedFrame(tester), far);
      await tester.pump(const Duration(seconds: 3));
      expect(paintedFrame(tester), far);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('a one-shot animation stays on "far" and still completes on time', (tester) async {
      useOneXView(tester);
      final far = assets.animations.frameOf(OwlPose.far);
      final total = assets.animations.animation('wink').totalDuration;
      var completed = false;
      await tester.pumpWidget(
        owlHost(
          OwlSprite.animation(
            'wink',
            loop: false,
            onComplete: () => completed = true,
            assets: assets,
          ),
          disableAnimations: true,
        ),
      );
      await tester.pump(); // The ticker starts with the next frame.
      for (var t = Duration.zero; t < total; t += const Duration(milliseconds: 250)) {
        expect(paintedFrame(tester), far);
        expect(completed, isFalse);
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(completed, isTrue);
      expect(paintedFrame(tester), far);
    });

    testWidgets('a still pose is shown as requested', (tester) async {
      useOneXView(tester);
      await tester.pumpWidget(
        owlHost(OwlSprite.pose(OwlPose.blink, assets: assets), disableAnimations: true),
      );
      expect(paintedFrame(tester), assets.animations.frameOf(OwlPose.blink));
    });
  });

  group('semantics', () {
    testWidgets('with a label the owl is announced as an image', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        owlHost(OwlSprite.pose(OwlPose.focus, semanticLabel: 'Eule', assets: assets)),
      );
      expect(
        tester.getSemantics(find.byType(OwlSprite)),
        matchesSemantics(label: 'Eule', isImage: true),
      );
      handle.dispose();
    });

    testWidgets('without a label it is hidden as decoration', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(owlHost(OwlSprite.pose(OwlPose.focus, assets: assets)));
      expect(find.bySemanticsLabel(RegExp('.')), findsNothing);
      handle.dispose();
    });
  });

  testWidgets('loads the assets from the bundle when none are given', (tester) async {
    useOneXView(tester);
    await tester.pumpWidget(owlHost(const OwlSprite.pose(OwlPose.up)));
    expect(tester.getSize(find.byType(OwlSprite)), const Size.square(80));
    await tester.runAsync(OwlAssets.load);
    await tester.pump();
    expect(paintedFrame(tester), assets.animations.frameOf(OwlPose.up));
  });

  test('OwlAssets.load caches per bundle', () async {
    expect(identical(await OwlAssets.load(), assets), isTrue);
  });
}

/// Paint calls captured by [PaintRecorder].
class PaintRecorder implements ui.Canvas {
  final List<Paint> paints = [];

  @override
  void drawImageRect(ui.Image image, Rect src, Rect dst, Paint paint) => paints.add(paint);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
