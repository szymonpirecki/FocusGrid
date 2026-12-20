/// Outcome of tapping a cell on the Schulte board.
enum TapResult {
  /// Tapped the expected number, and more numbers remain.
  hit,

  /// Tapped a wrong number.
  miss,

  /// Tapped the final number, completing the game.
  finished,

  /// Tapped while the board is locked after a mistake or after game completion.
  ignored,
}
