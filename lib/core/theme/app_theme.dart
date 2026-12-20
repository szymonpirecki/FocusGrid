import 'package:material_ui/material_ui.dart';

/// Semantic color tokens for FocusGrid, supporting both light ("Paper Zen")
/// and warm dark themes via [ThemeExtension].
@immutable
final class FocusGridPalette extends ThemeExtension<FocusGridPalette> {
  final Color paper;
  final Color card;
  final Color cardFound;
  final Color border;
  final Color borderSubtle;

  final Color ink;
  final Color inkMuted;
  final Color inkFaded;

  final Color accent;
  final Color accentSoft;
  final Color accentShadow;

  final Color gold;
  final Color goldSoft;
  final Color goldBorder;

  final Color error;
  final Color errorSoft;
  final Color shadow;
  final Color barrier;

  const FocusGridPalette({
    required this.paper,
    required this.card,
    required this.cardFound,
    required this.border,
    required this.borderSubtle,
    required this.ink,
    required this.inkMuted,
    required this.inkFaded,
    required this.accent,
    required this.accentSoft,
    required this.accentShadow,
    required this.gold,
    required this.goldSoft,
    required this.goldBorder,
    required this.error,
    required this.errorSoft,
    required this.shadow,
    required this.barrier,
  });

  static const FocusGridPalette light = FocusGridPalette(
    paper: Color(0xFFF7F5F0),
    card: Color(0xFFFFFFFF),
    cardFound: Color(0xFFEFECE4),
    border: Color(0xFFE4DED2),
    borderSubtle: Color(0xFFECE7DC),
    ink: Color(0xFF1C1917),
    inkMuted: Color(0xFF635E56),
    inkFaded: Color(0xFFB5AFA4),
    accent: Color(0xFF1F5E4B),
    accentSoft: Color(0xFFE6F0EC),
    accentShadow: Color(0x221F5E4B),
    gold: Color(0xFFB7791F),
    goldSoft: Color(0xFFFDF4E3),
    goldBorder: Color(0xFFEBD3A7),
    error: Color(0xFFC83E37),
    errorSoft: Color(0xFFFCE8E6),
    shadow: Color(0x0F1C1917),
    barrier: Color(0x661C1917),
  );

  static const FocusGridPalette dark = FocusGridPalette(
    paper: Color(0xFF161513),
    card: Color(0xFF23211E),
    cardFound: Color(0xFF1B1917),
    border: Color(0xFF36332E),
    borderSubtle: Color(0xFF292622),
    ink: Color(0xFFF2EFE9),
    inkMuted: Color(0xFFA8A298),
    inkFaded: Color(0xFF5C574F),
    accent: Color(0xFF4EA88C),
    accentSoft: Color(0xFF1E332C),
    accentShadow: Color(0x33000000),
    gold: Color(0xFFE5B35C),
    goldSoft: Color(0xFF2D2619),
    goldBorder: Color(0xFF564628),
    error: Color(0xFFE56B65),
    errorSoft: Color(0xFF38201F),
    shadow: Color(0x29000000),
    barrier: Color(0x99000000),
  );

  static FocusGridPalette of(BuildContext context) {
    final ext = Theme.of(context).extension<FocusGridPalette>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

  @override
  FocusGridPalette copyWith({
    Color? paper,
    Color? card,
    Color? cardFound,
    Color? border,
    Color? borderSubtle,
    Color? ink,
    Color? inkMuted,
    Color? inkFaded,
    Color? accent,
    Color? accentSoft,
    Color? accentShadow,
    Color? gold,
    Color? goldSoft,
    Color? goldBorder,
    Color? error,
    Color? errorSoft,
    Color? shadow,
    Color? barrier,
  }) {
    return FocusGridPalette(
      paper: paper ?? this.paper,
      card: card ?? this.card,
      cardFound: cardFound ?? this.cardFound,
      border: border ?? this.border,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      ink: ink ?? this.ink,
      inkMuted: inkMuted ?? this.inkMuted,
      inkFaded: inkFaded ?? this.inkFaded,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      accentShadow: accentShadow ?? this.accentShadow,
      gold: gold ?? this.gold,
      goldSoft: goldSoft ?? this.goldSoft,
      goldBorder: goldBorder ?? this.goldBorder,
      error: error ?? this.error,
      errorSoft: errorSoft ?? this.errorSoft,
      shadow: shadow ?? this.shadow,
      barrier: barrier ?? this.barrier,
    );
  }

  @override
  FocusGridPalette lerp(FocusGridPalette? other, double t) {
    if (other is! FocusGridPalette) return this;
    return FocusGridPalette(
      paper: Color.lerp(paper, other.paper, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardFound: Color.lerp(cardFound, other.cardFound, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkMuted: Color.lerp(inkMuted, other.inkMuted, t)!,
      inkFaded: Color.lerp(inkFaded, other.inkFaded, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentShadow: Color.lerp(accentShadow, other.accentShadow, t)!,
      gold: Color.lerp(gold, other.gold, t)!,
      goldSoft: Color.lerp(goldSoft, other.goldSoft, t)!,
      goldBorder: Color.lerp(goldBorder, other.goldBorder, t)!,
      error: Color.lerp(error, other.error, t)!,
      errorSoft: Color.lerp(errorSoft, other.errorSoft, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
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
    final isDark = brightness == Brightness.dark;
    final onAccent = isDark ? const Color(0xFF0E201A) : Colors.white;

    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: p.accent,
          brightness: brightness,
        ).copyWith(
          primary: p.accent,
          onPrimary: onAccent,
          primaryContainer: p.accentSoft,
          onPrimaryContainer: p.accent,
          surface: p.paper,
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
      colorScheme: colorScheme,
      scaffoldBackgroundColor: p.paper,
      extensions: [p],
      appBarTheme: AppBarTheme(
        backgroundColor: p.paper,
        foregroundColor: p.ink,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: p.ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: onAccent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.ink,
          backgroundColor: p.card,
          side: BorderSide(color: p.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.inkMuted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
