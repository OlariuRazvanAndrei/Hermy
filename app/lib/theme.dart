import 'package:material_ui/material_ui.dart';

import 'models/mascot_state.dart';

// ------------------------------------------------------------- design tokens
//
// The whole look lives here. Screens never use raw hex values: they ask for
// tokens (`HermesTokens.of(context).action`, `HermesSpace.m`), so light and
// dark themes stay consistent and one change restyles every screen.

/// Colours that stay the same in light and dark (kept for the mascot habitat
/// drawings owned by Darius).
class HermesColors {
  HermesColors._();

  /// The sun, sparkles, the moon's glow.
  static const sun = Color(0xFFF2B33D);

  /// The hill the mascot stands on (daytime).
  static const meadow = Color(0xFFCFE8D8);

  /// Legacy quiet accent kept only for backward compatibility with habitat code.
  static const lavender = Color(0xFFB9A8E8);
}

/// Nature palette tokens that change with the theme. Read with [HermesTokens.of].
///
/// Light (day): Crem background (`#FDEEDB`), Petrol ink & primary actions
/// (`#1E4D5B`), Caramel accent (`#C28452` / AA-normal `#9F6230`), Nisip
/// secondary cards & progress tracks (`#EBC6A0` / soft `#F4DEC4`), and Salvie
/// (`#8FA67A` / AA-normal text `#4E683B`) strictly for success states.
///
/// Dark (night): deep Petrol background (`#13323C`), Crem text (`#FDEEDB`),
/// lifted Petrol surfaces, and the same warm Caramel, Nisip and Salvie accents
/// tuned for WCAG AA contrast (≥ 4.5:1 normal text, ≥ 3:1 large text).
@immutable
class HermesTokens extends ThemeExtension<HermesTokens> {
  const HermesTokens({
    required this.ink,
    required this.mutedInk,
    required this.action,
    required this.onAction,
    required this.accent,
    required this.accentStrong,
    required this.onAccent,
    required this.sand,
    required this.surface,
    required this.secondarySurface,
    required this.sheet,
    required this.background,
    required this.success,
    required this.successInk,
    required this.onSuccess,
    required this.danger,
    required this.outline,
  });

  /// Main text (Petrol by day, Crem by night).
  final Color ink;

  /// Secondary text (hints, captions). Contrast ≥ 4.5:1 on surfaces.
  final Color mutedInk;

  /// Primary buttons and user chat bubbles. Contrast with [onAction] ≥ 4.5:1.
  final Color action;
  final Color onAction;

  /// Warm Caramel accent: hero figures, decorative leaf/blob shapes, highlights.
  final Color accent;

  /// AA-normal Caramel for small labels and primary caramel CTAs (e.g. FAB).
  final Color accentStrong;
  final Color onAccent;

  /// Nisip: progress bar tracks, past chart bars, soft organic accents.
  final Color sand;

  /// Primary card surface.
  final Color surface;

  /// Secondary card surface (soft Nisip by day, lifted Petrol by night).
  final Color secondarySurface;

  /// The organic sheet sliding over the mascot's habitat.
  final Color sheet;

  /// App scaffold background (Crem by day, deep Petrol by night).
  final Color background;

  /// Salvie: STRICTLY for success states (ticked goal circle, sprouting leaf).
  final Color success;

  /// AA-normal Salvie text colour (STRICTLY for success labels like "Bifat azi").
  final Color successInk;

  /// High-contrast checkmark/icon drawn on top of [success].
  final Color onSuccess;

  /// Warm forest-terracotta for errors and exceeded screen limits.
  final Color danger;

  /// Subtle warm hairlines and borders.
  final Color outline;

  static const light = HermesTokens(
    ink: Color(0xFF1E4D5B),
    mutedInk: Color(0xFF456873),
    action: Color(0xFF1E4D5B),
    onAction: Color(0xFFFDEEDB),
    accent: Color(0xFFC28452),
    accentStrong: Color(0xFF9F6230),
    onAccent: Color(0xFFFFFBF5),
    sand: Color(0xFFEBC6A0),
    surface: Color(0xFFFFFBF5),
    secondarySurface: Color(0xFFF4DEC4),
    sheet: Color(0xFFFFF7EC),
    background: Color(0xFFFDEEDB),
    success: Color(0xFF8FA67A),
    successInk: Color(0xFF4E683B),
    onSuccess: Color(0xFF13323C),
    danger: Color(0xFFB54635),
    outline: Color(0xFFE4CBB0),
  );

