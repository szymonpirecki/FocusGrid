/// Immutable summary of a completed Schulte table game.
final class GameResult {
  final int boardSide;
  final Duration elapsed;
  final int mistakes;
  final DateTime completedAt;

  const GameResult({
    required this.boardSide,
    required this.elapsed,
    required this.mistakes,
    required this.completedAt,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GameResult &&
        other.boardSide == boardSide &&
        other.elapsed == elapsed &&
        other.mistakes == mistakes &&
        other.completedAt == completedAt;
  }

  @override
  int get hashCode => Object.hash(boardSide, elapsed, mistakes, completedAt);

  @override
  String toString() {
    return 'GameResult(boardSide: $boardSide, elapsed: $elapsed, '
        'mistakes: $mistakes, completedAt: $completedAt)';
  }
}
