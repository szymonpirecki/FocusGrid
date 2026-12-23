import 'package:material_ui/material_ui.dart';

import '../domain/game_mode.dart';

/// Presentation metadata (colors and copy) for each FocusGrid [GameMode].
///
/// Kept in `presentation/` so `domain/` and `stats/data/` remain pure Dart
/// free of UI imports.
final class GameModePresentation {
  final GameMode mode;

  /// Primary accent color used on the header banner, active controls, HUD
  /// target badge, progress bar, and primary game series.
  final Color accentColor;

  /// Muted ink color paired with [accentColor] for header banner subtitles.
  final Color headerMutedColor;

  /// Subtitle displayed under the FocusGrid wordmark on the header banner.
  final String subtitle;

  /// Builds the dynamic card title for a given board size.
  final String Function(int boardSide) titleBuilder;

  /// Builds the short description shown beside the interactive grid on HomeScreen.
  final String Function(int boardSide) descriptionBuilder;

  const GameModePresentation({
    required this.mode,
    required this.accentColor,
    required this.headerMutedColor,
    required this.subtitle,
    required this.titleBuilder,
    required this.descriptionBuilder,
  });

  /// Dynamic card title for the given [boardSide].
  String titleForSide(int boardSide) => titleBuilder(boardSide);

  /// Dynamic card description for the given [boardSide].
  String descriptionForSide(int boardSide) => descriptionBuilder(boardSide);

  static String _schulteTitle(int boardSide) =>
      'Find 1\u2060–\u2060${boardSide * boardSide}';

  static String _schulteDescription(int boardSide) =>
      'Tap 1\u2060–\u2060${boardSide * boardSide} in order. '
      'Trains reading speed and focus.';

  static String _switchTitle(int _) => 'Min Up · Max Down';

  static String _switchDescription(int boardSide) {
    final total = boardSide * boardSide;
    final ascMax = (total + 1) ~/ 2;
    final descMax = total ~/ 2;
    return 'Switch blue 1\u2060–\u2060$ascMax↑ and white $descMax\u2060–\u20601↓. '
        'Trains task switching.';
  }

  static const GameModePresentation schulte = GameModePresentation(
    mode: GameMode.schulte,
    accentColor: Color(0xFFF5C400),
    headerMutedColor: Color(0xFF3F3500),
    subtitle: 'Schulte Table · Visual Training',
    titleBuilder: _schulteTitle,
    descriptionBuilder: _schulteDescription,
  );

  static const GameModePresentation switchGrid = GameModePresentation(
    mode: GameMode.switchGrid,
    accentColor: Color(0xFF60A3FB),
    headerMutedColor: Color(0xFF0E294D),
    subtitle: 'Switch · Cognitive Flexibility',
    titleBuilder: _switchTitle,
    descriptionBuilder: _switchDescription,
  );

  /// Exhaustive mapping from [GameMode] to its presentation config.
  static GameModePresentation forMode(GameMode mode) {
    return switch (mode) {
      GameMode.schulte => schulte,
      GameMode.switchGrid => switchGrid,
    };
  }

  /// All registered mode presentations derived from [GameMode.values].
  static List<GameModePresentation> get all =>
      GameMode.values.map(forMode).toList(growable: false);
}
