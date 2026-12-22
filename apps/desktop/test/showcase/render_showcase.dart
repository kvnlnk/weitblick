import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/app/desktop_break_presenter.dart';
import 'package:weitblick_desktop/src/app/format.dart';
import 'package:weitblick_desktop/src/app/tray_view.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations_de.dart';
import 'package:weitblick_desktop/src/ui/settings_page.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import '../helpers/host.dart';
import '../helpers/samples.dart';

// Renders the pictures of the README: the real card, popover, settings and
// tray icons of the app on a drawn desktop. Not a test and not named like one,
// so `flutter test` skips it; `dart run tool/gen_showcase.dart` runs it and
// turns the frames into `assets/showcase/`.

const _pixelRatio = 2.0;
const _frame = Duration(milliseconds: 80);

// The story: 20 minutes of work in fast motion, the break (20 seconds, also
// shortened; the owl moves at its real speed), "Gut gemacht", back to work.
const _work = Duration(milliseconds: 3600);
const _break = Duration(milliseconds: 6400);
const _done = Duration(milliseconds: 2400);
const _after = Duration(milliseconds: 800);

const _interval = Duration(minutes: 20);
const _breakLength = Duration(seconds: 20);
final _start = DateTime(2026, 12, 1, 14);

void main() {
  final out = Directory(Platform.environment['SHOWCASE_FRAMES'] ?? 'build/showcase');

  late OwlAssets owl;
  final trayIcons = <String, ui.Image>{};
  setUpAll(() async {
    owl = await loadOwlAssetsForTest();
    for (final file in Directory('assets/tray/dark').listSync().whereType<File>()) {
      if (!file.path.endsWith('-${TrayView.iconSize}.png')) continue;
      final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
      trayIcons[file.path] = (await codec.getNextFrame()).image;
    }
  });

  for (final brightness in Brightness.values) {
    final theme = brightness.name;

    testWidgets('break, $theme', (tester) async {
      const size = Size(960, 560);
      _useView(tester, size);
      final dir = Directory('${out.path}/break_$theme');
      if (dir.existsSync()) dir.deleteSync(recursive: true);
      dir.createSync(recursive: true);

      final total = _work + _break + _done + _after;
      final frames = total.inMicroseconds ~/ _frame.inMicroseconds;
      for (var i = 0; i < frames; i++) {
        await tester.pumpWidget(
          _scene(_momentAt(_frame * i), owl, trayIcons, brightness),
          duration: i == 0 ? Duration.zero : _frame,
        );
        await _capture(tester, File('${dir.path}/${i.toString().padLeft(4, '0')}.png'));
      }
      // The loop starts with the card on screen: that is the picture people
      // see first, and the only one if their system stops animations.
      File('${dir.path}/showcase.json').writeAsStringSync(
        jsonEncode({
          'frameMs': _frame.inMilliseconds,
          'firstFrame': (_work.inMilliseconds + 560) ~/ _frame.inMilliseconds,
        }),
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));

    testWidgets('windows, $theme', (tester) async {
      const size = Size(1000, 700);
      _useView(tester, size);
      await tester.pumpWidget(_windows(owl, trayIcons, brightness));
      await tester.pump(const Duration(seconds: 1));
      out.createSync(recursive: true);
      await _capture(tester, File('${out.path}/windows_$theme.png'));
    }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
  }
}

final GlobalKey _sceneKey = GlobalKey();

void _useView(WidgetTester tester, Size size) {
  useView(tester, size * _pixelRatio);
  tester.view.devicePixelRatio = _pixelRatio;
}

Future<void> _capture(WidgetTester tester, File file) async {
  final boundary = _sceneKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _pixelRatio);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    file.writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// What the desktop shows at one point of the story.
typedef _Moment = ({EngineState engine, BreakCardState? card, DateTime clock, double typed});

_Moment _momentAt(Duration t) {
  double part(Duration from, Duration length) =>
      ((t - from).inMicroseconds / length.inMicroseconds).clamp(0, 1).toDouble();

  const animation = 'lookAround';
  final inBreak = t >= _work && t < _work + _break;
  final done = t >= _work + _break && t < _work + _break + _done;
  final worked = _interval * (t < _work ? part(Duration.zero, _work) : 0);
  final remaining = _breakLength * (1 - part(_work, _break));
  return (
    engine: EngineState(
      phase: inBreak ? EnginePhase.inBreak : EnginePhase.focusing,
      worked: worked,
      interval: _interval,
      breakAnimation: inBreak ? animation : null,
      breakRemaining: inBreak ? remaining : Duration.zero,
    ),
    card: inBreak || done
        ? BreakCardState(
            animation: animation,
            length: _breakLength,
            remaining: inBreak ? remaining : Duration.zero,
            done: done,
          )
        : null,
    clock: _start.add(_interval * part(Duration.zero, _work)),
    // Typing goes on for a moment under the card (it never takes the focus).
    typed: 0.86 * part(Duration.zero, _work + _frame * 6) + 0.14 * part(_work + _break, _done),
  );
}

Widget _scene(
  _Moment moment,
  OwlAssets owl,
  Map<String, ui.Image> trayIcons,
  Brightness brightness,
) => _desktop(
  brightness: brightness,
  engine: moment.engine,
  clock: moment.clock,
  trayIcons: trayIcons,
  children: [
    Positioned(
      left: 40,
      top: 64,
      width: 720,
      height: 440,
      child: _Window(child: _Editor(typed: moment.typed)),
    ),
    if (moment.card case final card?) Positioned(right: 8, bottom: 8, child: sampleCard(card, owl)),
  ],
);

Widget _windows(OwlAssets owl, Map<String, ui.Image> trayIcons, Brightness brightness) => _desktop(
  brightness: brightness,
  engine: popoverState(EnginePhase.focusing),
  clock: DateTime(2026, 12, 1, 14, 12),
  trayIcons: trayIcons,
  children: [
    Positioned(
      left: 32,
      top: 56,
      width: SettingsPage.windowSize.width,
      height: 612,
      child: _Window(
        child: SettingsPage(
          settings: const WeitblickSettings(),
          onChanged: (_) {},
          version: '0.1.0',
          diagnostics: const ActivityDiagnostics(
            idleBackend: 'GNOME Mutter',
            lockBackend: 'logind',
            fullscreenBackend: 'x11',
          ),
          owlAssets: owl,
        ),
      ),
    ),
    Positioned(right: 8, top: 40, child: samplePopover(EnginePhase.focusing, owl)),
  ],
);

/// A drawn desktop: hills, a panel with clock and tray icon, then [children].
Widget _desktop({
  required Brightness brightness,
  required EngineState engine,
  required DateTime clock,
  required Map<String, ui.Image> trayIcons,
  required List<Widget> children,
}) {
  final colors = brightness == Brightness.light ? WeitblickColors.light : WeitblickColors.dark;
  const panel = WeitblickColors.dark;
  final tray = TrayView.of(engine, brightness: Brightness.dark, l10n: AppLocalizationsDe());
  return host(
    RepaintBoundary(
      key: _sceneKey,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _Hills(colors, brightness))),
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 36,
              child: ColoredBox(
                color: panel.surface,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      TimeFormat.clock(clock),
                      style: WeitblickTextStyles.timerSm.copyWith(
                        color: panel.ink,
                        fontSize: WeitblickTextStyles.label.fontSize,
                      ),
                    ),
                    Positioned(
                      right: WeitblickSpacing.space4,
                      child: RawImage(
                        image: trayIcons[tray.iconAsset],
                        width: 24,
                        height: 24,
                        filterQuality: FilterQuality.none,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ...children,
          ],
        ),
      ),
    ),
    brightness: brightness,
  );
}

