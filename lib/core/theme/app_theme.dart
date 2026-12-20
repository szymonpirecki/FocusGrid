import 'package:material_ui/material_ui.dart';

/// Custom semantic palette for the "Paper Zen" visual style.
abstract final class PaperZenColors {
  static const Color paper = Color(0xFFF7F5F0);
  static const Color card = Color(0xFFFFFFFF);
  static const Color cardFound = Color(0xFFEFECE4);
  static const Color border = Color(0xFFE4DED2);
  static const Color borderSubtle = Color(0xFFECE7DC);

  static const Color ink = Color(0xFF1C1917);
  static const Color inkMuted = Color(0xFF6B665E);
  static const Color inkFaded = Color(0xFFB5AFA4);

  static const Color accent = Color(0xFF1F5E4B);
  static const Color accentSoft = Color(0xFFE6F0EC);

  static const Color gold = Color(0xFFB7791F);
  static const Color goldSoft = Color(0xFFFDF4E3);

  static const Color error = Color(0xFFC83E37);
  static const Color shadow = Color(0x0F1C1917);
}

/// Centralized Material 3 theme definitions for FocusGrid ("Paper Zen").
abstract final class AppTheme {
  static ThemeData light() {
    final colorScheme =
        ColorScheme.fromSeed(
          seedColor: PaperZenColors.accent,
          brightness: Brightness.light,
        ).copyWith(
          primary: PaperZenColors.accent,
          onPrimary: Colors.white,
          primaryContainer: PaperZenColors.accentSoft,
          onPrimaryContainer: PaperZenColors.accent,
          surface: PaperZenColors.paper,
          onSurface: PaperZenColors.ink,
          onSurfaceVariant: PaperZenColors.inkMuted,
          surfaceContainerLow: PaperZenColors.card,
          surfaceContainerHigh: PaperZenColors.card,
          surfaceContainerHighest: PaperZenColors.cardFound,
          outlineVariant: PaperZenColors.border,
          error: PaperZenColors.error,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: PaperZenColors.paper,
      appBarTheme: const AppBarTheme(
        backgroundColor: PaperZenColors.paper,
        foregroundColor: PaperZenColors.ink,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: PaperZenColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: PaperZenColors.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: PaperZenColors.ink,
          backgroundColor: PaperZenColors.card,
          side: const BorderSide(color: PaperZenColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: PaperZenColors.inkMuted,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
