import 'package:material_ui/material_ui.dart';

/// Centralized Material 3 theme definitions for FocusGrid.
abstract final class AppTheme {
  static const Color _seedColor = Color(0xFF2563EB);

  static ThemeData light() => _buildTheme(Brightness.light);

  static ThemeData dark() => _buildTheme(Brightness.dark);

  static ThemeData _buildTheme(Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _seedColor,
      brightness: brightness,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),
    );
  }
}
