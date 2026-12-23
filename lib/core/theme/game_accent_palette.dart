import 'package:material_ui/material_ui.dart';

/// Central Retro Bauhaus accent palette for FocusGrid mini-games.
///
/// Includes accents for active modes as well as reserved colors for upcoming
/// mini-games so the full suite stays visually harmonious against the `#111111`
/// ground and `#0B0B0B` on-accent ink.
abstract final class GameAccentPalette {
  /// Schulte (Min Up) — Bauhaus Orange.
  static const Color schulte = Color(0xFFF48C37);

  /// Switch (Min Up · Max Down) — Bauhaus Blue.
  static const Color switchGrid = Color(0xFF569CD6);

  /// Echo (Spatial N-Back) — Bauhaus Yellow.
  static const Color echo = Color(0xFFF6C324);

  /// Ghost (Memory Up) — Plum accent.
  static const Color ghost = Color(0xFFC882F0);

  /// Reserved for upcoming Impulse mode — Bauhaus Coral.
  static const Color impulse = Color(0xFFF26D63);

  /// Reserved for upcoming Pattern mode — Bauhaus Sage.
  static const Color pattern = Color(0xFF7EC492);

  /// Reserved for upcoming Track mode — Bauhaus Sand.
  static const Color track = Color(0xFFE6D5B8);
}
