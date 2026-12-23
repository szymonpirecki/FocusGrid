import 'package:material_ui/material_ui.dart';

import 'game_accent_palette.dart';

/// Semantic color tokens for FocusGrid ("Terminal Wayfinding" visual system).
///
/// Uses a matte night-terminal departure board palette (`#111111` ground,
/// `#1E1E1E` tiles) paired with the Retro Bauhaus accent palette
/// (defaulting to Bauhaus Orange `#F48C37` for Schulte).
@immutable
final class FocusGridPalette extends ThemeExtension<FocusGridPalette> {
  final Color ground;
  final Color headerBg;
  final Color headerInk;
  final Color headerMuted;
  final Color headerAccent;

  final Color card;
  final Color cardFound;
  final Color cardEmpty;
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
  final Color errorGlow;
  final Color lockoutTint;
  final Color surfaceElevated;
  final Color barrier;

  const FocusGridPalette({
    required this.ground,
    required this.headerBg,
    required this.headerInk,
    required this.headerMuted,
    required this.headerAccent,
    required this.card,
    required this.cardFound,
    required this.cardEmpty,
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
    required this.errorGlow,
    required this.lockoutTint,
    required this.surfaceElevated,
    required this.barrier,
  });

  static const FocusGridPalette dark = FocusGridPalette(
    ground: Color(0xFF111111),
    headerBg: GameAccentPalette.schulte,
    headerInk: Color(0xFF0B0B0B),
    headerMuted: Color(0xFF422106),
    headerAccent: Color(0xFF0B0B0B),
    card: Color(0xFF1E1E1E),
    cardFound: Color(0xFF161616),
    cardEmpty: Color(0xFF151515),
    border: Color(0xFF3E3E3E),
    borderFound: Color(0xFF262626),
    ink: Color(0xFFFFFFFF),
    inkMuted: Color(0xFFA3A3A3),
    inkFound: Color(0xFF4A4A4A),
    badgeBg: GameAccentPalette.schulte,
    badgeInk: Color(0xFF0B0B0B),
    accent: GameAccentPalette.schulte,
    onAccent: Color(0xFF0B0B0B),
    error: Color(0xFFFF3B30),
    errorGlow: Color(0xCCFF3B30),
    lockoutTint: Color(0x881C1C1C),
    surfaceElevated: Color(0xFF181818),
    barrier: Color(0xEB181818),
  );

  static FocusGridPalette of(BuildContext context) {
    return Theme.of(context).extension<FocusGridPalette>() ?? dark;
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
    Color? cardEmpty,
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
    Color? errorGlow,
    Color? lockoutTint,
    Color? surfaceElevated,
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
      cardEmpty: cardEmpty ?? this.cardEmpty,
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
      errorGlow: errorGlow ?? this.errorGlow,
      lockoutTint: lockoutTint ?? this.lockoutTint,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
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
      cardEmpty: Color.lerp(cardEmpty, other.cardEmpty, t)!,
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
      errorGlow: Color.lerp(errorGlow, other.errorGlow, t)!,
      lockoutTint: Color.lerp(lockoutTint, other.lockoutTint, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      barrier: Color.lerp(barrier, other.barrier, t)!,
    );
  }
}

/// Centralized Material 3 theme definition for FocusGrid (dark-only).
abstract final class AppTheme {
  static ThemeData dark() =>
      _buildTheme(Brightness.dark, FocusGridPalette.dark);

  static ThemeData _buildTheme(Brightness brightness, FocusGridPalette p) {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: GameAccentPalette.schulte,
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
      fontFamily: 'Plus Jakarta Sans',
      fontFamilyFallback: const ['system-ui', 'sans-serif'],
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
