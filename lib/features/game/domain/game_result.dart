/// Immutable summary of a completed Schulte table game.
final class GameResult {
  final int boardSide;
  final Duration elapsed;
  final DateTime completedAt;

  const GameResult({
    required this.boardSide,
    required this.elapsed,
    required this.completedAt,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GameResult &&
        other.boardSide == boardSide &&
        other.elapsed == elapsed &&
        other.completedAt == completedAt;
  }

  @override
  int get hashCode => Object.hash(boardSide, elapsed, completedAt);

  @override
  String toString() {
    return 'GameResult(boardSide: $boardSide, elapsed: $elapsed, '
        'completedAt: $completedAt)';
  }
}
