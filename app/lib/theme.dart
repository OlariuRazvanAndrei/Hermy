import 'package:material_ui/material_ui.dart';

import 'models/mascot_state.dart';

// ------------------------------------------------------------- design tokens
//
// The whole look lives here. Screens never use raw hex values: they ask for
// tokens (`HermesTokens.of(context).action`, `HermesSpace.m`), so light and
// dark themes stay consistent and one change restyles every screen.

/// Colours that stay the same in light and dark (they belong to the drawings).
class HermesColors {
  HermesColors._();

  /// The sun, sparkles, the moon's glow.
  static const sun = Color(0xFFF2B33D);

  /// The hill the mascot stands on (daytime).
  static const meadow = Color(0xFFCFE8D8);

  /// Lavender: the colour of quiet things (night sky, page dots, selection).
  static const lavender = Color(0xFFB9A8E8);
}

/// Colours that change with the theme. Read with [HermesTokens.of].
@immutable
class HermesTokens extends ThemeExtension<HermesTokens> {
  const HermesTokens({
    required this.ink,
    required this.mutedInk,
    required this.action,
    required this.onAction,
    required this.accent,
    required this.sheet,
    required this.background,
    required this.outline,
  });

  /// Main text. Indigo-slate, not black: it belongs with the lavender.
  final Color ink;

  /// Secondary text (hints, captions).
  final Color mutedInk;

  /// Buttons and the user's own messages. Contrast with [onAction] ≥ 4.5:1.
  final Color action;
  final Color onAction;

  /// Lavender accent: selection, page dots, quiet highlights.
  final Color accent;

  /// The layer that slides over the mascot's sky.
  final Color sheet;

  /// Behind everything (warm cream by day, night indigo by night).
  final Color background;

  /// Hairlines and chip borders.
  final Color outline;

  static const light = HermesTokens(
    ink: Color(0xFF2A2F45),
    mutedInk: Color(0xFF636A82),
    action: Color(0xFF22806F),
    onAction: Colors.white,
    accent: HermesColors.lavender,
    sheet: Color(0xFFFBF7F0),
    background: Color(0xFFF3EEE4),
    outline: Color(0xFFE2DCEC),
  );

  static const dark = HermesTokens(
    ink: Color(0xFFECEAF6),
    mutedInk: Color(0xFFA9A8C2),
    action: Color(0xFF7FD8C3),
    onAction: Color(0xFF0E3B33),
    accent: Color(0xFFCBBEF5),
    sheet: Color(0xFF23263B),
    background: Color(0xFF171A2C),
    outline: Color(0xFF3A3D57),
  );

  static HermesTokens of(BuildContext context) =>
      Theme.of(context).extension<HermesTokens>() ?? light;

  @override
  HermesTokens copyWith({
    Color? ink,
    Color? mutedInk,
    Color? action,
    Color? onAction,
    Color? accent,
    Color? sheet,
    Color? background,
    Color? outline,
  }) =>
      HermesTokens(
        ink: ink ?? this.ink,
        mutedInk: mutedInk ?? this.mutedInk,
        action: action ?? this.action,
        onAction: onAction ?? this.onAction,
        accent: accent ?? this.accent,
        sheet: sheet ?? this.sheet,
        background: background ?? this.background,
        outline: outline ?? this.outline,
      );

