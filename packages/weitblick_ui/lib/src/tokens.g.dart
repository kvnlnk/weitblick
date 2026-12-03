// GENERATED CODE - DO NOT EDIT BY HAND.
// Source: design/tokens.json. Regenerate with `melos run gen` (tool/gen_tokens.dart).

import 'package:material_ui/material_ui.dart';

/// Weitblick colors of one theme, available as a [ThemeExtension].
@immutable
final class WeitblickColors extends ThemeExtension<WeitblickColors> {
  /// Creates a color set.
  const new({
    required this.surface,
    required this.surfaceRaised,
    required this.ink,
    required this.inkMuted,
    required this.line,
    required this.pine,
    required this.onPine,
    required this.pineSoft,
    required this.horizon,
    required this.onHorizon,
    required this.horizonSoft,
    required this.sky,
    required this.danger,
    required this.shadow,
    required this.focusRing,
  });

  /// Colors of the `light` theme.
  static const light = WeitblickColors(
    surface: Color(0xFFF6F3EC),
    surfaceRaised: Color(0xFFFFFFFF),
    ink: Color(0xFF14221F),
    inkMuted: Color(0xFF55635F),
    line: Color(0xFFDDD8CC),
    pine: Color(0xFF1F5A50),
    onPine: Color(0xFFFFFFFF),
    pineSoft: Color(0xFFD6E8E1),
    horizon: Color(0xFFE3A23B),
    onHorizon: Color(0xFF2A1A05),
    horizonSoft: Color(0xFFF8E7C6),
    sky: Color(0xFFBFD6DD),
    danger: Color(0xFFB4412E),
    shadow: Color(0xFF0A1210),
    focusRing: Color(0xFF1F5A50),
  );

  /// Colors of the `dark` theme.
  static const dark = WeitblickColors(
    surface: Color(0xFF12201E),
    surfaceRaised: Color(0xFF1A2B28),
    ink: Color(0xFFEEF1EC),
    inkMuted: Color(0xFFA3B1AC),
    line: Color(0xFF2C3F3B),
    pine: Color(0xFF6FC2AE),
    onPine: Color(0xFF0E1B19),
    pineSoft: Color(0xFF1E3A35),
    horizon: Color(0xFFF0B455),
    onHorizon: Color(0xFF2A1A05),
    horizonSoft: Color(0xFF3A2E17),
    sky: Color(0xFF2E4C57),
    danger: Color(0xFFE8826F),
    shadow: Color(0xFF0A1210),
    focusRing: Color(0xFF6FC2AE),
  );

  /// `surface`: Page background, windows, app background. Warm paper in light, deep pine in dark.
  final Color surface;

  /// `surface-raised`: Cards, tray popover, notification body.
  final Color surfaceRaised;

  /// `ink`: Main text on surface and surface-raised (above 12:1 in both themes).
  final Color ink;

  /// `ink-muted`: Secondary text, labels, timestamps on surface (above 5.5:1).
  final Color inkMuted;

  /// `line`: Dividers and card borders. Never as text color.
  final Color line;

  /// `pine`: Brand color: focus phase, primary buttons, progress ring during the 20 minutes.
  final Color pine;

  /// `on-pine`: Text and icons on pine surfaces.
  final Color onPine;

  /// `pine-soft`: Calm surfaces, ring track, chips in focus state. Text on it: ink.
  final Color pineSoft;

  /// `horizon`: The break moment: reminder, 20-second countdown, 'look up' badge. Use sparingly,
  /// only for the break.
  final Color horizon;

  /// `on-horizon`: Text on horizon surfaces (above 8:1).
  final Color onHorizon;

  /// `horizon-soft`: Background of the break card and the break notification. Text on it: ink.
  final Color horizonSoft;

  /// `sky`: The distance: illustration surfaces, onboarding, empty states. Never for interaction.
  final Color sky;

  /// `danger`: Only errors and destructive actions (e.g. delete statistics). Text on surface.
  final Color danger;

  /// `shadow`: Drop shadow of floating cards (tray popover, break card), dark in both themes, only
  /// at low alpha (about 16%). Never as text or surface color.
  final Color shadow;

  /// `focus-ring`: Keyboard focus: 2px ring in pine with a 2px gap in surface. Alias of `{pine}`.
  final Color focusRing;

  @override
  WeitblickColors copyWith({
    Color? surface,
    Color? surfaceRaised,
    Color? ink,
    Color? inkMuted,
    Color? line,
    Color? pine,
    Color? onPine,
    Color? pineSoft,
    Color? horizon,
    Color? onHorizon,
    Color? horizonSoft,
    Color? sky,
    Color? danger,
    Color? shadow,
    Color? focusRing,
  }) => WeitblickColors(
    surface: surface ?? this.surface,
    surfaceRaised: surfaceRaised ?? this.surfaceRaised,
    ink: ink ?? this.ink,
    inkMuted: inkMuted ?? this.inkMuted,
    line: line ?? this.line,
    pine: pine ?? this.pine,
    onPine: onPine ?? this.onPine,
    pineSoft: pineSoft ?? this.pineSoft,
    horizon: horizon ?? this.horizon,
    onHorizon: onHorizon ?? this.onHorizon,
    horizonSoft: horizonSoft ?? this.horizonSoft,
    sky: sky ?? this.sky,
    danger: danger ?? this.danger,
    shadow: shadow ?? this.shadow,
    focusRing: focusRing ?? this.focusRing,
  );

