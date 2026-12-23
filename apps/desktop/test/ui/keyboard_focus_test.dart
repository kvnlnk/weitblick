import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:material_ui/material_ui.dart';
import 'package:weitblick_core/weitblick_core.dart';
import 'package:weitblick_desktop/src/l10n/app_localizations.dart';
import 'package:weitblick_desktop/src/platform/ports.dart';
import 'package:weitblick_desktop/src/ui/fit_content.dart';
import 'package:weitblick_desktop/src/ui/language_picker.dart';
import 'package:weitblick_desktop/src/ui/settings_page.dart';
import 'package:weitblick_desktop/src/ui/welcome_page.dart';
import 'package:weitblick_desktop/src/ui/window_sizes.dart';
import 'package:weitblick_desktop_platform/weitblick_desktop_platform.dart';
import 'package:weitblick_ui/weitblick_ui.dart';

import '../helpers/host.dart';
import '../helpers/samples.dart';

// Tabs through the real windows and checks the rendered pixels: every stop has
// the 2 px `focus-ring` behind a 2 px gap in `surface`, fully inside the window.
void main() {
  late OwlAssets owl;
  setUpAll(() async => owl = await loadOwlAssetsForTest());

  final linux = TargetPlatformVariant.only(TargetPlatform.linux);
  const capture = Key('capture');

  Future<void> pumpWindow(
    WidgetTester tester,
    Widget content, {
    required Size size,
    required Brightness brightness,
    required Locale locale,
  }) async {
    useView(tester, size);
    await tester.pumpWidget(
      host(
        RepaintBoundary(
          key: capture,
          child: Builder(
            builder: (context) => Localizations.override(
              context: context,
              locale: locale,
              child: backdrop(content, brightness: brightness),
            ),
          ),
        ),
        brightness: brightness,
      ),
    );
    await tester.pumpAndSettle();
  }

  Rect focusedRect() {
    final context = FocusManager.instance.primaryFocus!.context!;
    final box = context.findRenderObject()! as RenderBox;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    // On a slider the ring stays inside the touch area, clear of the label above.
    final onSlider = context.findAncestorWidgetOfExactType<Slider>() != null;
    return onSlider
        ? const EdgeInsets.symmetric(vertical: FocusRingMetrics.extent).deflateRect(rect)
        : rect;
  }

  Future<void> expectRing(WidgetTester tester, WeitblickColors colors, String reason) async {
    final rect = focusedRect();
    final window = Offset.zero & tester.view.physicalSize;
    final outer = rect.inflate(FocusRingMetrics.extent);
    expect(
      window.inflate(0.01).contains(outer.topLeft) &&
          window.inflate(0.01).contains(outer.bottomRight),
      isTrue,
      reason: '$reason: $outer is cut off by $window',
    );

    late ByteData pixels;
    late int width;
    await tester.runAsync(() async {
      final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(capture));
      final image = await boundary.toImage();
      width = image.width;
      pixels = (await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!;
      image.dispose();
    });
    Color at(int x, int y) {
      final i = (y * width + x) * 4;
      return Color.fromARGB(
        pixels.getUint8(i + 3),
        pixels.getUint8(i),
        pixels.getUint8(i + 1),
        pixels.getUint8(i + 2),
      );
    }

    // A 2 px band always covers one whole pixel, also at fractional positions.
    int px(double start) => (start - 0.01).ceil();
    final cx = rect.center.dx.floor();
    final cy = rect.center.dy.floor();
    for (final (side, ring, gap) in [
      ('left', at(px(rect.left - 4), cy), at(px(rect.left - 2), cy)),
      ('right', at(px(rect.right + 2), cy), at(px(rect.right), cy)),
      ('top', at(cx, px(rect.top - 4)), at(cx, px(rect.top - 2))),
      ('bottom', at(cx, px(rect.bottom + 2)), at(cx, px(rect.bottom))),
    ]) {
      expect(ring, isSameColorAs(colors.focusRing, threshold: 0.02), reason: '$reason, $side ring');
      expect(gap, isSameColorAs(colors.surface, threshold: 0.02), reason: '$reason, $side gap');
    }
  }

  /// Presses Tab [stops] times (Shift+Tab if [backwards]) and checks each stop.
  Future<void> tabThrough(
    WidgetTester tester,
    WeitblickColors colors,
    int stops, {
    bool backwards = false,
  }) async {
    final seen = <FocusNode>{};
    for (var i = 0; i < stops; i++) {
      if (backwards) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      if (backwards) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      seen.add(FocusManager.instance.primaryFocus!);
      await expectRing(tester, colors, 'stop ${i + 1}');
    }
    expect(seen, hasLength(stops), reason: 'every stop is another control');
  }

  Widget settings() => SettingsPage(
    settings: const WeitblickSettings(quietHours: [SettingsPage.defaultQuietHours]),
    onChanged: (_) {},
    version: '0.1.0',
    diagnostics: const ActivityDiagnostics(
      idleBackend: 'GNOME Mutter',
      lockBackend: 'logind',
      fullscreenBackend: 'x11',
    ),
    owlAssets: owl,
  );

  for (final brightness in Brightness.values) {
    final colors = brightness == Brightness.light ? WeitblickColors.light : WeitblickColors.dark;
    for (final locale in AppLocalizations.supportedLocales) {
      final name = '${brightness.name}, ${locale.languageCode}';

      testWidgets('settings: every control shows the ring ($name)', (tester) async {
        await pumpWindow(
          tester,
          settings(),
          size: WindowSizes.settings,
          brightness: brightness,
          locale: locale,
        );
        // 3 sliders, 4 switches, 2 times, 7 weekdays, 2 x 3 segments, details, licenses.
        await tabThrough(tester, colors, 24);
      }, variant: linux);

      testWidgets('welcome: every control shows the ring ($name)', (tester) async {
        await pumpWindow(
          tester,
          WelcomePage(
            settings: const WeitblickSettings(),
            onChanged: (_) {},
            onStart: () {},
            onTryBreak: () {},
            traySupported: true,
            owlAssets: owl,
          ),
          size: WindowSizes.of(WindowMode.welcome),
          brightness: brightness,
          locale: locale,
        );
        await tabThrough(tester, colors, 6);
      }, variant: linux);

      testWidgets('popover: every control shows the ring ($name)', (tester) async {
        await pumpWindow(
          tester,
          FitContent(
            alignment: Alignment.topRight,
            onSize: (_) {},
            child: samplePopover(EnginePhase.focusing, owl),
          ),
          size: WindowSizes.popover,
          brightness: brightness,
          locale: locale,
        );
        await tabThrough(tester, colors, 3);
      }, variant: linux);
    }

    testWidgets('settings: Shift+Tab reveals the whole ring too (${brightness.name})', (
      tester,
    ) async {
      await pumpWindow(
        tester,
        settings(),
        size: WindowSizes.settings,
        brightness: brightness,
        locale: const Locale('de'),
      );
      await tabThrough(tester, colors, 4);
      await tabThrough(tester, colors, 3, backwards: true);
    }, variant: linux);

    testWidgets('stacked language choices show the ring (${brightness.name})', (tester) async {
      await pumpWindow(
        tester,
        Material(
          child: Padding(
            padding: const EdgeInsets.all(WeitblickSpacing.space6),
            child: LanguagePicker(value: LanguagePreference.system, onChanged: (_) {}),
          ),
        ),
        size: const Size(300, 400),
        brightness: brightness,
        locale: const Locale('en'),
      );
      expect(find.byType(RadioListTile<LanguagePreference>), findsNWidgets(3));
      await tabThrough(tester, colors, 1);
    }, variant: linux);
  }

  for (final locale in AppLocalizations.supportedLocales) {
    testWidgets('sliders have a name, value and focus for screen readers ($locale)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpWindow(
        tester,
        settings(),
        size: WindowSizes.settings,
        brightness: Brightness.light,
        locale: locale,
      );
      final l10n = lookupAppLocalizations(locale);
      for (final (label, value) in [
        (l10n.settingInterval, l10n.minutesValue(20)),
        (l10n.settingBreakLength, l10n.secondsValue(20)),
        (l10n.settingRestThreshold, l10n.minutesValue(5)),
      ]) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pumpAndSettle();
        expect(
          focusedRect().top - FocusRingMetrics.extent,
          greaterThanOrEqualTo(tester.getRect(find.text(label)).bottom),
          reason: 'the ring does not cover the label',
        );
        final node = tester.getSemantics(find.text(label));
        expect(node.label, startsWith(label));
        expect(
          node,
          isSemantics(
            isSlider: true,
            value: value,
            isFocused: true,
            hasIncreaseAction: true,
            hasDecreaseAction: true,
          ),
        );
      }
      handle.dispose();
    }, variant: linux);

    testWidgets('technical details start at the left edge ($locale)', (tester) async {
      await pumpWindow(
        tester,
        settings(),
        size: const Size(560, 1900),
        brightness: Brightness.light,
        locale: locale,
      );
      final l10n = lookupAppLocalizations(locale);
      final title = find.text(l10n.aboutTechnicalDetails);
      await tester.tap(title);
      await tester.pumpAndSettle();
      for (final text in [
        l10n.aboutIdleBackend('GNOME Mutter'),
        l10n.aboutLockBackend('logind'),
        l10n.aboutFullscreenBackend('x11'),
      ]) {
        expect(tester.getTopLeft(find.text(text)).dx, tester.getTopLeft(title).dx, reason: text);
      }
    }, variant: linux);
  }
}