  @override
  HermesTokens lerp(HermesTokens? other, double t) {
    if (other == null) return this;
    return HermesTokens(
      ink: Color.lerp(ink, other.ink, t)!,
      mutedInk: Color.lerp(mutedInk, other.mutedInk, t)!,
      action: Color.lerp(action, other.action, t)!,
      onAction: Color.lerp(onAction, other.onAction, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      sheet: Color.lerp(sheet, other.sheet, t)!,
      background: Color.lerp(background, other.background, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
    );
  }
}

/// Spacing scale (4-point grid).
class HermesSpace {
  HermesSpace._();

  static const double xs = 4;
  static const double s = 8;
  static const double m = 16;
  static const double l = 24;
  static const double xl = 32;
}

/// Corner radii, by role, so bigger layers get rounder corners.
class HermesRadius {
  HermesRadius._();

  static const double sheet = 32;
  static const double card = 20;
  static const double field = 26;
}

/// Durations and curves. Motion answers something: a tap, a page, a new mood.
class HermesMotion {
  HermesMotion._();

  static const press = Duration(milliseconds: 140);
  static const quick = Duration(milliseconds: 200);
  static const page = Duration(milliseconds: 350);

  /// Short stagger step between entering sections or cards.
  static const stagger = Duration(milliseconds: 45);

  /// The sky changing with the mascot's state.
  static const mood = Duration(milliseconds: 600);

  /// Crisp ease-out for entrances and tactile interactions.
  static const Curve easeOut = Cubic(0.23, 1, 0.32, 1);

  /// Smooth acceleration/deceleration for on-screen morphs.
  static const Curve easeInOut = Cubic(0.77, 0, 0.175, 1);
}

// ------------------------------------------------------------------- skies

/// The sky behind the mascot is its mood: the weather changes with the state
/// that comes from the backend. Top colour first. At night (dark theme) every
/// sky is dimmed, so the habitat doesn't glare in a dark room.
List<Color> skyFor(MascotState state, {Brightness brightness = Brightness.light}) {
  final day = switch (state) {
    MascotState.excited => const [Color(0xFFFFD36E), Color(0xFFFFF2CC)],
    MascotState.happy => const [Color(0xFF8FD3EE), Color(0xFFDDF3FA)],
    MascotState.neutral => const [Color(0xFFC9D6EE), Color(0xFFEFF1F8)],
    MascotState.sad => const [Color(0xFF97A5B1), Color(0xFFD3DAE0)],
    MascotState.sleepy => const [Color(0xFF1F2450), Color(0xFF4A4F86)],
  };
  if (brightness == Brightness.light || state == MascotState.sleepy) return day;
  const dusk = Color(0xFF171A2C);
  return [for (final color in day) Color.lerp(color, dusk, 0.3)!];
}

/// The hill goes darker at night and greyer under clouds.
Color hillFor(MascotState state, {Brightness brightness = Brightness.light}) {
  final day = switch (state) {
    MascotState.sleepy => const Color(0xFF7E978C),
    MascotState.sad => const Color(0xFFB5C7BD),
    _ => HermesColors.meadow,
  };
  if (brightness == Brightness.light) return day;
  return Color.lerp(day, const Color(0xFF171A2C), 0.4)!;
}

/// Text and icons drawn over the sky: light on dark skies, ink on light ones.
Color onSkyFor(MascotState state, {Brightness brightness = Brightness.light}) {
  final darkSky = state == MascotState.sleepy || brightness == Brightness.dark;
  return darkSky ? Colors.white : HermesTokens.light.ink;
}

// --------------------------------------------------------------- typography

/// Bricolage Grotesque is one variable font file, so weights are set with
/// font variations instead of separate files. No colour here: text takes it
/// from the theme, so the same style works in light and dark.
const String _voiceFamily = 'BricolageGrotesque';

TextStyle _voice(double size, double weight, {double height = 1.2}) => TextStyle(
      fontFamily: _voiceFamily,
      fontSize: size,
      height: height,
      fontWeight: weight >= 600 ? FontWeight.w600 : FontWeight.w400,
      fontVariations: [FontVariation('wght', weight)],
    );

/// How the mascot talks: its messages use its own typeface, the user and the
/// interface use the system one. So you can tell who speaks without bubbles.
TextStyle mascotVoice({double size = 18}) => _voice(size, 450, height: 1.35);

/// Big headlines (onboarding, login, the reminder time).
TextStyle headline({double size = 30}) => _voice(size, 680, height: 1.1);

// -------------------------------------------------------------------- theme

ThemeData buildHermesTheme({Brightness brightness = Brightness.light}) {
  final tokens =
      brightness == Brightness.light ? HermesTokens.light : HermesTokens.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: HermesTokens.light.action,
    brightness: brightness,
    primary: tokens.action,
    onPrimary: tokens.onAction,
    secondary: tokens.accent,
    surface: tokens.sheet,
    onSurface: tokens.ink,
    onSurfaceVariant: tokens.mutedInk,
    outline: tokens.outline,
    outlineVariant: tokens.outline,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  final text = base.textTheme.apply(bodyColor: tokens.ink, displayColor: tokens.ink);
  final cardColor = brightness == Brightness.light ? Colors.white : const Color(0xFF2B2E46);
  return base.copyWith(
    extensions: [tokens],
    scaffoldBackgroundColor: tokens.background,
    textTheme: text.copyWith(
      headlineLarge: headline(size: 34).copyWith(color: tokens.ink),
      headlineMedium: headline(size: 30).copyWith(color: tokens.ink),
      headlineSmall: headline(size: 26).copyWith(color: tokens.ink),
      titleLarge: headline(size: 22).copyWith(color: tokens.ink),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: tokens.background,
      foregroundColor: tokens.ink,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: headline(size: 22).copyWith(color: tokens.ink),
    ),
    // Restrained: a soft lavender-tinted shadow and a hairline outline so cards
    // separate cleanly from both cream day sheets and deep night surfaces.
    cardTheme: CardThemeData(
      elevation: 1,
      shadowColor: tokens.accent.withValues(alpha: 0.35),
      color: cardColor,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HermesRadius.card),
        side: BorderSide(color: tokens.outline.withValues(alpha: 0.75)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: const StadiumBorder(),
        textStyle: text.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: tokens.action,
      foregroundColor: tokens.onAction,
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      shape: const StadiumBorder(),
      extendedTextStyle: text.labelLarge?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
      ),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide(color: tokens.outline),
      selectedColor: tokens.accent.withValues(alpha: 0.45),
      backgroundColor: cardColor,
      labelStyle: text.labelLarge?.copyWith(
        color: tokens.ink,
        fontWeight: FontWeight.w600,
      ),
    ),
    dividerTheme: DividerThemeData(
      color: tokens.outline.withValues(alpha: 0.75),
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: tokens.action,
      linearTrackColor: tokens.outline.withValues(alpha: 0.45),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: tokens.ink,
      contentTextStyle: text.bodyMedium?.copyWith(color: tokens.sheet),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HermesRadius.card),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardColor,
      hintStyle: TextStyle(color: tokens.mutedInk),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(HermesRadius.field),
        borderSide: BorderSide(color: tokens.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(HermesRadius.field),
        borderSide: BorderSide(color: tokens.outline),
      ),
      // Focus must be visible (accessibility), not only a colour shift.
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(HermesRadius.field),
        borderSide: BorderSide(color: tokens.action, width: 2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: cardColor,
      indicatorColor: tokens.accent.withValues(alpha: 0.45),
      elevation: 0,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(color: selected ? tokens.ink : tokens.mutedInk);
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return text.labelMedium?.copyWith(
          color: selected ? tokens.ink : tokens.mutedInk,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        );
      }),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: tokens.sheet,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(HermesRadius.sheet)),
      ),
    ),
  );
}
