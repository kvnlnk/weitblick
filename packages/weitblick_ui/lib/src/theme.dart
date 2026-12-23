import 'package:material_ui/material_ui.dart';
import 'package:weitblick_ui/src/tokens.g.dart';
import 'package:weitblick_ui/src/widgets/focus_ring.dart';

/// Minimum height of every interactive control, in logical pixels.
const double minTouchTarget = 44;

/// Returns the Weitblick Material 3 theme for [brightness].
///
/// Colors and fonts come from the generated tokens. The [WeitblickColors] of the theme are
/// registered as a [ThemeExtension]; read them with `context.weitblickColors`.
ThemeData weitblickTheme(Brightness brightness) {
  final c = brightness == Brightness.light ? WeitblickColors.light : WeitblickColors.dark;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.pine,
    onPrimary: c.onPine,
    primaryContainer: c.pineSoft,
    onPrimaryContainer: c.ink,
    secondary: c.pine,
    onSecondary: c.onPine,
    secondaryContainer: c.pineSoft,
    onSecondaryContainer: c.ink,
    // `horizon` is reserved for the break, so the tertiary role stays in the pine family.
    tertiary: c.pine,
    onTertiary: c.onPine,
    tertiaryContainer: c.pineSoft,
    onTertiaryContainer: c.ink,
    error: c.danger,
    onError: c.surfaceRaised,
    surface: c.surface,
    onSurface: c.ink,
    surfaceDim: c.surface,
    surfaceBright: c.surfaceRaised,
    surfaceContainerLowest: c.surfaceRaised,
    surfaceContainerLow: c.surfaceRaised,
    surfaceContainer: c.surfaceRaised,
    surfaceContainerHigh: c.surfaceRaised,
    surfaceContainerHighest: c.surfaceRaised,
    onSurfaceVariant: c.inkMuted,
    outline: c.line,
    outlineVariant: c.line,
    inverseSurface: c.ink,
    onInverseSurface: c.surface,
    inversePrimary: c.pineSoft,
    surfaceTint: Colors.transparent,
  );

  final textTheme = weitblickTextTheme(c);
  final buttonText = WeitblickTextStyles.bodySm.copyWith(fontWeight: FontWeight.w600);
  const buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(WeitblickRadii.md)),
  );
  // Keyboard focus: the ring from the tokens instead of only a faint overlay.
  final focusableButtonShape = WidgetStateProperty.resolveWith(
    (s) => FocusRingBorder.resolve(s, c, radius: WeitblickRadii.md, unfocused: buttonShape),
  );
  const buttonPadding = EdgeInsets.symmetric(horizontal: WeitblickSpacing.space4);
  const buttonMinimumSize = Size(64, minTouchTarget);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    // Fixed density, so desktop does not shrink controls below the 44 px touch target.
    visualDensity: VisualDensity.standard,
    scaffoldBackgroundColor: c.surface,
    canvasColor: c.surface,
    dividerColor: c.line,
    fontFamily: WeitblickFonts.sans,
    package: WeitblickFonts.package,
    textTheme: textTheme,
    extensions: [c],
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.pine,
        foregroundColor: c.onPine,
        minimumSize: buttonMinimumSize,
        padding: buttonPadding,
        textStyle: buttonText,
      ).copyWith(shape: focusableButtonShape),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: c.pine,
        foregroundColor: c.onPine,
        elevation: 0,
        minimumSize: buttonMinimumSize,
        padding: buttonPadding,
        textStyle: buttonText,
      ).copyWith(shape: focusableButtonShape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.ink,
        side: BorderSide(color: c.line),
        minimumSize: buttonMinimumSize,
        padding: buttonPadding,
        textStyle: buttonText,
      ).copyWith(shape: focusableButtonShape),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.inkMuted,
        minimumSize: const Size(minTouchTarget, minTouchTarget),
        padding: const EdgeInsets.symmetric(horizontal: WeitblickSpacing.space3),
        textStyle: buttonText,
      ).copyWith(shape: focusableButtonShape),
    ),
    iconButtonTheme: IconButtonThemeData(
      style:
          IconButton.styleFrom(
            foregroundColor: c.ink,
            minimumSize: const Size(minTouchTarget, minTouchTarget),
          ).copyWith(
            shape: WidgetStateProperty.resolveWith(
              (s) => FocusRingBorder.resolve(s, c, radius: WeitblickRadii.full),
            ),
          ),
    ),
    chipTheme: ChipThemeData(
      shape: WidgetStateOutlinedBorder.resolveWith(
        // 8 px like the Material default the chip has without focus.
        (s) => FocusRingBorder.resolve(s, c, radius: WeitblickSpacing.space2),
      ),
    ),
    cardTheme: CardThemeData(
      color: c.surfaceRaised,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(WeitblickRadii.md)),
        side: BorderSide(color: c.line),
      ),
    ),
    dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
    // An off switch needs a 3:1 outline and thumb (WCAG 1.4.11); the default
    // outline is `line`, about 1.4:1 on `surface-raised`.
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => _enabledOnly(s, s.contains(WidgetState.selected) ? c.onPine : c.inkMuted),
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => _enabledOnly(s, s.contains(WidgetState.selected) ? c.pine : c.surfaceRaised),
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (s) => _enabledOnly(s, s.contains(WidgetState.selected) ? Colors.transparent : c.inkMuted),
      ),
    ),
    // Quiet sliders: no stop dots, a `pine-soft` track like the ring's, flush
    // with the label above it; the vertical padding keeps the 44 px touch target.
    sliderTheme: SliderThemeData(
      inactiveTrackColor: c.pineSoft,
      tickMarkShape: SliderTickMarkShape.noTickMark,
      padding: const EdgeInsets.symmetric(vertical: (minTouchTarget - 20) / 2),
    ),
    iconTheme: IconThemeData(color: c.ink, size: 24),
  );
}

