/// Outcome of tapping a cell on the Schulte board.
enum TapResult {
  /// Tapped the expected number, and more numbers remain.
  hit,

  /// Tapped a wrong number.
  miss,

  /// Tapped the final number, completing the game.
  finished,

  /// Tapped an already-found cell, while locked after a mistake, or after completion.
  ignored,
}
