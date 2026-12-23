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
  );

  final String storageId;

  /// Prefix appended to best-time storage keys (`''` preserves legacy Schulte keys).
  final String bestTimeKeyPrefix;

  final String label;

  const GameMode({
    required this.storageId,
    required this.bestTimeKeyPrefix,
    required this.label,
  });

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
    indices.shuffle(rng);

    return Map<GameMode, int>.unmodifiable({
      for (var i = 0; i < values.length; i++) values[i]: indices[i],
    });
  }
}