/// A wallpaper with a view into the distance, in flat colors.
class _Hills extends CustomPainter {
  const new(this.colors, this.brightness);

  final WeitblickColors colors;
  final Brightness brightness;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(colors.sky, BlendMode.src);
    void hill(double height, double wave, double phase, Color color) {
      final path = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width; x += 4) {
        final y = math.sin(x / size.width * 2 * math.pi + phase) * wave;
        path.lineTo(x, size.height * (1 - height) + y);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(path, Paint()..color = color);
    }

    // Closer hills are darker in both themes.
    final near = brightness == Brightness.light ? colors.pine : colors.surface;
    hill(0.42, 26, 0.6, Color.lerp(colors.sky, near, 0.18)!);
    hill(0.28, 22, 2.6, Color.lerp(colors.sky, near, 0.38)!);
    hill(0.13, 16, 4.4, Color.lerp(colors.sky, near, 0.62)!);
  }

  @override
  bool shouldRepaint(_Hills oldDelegate) =>
      oldDelegate.colors != colors || oldDelegate.brightness != brightness;
}

/// A window frame with a title bar, neutral on purpose.
class _Window extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.weitblickColors;
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.all(color: colors.line),
        borderRadius: BorderRadius.circular(WeitblickRadii.md),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(WeitblickRadii.md),
        child: ColoredBox(
          color: colors.surfaceRaised,
          child: Column(
            children: [
              SizedBox(
                height: 32,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    for (var i = 0; i < 3; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: WeitblickSpacing.space3),
                        child: _Bar(width: 12, height: 12, color: colors.line),
                      ),
                  ],
                ),
              ),
              Expanded(child: child),
            ],
          ),
        ),
      ),
    );
  }
}

