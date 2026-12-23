import 'package:material_ui/material_ui.dart';

import '../../../core/theme/game_accent_palette.dart';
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

  /// Optional leading prefix of [titleForSide] highlighted with [accentColor].
  final String? accentedTitlePrefix;

  /// Builds the dynamic card title for the mode's primary parameter
  /// (board side for timed races, N-Back depth for Echo).
  final String Function(int param) titleBuilder;

  /// Builds the short description shown beside the interactive grid on HomeScreen.
  final String Function(int param) descriptionBuilder;

  const GameModePresentation({
    required this.mode,
    required this.accentColor,
    required this.headerMutedColor,
    required this.subtitle,
    this.accentedTitlePrefix,
    required this.titleBuilder,
    required this.descriptionBuilder,
  });

  /// Dynamic card title for the mode's primary [param] (board side or N-Back depth).
  String titleFor(int param) => titleBuilder(param);

  /// Rich title span highlighting [accentedTitlePrefix] in [accentColor] when set.
  TextSpan titleSpan(int param) {
    final fullTitle = titleFor(param);
    final prefix = accentedTitlePrefix;
    if (prefix != null && fullTitle.startsWith(prefix)) {
      return TextSpan(
        children: [
          TextSpan(
            text: prefix,
            style: TextStyle(color: accentColor),
          ),
          TextSpan(text: fullTitle.substring(prefix.length)),
        ],
      );
    }
    return TextSpan(text: fullTitle);
  }

  /// Dynamic card description for the mode's primary [param].
  String descriptionFor(int param) => descriptionBuilder(param);

  static String _schulteTitle(int _) => 'Min Up';

  static String _schulteDescription(int boardSide) =>
      'Tap 1\u2060–\u2060${boardSide * boardSide} in order.';

  static String _switchTitle(int _) => 'Min Up · Max Down';

  static String _switchDescription(int boardSide) {
    final total = boardSide * boardSide;
    final ascMax = (total + 1) ~/ 2;
    final descMax = total ~/ 2;
    return 'Take turns: blue 1\u2060–\u2060$ascMax, white\u00A0$descMax\u2060–\u20601.';
  }

  static String _ghostTitle(int _) => 'Memory Up';

  static String _ghostDescription(int boardSide) {
    final count = GameMode.ghost.targetCountForSide(boardSide);
    return 'Tap 1\u2060–\u2060$count in order. Numbers vanish after 1.';
  }

  static String _echoTitle(int nLevel) => 'Match $nLevel Back';

  static String _echoDescription(int nLevel) {
    final stepWord = nLevel == 1 ? 'step' : 'steps';
    return 'Tap Match when the tile repeats $nLevel $stepWord back.';
  }

  static const GameModePresentation schulte = GameModePresentation(
    mode: GameMode.schulte,
    accentColor: GameAccentPalette.schulte,
    headerMutedColor: Color(0xFF422106),
    subtitle: 'Schulte Table · Visual Training',
    titleBuilder: _schulteTitle,
    descriptionBuilder: _schulteDescription,
  );

  static const GameModePresentation switchGrid = GameModePresentation(
    mode: GameMode.switchGrid,
    accentColor: GameAccentPalette.switchGrid,
    headerMutedColor: Color(0xFF0D263C),
    subtitle: 'Switch · Cognitive Flexibility',
    accentedTitlePrefix: 'Min Up',
    titleBuilder: _switchTitle,
    descriptionBuilder: _switchDescription,
  );

  static const GameModePresentation ghost = GameModePresentation(
    mode: GameMode.ghost,
    accentColor: GameAccentPalette.ghost,
    headerMutedColor: Color(0xFF36144A),
    subtitle: 'Ghost · Working Memory',
    titleBuilder: _ghostTitle,
    descriptionBuilder: _ghostDescription,
  );

  static const GameModePresentation echo = GameModePresentation(
    mode: GameMode.echo,
    accentColor: GameAccentPalette.echo,
    headerMutedColor: Color(0xFF3F3100),
    subtitle: 'Echo · Working Memory',
    titleBuilder: _echoTitle,
    descriptionBuilder: _echoDescription,
  );

  /// Exhaustive mapping from [GameMode] to its presentation config.
  static GameModePresentation forMode(GameMode mode) {
    return switch (mode) {
      GameMode.schulte => schulte,
      GameMode.switchGrid => switchGrid,
      GameMode.ghost => ghost,
      GameMode.echo => echo,
    };
  }

  /// All registered mode presentations derived from [GameMode.values].
  static List<GameModePresentation> get all =>
      GameMode.values.map(forMode).toList(growable: false);
}