/// [color] for enabled states; `null` (the Material default) when disabled.
Color? _enabledOnly(Set<WidgetState> states, Color color) =>
    states.contains(WidgetState.disabled) ? null : color;

/// The Material [TextTheme] built from the Weitblick text styles in [colors].
TextTheme weitblickTextTheme(WeitblickColors colors) {
  TextStyle ink(TextStyle s) => s.copyWith(color: colors.ink);
  TextStyle muted(TextStyle s) => s.copyWith(color: colors.inkMuted);

  return TextTheme(
    displayLarge: ink(WeitblickTextStyles.display),
    displayMedium: ink(WeitblickTextStyles.title),
    displaySmall: ink(WeitblickTextStyles.title),
    headlineLarge: ink(WeitblickTextStyles.title),
    headlineMedium: ink(WeitblickTextStyles.heading),
    headlineSmall: ink(WeitblickTextStyles.heading),
    titleLarge: ink(WeitblickTextStyles.heading),
    titleMedium: ink(WeitblickTextStyles.body.copyWith(fontWeight: FontWeight.w600)),
    titleSmall: ink(WeitblickTextStyles.bodySm.copyWith(fontWeight: FontWeight.w600)),
    bodyLarge: ink(WeitblickTextStyles.body),
    bodyMedium: ink(WeitblickTextStyles.bodySm),
    bodySmall: muted(WeitblickTextStyles.bodySm),
    labelLarge: ink(WeitblickTextStyles.label),
    labelMedium: muted(WeitblickTextStyles.label),
    labelSmall: muted(WeitblickTextStyles.label),
  );
}

/// Access to the Weitblick colors of the current theme.
extension WeitblickThemeContext on BuildContext {
  /// The [WeitblickColors] registered in the current [Theme], or the light set as fallback.
  WeitblickColors get weitblickColors =>
      Theme.of(this).extension<WeitblickColors>() ?? WeitblickColors.light;
}
