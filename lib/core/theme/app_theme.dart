import 'package:material_ui/material_ui.dart';

/// Semantic color tokens for FocusGrid ("Terminal Wayfinding" visual system).
///
/// Light mode uses the Schiphol-inspired signal yellow ground with sign-black
/// bands and crisp white 2px-bordered tiles. Dark mode inverts into a matte
/// night-terminal departure board with signal-yellow indicators.
@immutable
final class FocusGridPalette extends ThemeExtension<FocusGridPalette> {
  final Color ground;
  final Color headerBg;
  final Color headerInk;
  final Color headerMuted;
  final Color headerAccent;

  final Color card;
  final Color cardFound;
  final Color border;
  final Color borderFound;

  final Color ink;
  final Color inkMuted;
  final Color inkFound;

  final Color badgeBg;
  final Color badgeInk;
  final Color accent;
  final Color onAccent;

  final Color error;
  final Color errorSoft;
  final Color barrier;

  const FocusGridPalette({
    required this.ground,
    required this.headerBg,
    required this.headerInk,
    required this.headerMuted,
    required this.headerAccent,
    required this.card,
    required this.cardFound,
    required this.border,
    required this.borderFound,
    required this.ink,
    required this.inkMuted,
    required this.inkFound,
    required this.badgeBg,
    required this.badgeInk,
    required this.accent,
    required this.onAccent,
    required this.error,
    required this.errorSoft,
    required this.barrier,
  });

  static const FocusGridPalette light = FocusGridPalette(
    ground: Color(0xFFF5C400),
    headerBg: Color(0xFF0B0B0B),
    headerInk: Color(0xFFFFFFFF),
    headerMuted: Color(0xFFA3A3A3),
    headerAccent: Color(0xFFF5C400),
    card: Color(0xFFFFFFFF),
    cardFound: Color(0xFFE0B200),
    border: Color(0xFF0B0B0B),
    borderFound: Color(0xFFC9A000),
    ink: Color(0xFF0B0B0B),
    inkMuted: Color(0xFF3A3200),
    inkFound: Color(0xFF9C7B00),
    badgeBg: Color(0xFF0B0B0B),
    badgeInk: Color(0xFFF5C400),
    accent: Color(0xFF0B0B0B),
    onAccent: Color(0xFFFFFFFF),
    error: Color(0xFFD92D20),
    errorSoft: Color(0xFFFEE4E2),
    barrier: Color(0xEB181818),
  );

  static const FocusGridPalette dark = FocusGridPalette(
    ground: Color(0xFF111111),
    headerBg: Color(0xFFF5C400),
    headerInk: Color(0xFF0B0B0B),
    headerMuted: Color(0xFF3F3500),
    headerAccent: Color(0xFF0B0B0B),
    card: Color(0xFF1E1E1E),
    cardFound: Color(0xFF161616),
    border: Color(0xFF3E3E3E),
    borderFound: Color(0xFF262626),
    ink: Color(0xFFFFFFFF),
    inkMuted: Color(0xFFA3A3A3),
    inkFound: Color(0xFF4A4A4A),
    badgeBg: Color(0xFFF5C400),
    badgeInk: Color(0xFF0B0B0B),
    accent: Color(0xFFF5C400),
    onAccent: Color(0xFF0B0B0B),
    error: Color(0xFFEF4444),
    errorSoft: Color(0xFF3B1515),
    barrier: Color(0xEB181818),
  );

  static FocusGridPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<FocusGridPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  FocusGridPalette copyWith({
    Color? ground,
    Color? headerBg,
    Color? headerInk,
    Color? headerMuted,
    Color? headerAccent,
    Color? card,
    Color? cardFound,
    Color? border,
    Color? borderFound,
    Color? ink,
    Color? inkMuted,
    Color? inkFound,
    Color? badgeBg,
    Color? badgeInk,
    Color? accent,
    Color? onAccent,
    Color? error,
    Color? errorSoft,
    Color? barrier,
  }) {
    return FocusGridPalette(
      ground: ground ?? this.ground,
      headerBg: headerBg ?? this.headerBg,
      headerInk: headerInk ?? this.headerInk,
      headerMuted: headerMuted ?? this.headerMuted,
      headerAccent: headerAccent ?? this.headerAccent,
      card: card ?? this.card,
      cardFound: cardFound ?? this.cardFound,
      border: border ?? this.border,
      borderFound: borderFound ?? this.borderFound,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      inkFound: inkFound ?? this.inkFound,
      badgeBg: badgeBg ?? this.badgeBg,
      badgeInk: badgeInk ?? this.badgeInk,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      error: error ?? this.error,
      errorSoft: errorSoft ?? this.errorSoft,
      barrier: barrier ?? this.barrier,
    );
  }

  @override
  FocusGridPalette lerp(FocusGridPalette? other, double t) {
    if (other is! FocusGridPalette) return this;
    return FocusGridPalette(
      ground: Color.lerp(ground, other.ground, t)!,
      headerBg: Color.lerp(headerBg, other.headerBg, t)!,
      headerInk: Color.lerp(headerInk, other.headerInk, t)!,
      headerMuted: Color.lerp(headerMuted, other.headerMuted, t)!,
      headerAccent: Color.lerp(headerAccent, other.headerAccent, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardFound: Color.lerp(cardFound, other.cardFound, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderFound: Color.lerp(borderFound, other.borderFound, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      inkFound: Color.lerp(inkFound, other.inkFound, t)!,
      badgeBg: Color.lerp(badgeBg, other.badgeBg, t)!,
      badgeInk: Color.lerp(badgeInk, other.badgeInk, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorSoft: Color.lerp(errorSoft, other.errorSoft, t)!,
      barrier: Color.lerp(barrier, other.barrier, t)!,
    );
  }
}

/// Centralized Material 3 theme definitions for FocusGrid.
abstract final class AppTheme {
  static ThemeData light() =>
      _buildTheme(Brightness.light, FocusGridPalette.light);

  static ThemeData dark() =>
      _buildTheme(Brightness.dark, FocusGridPalette.dark);

  static ThemeData _buildTheme(Brightness brightness, FocusGridPalette p) {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: const Color(0xFFF5C400),
          brightness: brightness,
        ).copyWith(
          primary: p.accent,
          onPrimary: p.onAccent,
          surface: p.ground,
          onSurface: p.ink,
          onSurfaceVariant: p.inkMuted,
          surfaceContainerLow: p.card,
          surfaceContainerHigh: p.card,
          surfaceContainerHighest: p.cardFound,
          outlineVariant: p.border,
          error: p.error,
        );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Helvetica',
      fontFamilyFallback: const ['Helvetica Neue', 'Arial', 'sans-serif'],
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.ground,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.headerBg,
        foregroundColor: p.headerInk,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        elevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: p.onAccent,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          backgroundColor: p.card,
          side: BorderSide(color: p.border, width: 2),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.ink,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    );
  }
}