  static const dark = HermesTokens(
    ink: Color(0xFFFDEEDB),
    mutedInk: Color(0xFFD5CFC2),
    action: Color(0xFFD69764),
    onAction: Color(0xFF13323C),
    accent: Color(0xFFE8B180),
    accentStrong: Color(0xFFD69764),
    onAccent: Color(0xFF13323C),
    sand: Color(0xFFD6B08A),
    surface: Color(0xFF204E5C),
    secondarySurface: Color(0xFF275B6B),
    sheet: Color(0xFF1A424E),
    background: Color(0xFF13323C),
    success: Color(0xFF8FA67A),
    successInk: Color(0xFFAFC69A),
    onSuccess: Color(0xFF13323C),
    danger: Color(0xFFF4A293),
    outline: Color(0xFF326575),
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
    Color? accentStrong,
    Color? onAccent,
    Color? sand,
    Color? surface,
    Color? secondarySurface,
    Color? sheet,
    Color? background,
    Color? success,
    Color? successInk,
    Color? onSuccess,
    Color? danger,
    Color? outline,
  }) =>
      HermesTokens(
        ink: ink ?? this.ink,
        mutedInk: mutedInk ?? this.mutedInk,
        action: action ?? this.action,
        onAction: onAction ?? this.onAction,
        accent: accent ?? this.accent,
        accentStrong: accentStrong ?? this.accentStrong,
        onAccent: onAccent ?? this.onAccent,
        sand: sand ?? this.sand,
        surface: surface ?? this.surface,
        secondarySurface: secondarySurface ?? this.secondarySurface,
        sheet: sheet ?? this.sheet,
        background: background ?? this.background,
        success: success ?? this.success,
        successInk: successInk ?? this.successInk,
        onSuccess: onSuccess ?? this.onSuccess,
        danger: danger ?? this.danger,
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
      accentStrong: Color.lerp(accentStrong, other.accentStrong, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      sand: Color.lerp(sand, other.sand, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      secondarySurface: Color.lerp(secondarySurface, other.secondarySurface, t)!,
      sheet: Color.lerp(sheet, other.sheet, t)!,
      background: Color.lerp(background, other.background, t)!,
      success: Color.lerp(success, other.success, t)!,
      successInk: Color.lerp(successInk, other.successInk, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
    );
  }
}

/// Spacing scale (4-point grid with generous breathing room).
class HermesSpace {
  HermesSpace._();

  static const double xs = 4;
  static const double s = 8;
  static const double m = 16;
  static const double l = 24;
  static const double xl = 32;
}

/// Soft organic corner radii differentiated by surface role.
class HermesRadius {
  HermesRadius._();

  static const double sheet = 34;
  static const double hero = 28;
  static const double card = 24;
  static const double badge = 14;
  static const double field = 28;
}

/// Durations and curves. Motion stays quiet, short (< 400 ms) and ease-out.
class HermesMotion {
  HermesMotion._();

  static const press = Duration(milliseconds: 140);
  static const quick = Duration(milliseconds: 220);
  static const page = Duration(milliseconds: 300);

  /// Circle fill when ticking a goal (~250 ms ease-out).
  static const tickFill = Duration(milliseconds: 250);

  /// Tiny leaf sprout emerging after the tick fills (~400 ms ease-out).
  static const leafSprout = Duration(milliseconds: 400);

  /// Celebratory overlay leaf rain when ticking a goal (~800 ms).
  static const leafBurst = Duration(milliseconds: 800);

  /// Minimal opacity-only feedback for goal check-ins when reduced motion is on.
  static const reducedTickFade = Duration(milliseconds: 150);

  /// Calm, linear rotation cycle for pull-to-refresh and refresh buttons.
  static const refreshRotation = Duration(milliseconds: 1200);

  /// Single staggered botanical growth entrance for the 7-day reclaimed chart.
  static const plantGrow = Duration(milliseconds: 600);

  /// Kept for mascot_habitat sky transitions (owned by Darius).
  static const mood = Duration(milliseconds: 600);

  /// Crisp ease-out for responsive UI transitions.
  static const Curve easeOut = Cubic(0.23, 1, 0.32, 1);

  /// Smooth acceleration/deceleration for on-screen morphs.
  static const Curve easeInOut = Cubic(0.77, 0, 0.175, 1);
}

// ------------------------------------------------------------------- skies
//
// Left untouched on purpose: MascotHabitat and its skies belong to Darius.
// Palette alignment suggestions are documented in docs/CHANGELOG.md.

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
  return darkSky ? HermesTokens.dark.ink : HermesTokens.light.ink;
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
TextStyle mascotVoice({double size = 18}) => _voice(size, 450, height: 1.38);

/// Big headlines (onboarding, login, screen headers, hero figures).
TextStyle headline({double size = 30}) => _voice(size, 680, height: 1.12);

// -------------------------------------------------------------------- theme

ThemeData buildHermesTheme({Brightness brightness = Brightness.light}) {
  final tokens =
      brightness == Brightness.light ? HermesTokens.light : HermesTokens.dark;
  final isDark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: HermesTokens.light.ink,
    brightness: brightness,
    primary: tokens.action,
    onPrimary: tokens.onAction,
    secondary: tokens.accentStrong,
    onSecondary: tokens.onAccent,
    surface: tokens.surface,
    onSurface: tokens.ink,
    onSurfaceVariant: tokens.mutedInk,
    error: tokens.danger,
    onError: tokens.onAccent,
    errorContainer: tokens.danger.withValues(alpha: isDark ? 0.22 : 0.12),
    onErrorContainer: tokens.ink,
    outline: tokens.outline,
    outlineVariant: tokens.outline,
  );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  final text = base.textTheme.apply(bodyColor: tokens.ink, displayColor: tokens.ink);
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
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: headline(size: 24).copyWith(color: tokens.ink),
    ),
    // Flat, tactile cards separated by warm surface tone and hairline outline.
    cardTheme: CardThemeData(
      elevation: 0,
      shadowColor: Colors.transparent,
      color: tokens.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HermesRadius.card),
        side: BorderSide(color: tokens.outline.withValues(alpha: isDark ? 0.7 : 0.85)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: tokens.action,
        foregroundColor: tokens.onAction,
        minimumSize: const Size(64, 52),
        shape: const StadiumBorder(),
        textStyle: text.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: tokens.accentStrong,
        textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: tokens.accentStrong,
      foregroundColor: tokens.onAccent,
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
      selectedColor: tokens.sand.withValues(alpha: isDark ? 0.28 : 0.65),
      backgroundColor: tokens.surface,
      labelStyle: text.labelLarge?.copyWith(
        color: tokens.ink,
        fontWeight: FontWeight.w600,
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return tokens.onAction;
        return tokens.mutedInk;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return tokens.action;
        return tokens.sand.withValues(alpha: isDark ? 0.22 : 0.55);
      }),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: tokens.surface,
        foregroundColor: tokens.ink,
        selectedBackgroundColor: tokens.sand.withValues(alpha: isDark ? 0.3 : 0.65),
        selectedForegroundColor: tokens.ink,
        side: BorderSide(color: tokens.outline),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: tokens.outline.withValues(alpha: 0.7),
      thickness: 1,
      space: 1,
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: tokens.accentStrong,
      linearTrackColor: tokens.sand.withValues(alpha: isDark ? 0.26 : 0.55),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: tokens.ink,
      contentTextStyle: text.bodyMedium?.copyWith(color: tokens.background),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(HermesRadius.card),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: tokens.surface,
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
        borderSide: BorderSide(color: tokens.accentStrong, width: 2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: tokens.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: tokens.sand.withValues(alpha: isDark ? 0.26 : 0.58),
      elevation: 0,
      height: 70,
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