  @override
  WeitblickColors lerp(WeitblickColors? other, double t) {
    if (other == null) return this;
    return WeitblickColors(
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      line: Color.lerp(line, other.line, t)!,
      pine: Color.lerp(pine, other.pine, t)!,
      onPine: Color.lerp(onPine, other.onPine, t)!,
      pineSoft: Color.lerp(pineSoft, other.pineSoft, t)!,
      horizon: Color.lerp(horizon, other.horizon, t)!,
      onHorizon: Color.lerp(onHorizon, other.onHorizon, t)!,
      horizonSoft: Color.lerp(horizonSoft, other.horizonSoft, t)!,
      sky: Color.lerp(sky, other.sky, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      focusRing: Color.lerp(focusRing, other.focusRing, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WeitblickColors &&
      other.surface == surface &&
      other.surfaceRaised == surfaceRaised &&
      other.ink == ink &&
      other.inkMuted == inkMuted &&
      other.line == line &&
      other.pine == pine &&
      other.onPine == onPine &&
      other.pineSoft == pineSoft &&
      other.horizon == horizon &&
      other.onHorizon == onHorizon &&
      other.horizonSoft == horizonSoft &&
      other.sky == sky &&
      other.danger == danger &&
      other.shadow == shadow &&
      other.focusRing == focusRing;

  @override
  int get hashCode => Object.hashAll([
    surface,
    surfaceRaised,
    ink,
    inkMuted,
    line,
    pine,
    onPine,
    pineSoft,
    horizon,
    onHorizon,
    horizonSoft,
    sky,
    danger,
    shadow,
    focusRing,
  ]);
}

/// Spacing on the 4 px grid, in logical pixels.
abstract final class WeitblickSpacing {
  /// `space-1`: Icon to label, ring thickness.
  static const double space1 = 4;

  /// `space-2`: Gap inside chips and compact rows.
  static const double space2 = 8;

  /// `space-3`: Padding in the tray popover, gap between buttons.
  static const double space3 = 12;

  /// `space-4`: Card padding, default gap.
  static const double space4 = 16;

  /// `space-6`: Gap between sections, window margin.
  static const double space6 = 24;

  /// `space-8`: Air around the timer in the break view.
  static const double space8 = 32;

  /// `space-12`: Large empty areas in onboarding.
  static const double space12 = 48;
}

/// Corner radii, in logical pixels.
abstract final class WeitblickRadii {
  /// `radius-sm`: Chips, inputs, small badges.
  static const double sm = 6;

  /// `radius-md`: Buttons, cards, notifications.
  static const double md = 12;

  /// `radius-lg`: Break card, bottom sheets, large illustration surfaces.
  static const double lg = 20;

  /// `radius-full`: Pill buttons, progress ring caps, avatar.
  static const double full = 999;
}

/// Font families, bundled as assets of `package:weitblick_ui`.
abstract final class WeitblickFonts {
  /// Package that bundles the fonts; pass it as `TextStyle.package`.
  static const String package = 'weitblick_ui';

  /// `display` family.
  static const String display = 'Bricolage Grotesque';

  /// `sans` family.
  static const String sans = 'Atkinson Hyperlegible Next';

  /// `mono` family.
  static const String mono = 'Atkinson Hyperlegible Mono';
}

/// Text styles without color; the theme applies `ink` or `ink-muted`.
abstract final class WeitblickTextStyles {
  /// `display`: Bricolage Grotesque 56/60, weight 700.
  static const TextStyle display = TextStyle(
    fontFamily: WeitblickFonts.display,
    package: WeitblickFonts.package,
    fontSize: 56,
    height: 60 / 56,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w700,
  );

  /// `title`: Bricolage Grotesque 32/38, weight 600.
  static const TextStyle title = TextStyle(
    fontFamily: WeitblickFonts.display,
    package: WeitblickFonts.package,
    fontSize: 32,
    height: 38 / 32,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w600,
  );

  /// `heading`: Bricolage Grotesque 22/28, weight 600.
  static const TextStyle heading = TextStyle(
    fontFamily: WeitblickFonts.display,
    package: WeitblickFonts.package,
    fontSize: 22,
    height: 28 / 22,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w600,
  );

  /// `body`: Atkinson Hyperlegible Next 16/24, weight 400.
  static const TextStyle body = TextStyle(
    fontFamily: WeitblickFonts.sans,
    package: WeitblickFonts.package,
    fontSize: 16,
    height: 24 / 16,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w400,
  );

  /// `body-sm`: Atkinson Hyperlegible Next 14/20, weight 400.
  static const TextStyle bodySm = TextStyle(
    fontFamily: WeitblickFonts.sans,
    package: WeitblickFonts.package,
    fontSize: 14,
    height: 20 / 14,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w400,
  );

  /// `label`: Atkinson Hyperlegible Next 13/16, weight 600.
  static const TextStyle label = TextStyle(
    fontFamily: WeitblickFonts.sans,
    package: WeitblickFonts.package,
    fontSize: 13,
    height: 16 / 13,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w600,
  );

  /// `timer`: Atkinson Hyperlegible Mono 72/72, weight 500.
  static const TextStyle timer = TextStyle(
    fontFamily: WeitblickFonts.mono,
    package: WeitblickFonts.package,
    fontSize: 72,
    height: 72 / 72,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w500,
  );

  /// `timer-sm`: Atkinson Hyperlegible Mono 28/32, weight 500.
  static const TextStyle timerSm = TextStyle(
    fontFamily: WeitblickFonts.mono,
    package: WeitblickFonts.package,
    fontSize: 28,
    height: 32 / 28,
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: FontWeight.w500,
  );
}
