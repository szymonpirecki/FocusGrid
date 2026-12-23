import 'dart:math';

/// Supported FocusGrid mini-game modes.
enum GameMode {
  /// Classic Schulte table: tap numbers 1 to N² in ascending order.
  schulte(storageId: 'schulte', bestTimeKeyPrefix: '', label: 'Schulte'),

  /// Gorbov–Schulte variant: alternate blue ascending and white descending.
  switchGrid(
    storageId: 'switch_grid',
    bestTimeKeyPrefix: 'switch_grid',
    label: 'Switch',
  ),

  /// Working-memory variant: tap 1..K in order; numbers vanish after tapping 1.
  ghost(storageId: 'ghost', bestTimeKeyPrefix: 'ghost', label: 'Ghost'),

  /// Spatial N-Back variant: fixed 3×3 grid with timed flashes and Match action.
  echo(storageId: 'echo', bestTimeKeyPrefix: 'echo', label: 'Echo');

  final String storageId;

  /// Prefix appended to best-time storage keys (`''` preserves legacy Schulte keys).
  final String bestTimeKeyPrefix;

  final String label;

  const GameMode({
    required this.storageId,
    required this.bestTimeKeyPrefix,
    required this.label,
  });

  /// Whether this mode is a timed board-size race (`3×3`–`6×6`).
  bool get isTimedRace => this != GameMode.echo;

  /// Number of active target tiles in a round on a [side]×[side] board.
  ///
  /// For [schulte] and [switchGrid], every cell is active (`side * side`).
  /// For [ghost], `K = 2 * side - 1` active tiles are placed on the grid.
  int targetCountForSide(int side) {
    return switch (this) {
      GameMode.schulte || GameMode.switchGrid => side * side,
      GameMode.ghost => 2 * side - 1,
      GameMode.echo => throw UnsupportedError(
        'GameMode.echo uses a fixed 3×3 grid and EchoConfig rounds instead of board-size targets.',
      ),
    };
  }

  /// Resolves a persisted [storageId] back to a [GameMode], safely falling
  /// back to [GameMode.schulte] when unknown or absent.
  static GameMode fromStorageId(String? id) {
    for (final mode in values) {
      if (mode.storageId == id) {
        return mode;
      }
    }
    return GameMode.schulte;
  }

  /// Assigns each registered [GameMode] a unique random cell index in
  /// `0 .. boardSide * boardSide - 1` for the interactive HomeScreen grid.
  ///
  /// Keeps game tiles non-adjacent orthogonally (Manhattan distance >= 2)
  /// whenever possible, falling back to any unique cells if the grid is too
  /// crowded to satisfy spacing.
  static Map<GameMode, int> assignRandomSlots({
    required int boardSide,
    Random? random,
  }) {
    final totalCells = boardSide * boardSide;
    if (boardSide <= 0 || values.length > totalCells) {
      throw RangeError.value(
        boardSide,
        'boardSide',
        'Board ${boardSide}x$boardSide cannot fit ${values.length} game modes.',
      );
    }

    final rng = random ?? Random();
    final indices = List<int>.generate(totalCells, (index) => index);

    for (var attempt = 0; attempt < 16; attempt++) {
      indices.shuffle(rng);
      final chosen = <int>[];

      for (final candidate in indices) {
        final row = candidate ~/ boardSide;
        final col = candidate % boardSide;
        final isSeparated = chosen.every((other) {
          final otherRow = other ~/ boardSide;
          final otherCol = other % boardSide;
          return (row - otherRow).abs() + (col - otherCol).abs() >= 2;
        });

        if (isSeparated) {
          chosen.add(candidate);
          if (chosen.length == values.length) {
            return Map<GameMode, int>.unmodifiable({
              for (var i = 0; i < values.length; i++) values[i]: chosen[i],
            });
          }
        }
      }
    }

    // Fallback when too many modes exist to satisfy Manhattan distance >= 2.
    indices.shuffle(rng);
    return Map<GameMode, int>.unmodifiable({
      for (var i = 0; i < values.length; i++) values[i]: indices[i],
    });
  }
}
