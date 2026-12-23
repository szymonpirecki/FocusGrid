import 'game_mode.dart';

/// Immutable summary of a completed FocusGrid game.
final class GameResult {
  final int boardSide;
  final GameMode mode;
  final Duration elapsed;
  final DateTime completedAt;

  const GameResult({
    required this.boardSide,
    this.mode = GameMode.schulte,
    required this.elapsed,
    required this.completedAt,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GameResult &&
        other.boardSide == boardSide &&
        other.mode == mode &&
        other.elapsed == elapsed &&
        other.completedAt == completedAt;
  }

  @override
  int get hashCode => Object.hash(boardSide, mode, elapsed, completedAt);

  @override
  String toString() {
    return 'GameResult(boardSide: $boardSide, mode: $mode, elapsed: $elapsed, '
        'completedAt: $completedAt)';
  }
}