/// An editor whose code is bars: work, without anything to read.
class _Editor extends StatelessWidget {
  const new({required this.typed});

  /// How much of the new lines is written, 0 to 1.
  final double typed;

  static const double _unit = 8;

  // Per line: the indent, then word lengths. A negative word is a keyword.
  static const _lines = [
    [0, -6, 14, 5],
    [0, -6, 9],
    [0],
    [0, -5, 12, 8, 4],
    [2, -3, 7, 16],
    [2, -5, 10, 5, 9],
  ];
  static const _newLines = [
    [2, -3, 8, 12, 6],
    [4, 11, 7, 15],
    [4, -6, 18, 5],
    [2, 9, 4, 13],
    [2, -6, 12],
    [0, 3],
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.weitblickColors;
    final total = _newLines.expand((l) => l.skip(1)).fold(0, (sum, w) => sum + w.abs());
    var left = (total * typed).round();

    Widget line(List<int> words, {int? budget}) {
      var rest = budget ?? 1 << 20;
      return SizedBox(
        height: 24,
        child: Row(
          children: [
            SizedBox(width: words.first * _unit * 1.5),
            for (final word in words.skip(1))
              if (rest > 0)
                Padding(
                  padding: const EdgeInsets.only(right: _unit),
                  child: _Bar(
                    width: () {
                      final n = math.min(word.abs(), rest);
                      rest -= word.abs();
                      return n * _unit;
                    }(),
                    height: 8,
                    color: word < 0
                        ? Color.lerp(colors.surface, colors.pine, 0.7)!
                        : Color.lerp(colors.surface, colors.inkMuted, 0.4)!,
                  ),
                ),
            if (budget != null && rest <= 0) _Bar(width: 2, height: 16, color: colors.ink),
          ],
        ),
      );
    }

    final written = <Widget>[];
    for (final words in _newLines) {
      final length = words.skip(1).fold(0, (sum, w) => sum + w.abs());
      if (left <= length) {
        written.add(line(words, budget: left));
        break;
      }
      written.add(line(words));
      left -= length;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 152,
          child: Padding(
            padding: const EdgeInsets.all(WeitblickSpacing.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final width in const [88.0, 64.0, 104.0, 72.0, 96.0, 56.0])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: WeitblickSpacing.space2),
                    child: _Bar(width: width, height: 8, color: colors.line),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: colors.surface,
            child: Padding(
              padding: const EdgeInsets.all(WeitblickSpacing.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [for (final words in _lines) line(words), ...written],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Bar extends StatelessWidget {
  const new({required this.width, required this.height, required this.color});

  final double width;
  final double height;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(WeitblickRadii.full),
    ),
  );
}
