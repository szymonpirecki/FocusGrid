/// Outcome of tapping a cell on the Schulte board.
enum TapResult {
  /// Tapped the expected number, and more numbers remain.
  hit,

  /// Tapped a wrong number.
  miss,

  /// Tapped the final number, completing the game.
  finished,

  /// Tapped after the game was already finished.
  ignored,
}
