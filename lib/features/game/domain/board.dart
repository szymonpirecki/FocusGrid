import 'dart:math';

import 'game_mode.dart';
import 'grid_tile_item.dart';

/// Immutable FocusGrid board containing [size] tiles arranged for a [GameMode].
final class Board {
  static const int defaultSide = 5;
  static const int minSide = 2;
  static const int maxSide = 9;
  static const List<int> standardSides = [3, 4, 5, 6];

  final int side;
  final GameMode mode;
  final List<GridTileItem> _tiles;
  final List<GridTileItem> _sequence;
  final List<int> _values;

  factory Board({
    int side = defaultSide,
    GameMode mode = GameMode.schulte,
    Random? random,
  }) {
    _validateSide(side);
    final sequence = generateSequence(side: side, mode: mode);
    final tiles = _shuffleTiles(sequence, random ?? Random());
    return Board._(side, mode, tiles, sequence);
  }

  Board._(this.side, this.mode, this._tiles, this._sequence)
    : _values = List.unmodifiable(_tiles.map((tile) => tile.value));

  /// Creates a classic [GameMode.schulte] board from an explicit list of values.
  factory Board.fromValues({required int side, required List<int> values}) {
    _validateSide(side);
    final validatedValues = _validateSchulteValues(side, values);
    final sequence = generateSequence(side: side, mode: GameMode.schulte);
    final tiles = List<GridTileItem>.unmodifiable(
      validatedValues.map(
        (value) => GridTileItem(
          stepIndex: value - 1,
          value: value,
          series: TileSeries.primary,
        ),
      ),
    );
    return Board._(side, GameMode.schulte, tiles, sequence);
  }

  /// Creates a board for any [GameMode] from an explicit list of [tiles].
  factory Board.fromTiles({
    required int side,
    required GameMode mode,
    required List<GridTileItem> tiles,
  }) {
    _validateSide(side);
    final sequence = generateSequence(side: side, mode: mode);
    final validatedTiles = _validateTiles(side, mode, tiles, sequence);
    return Board._(side, mode, validatedTiles, sequence);
  }

  /// Generates the ordered target sequence (`stepIndex = 0 .. N² - 1`) for a
  /// given [side] and [mode].
  static List<GridTileItem> generateSequence({
    required int side,
    required GameMode mode,
  }) {
    _validateSide(side);
    final total = side * side;
    return switch (mode) {
      GameMode.schulte => List<GridTileItem>.unmodifiable(
        List<GridTileItem>.generate(
          total,
          (index) => GridTileItem(
            stepIndex: index,
            value: index + 1,
            series: TileSeries.primary,
          ),
        ),
      ),
      GameMode.switchGrid => _generateSwitchSequence(total),
    };
  }

  static List<GridTileItem> _generateSwitchSequence(int total) {
    final descCount = total ~/ 2;
    return List<GridTileItem>.unmodifiable(
      List<GridTileItem>.generate(total, (index) {
        if (index.isEven) {
          return GridTileItem(
            stepIndex: index,
            value: (index ~/ 2) + 1,
            series: TileSeries.primary,
          );
        }
        return GridTileItem(
          stepIndex: index,
          value: descCount - (index ~/ 2),
          series: TileSeries.secondary,
        );
      }),
    );
  }

  int get size => side * side;

  /// Unmodifiable list of board tiles in row-major order.
  List<GridTileItem> get tiles => _tiles;

  /// Unmodifiable ordered target sequence for this board's [mode] and [side].
  List<GridTileItem> get sequence => _sequence;

  /// Unmodifiable list of displayed tile values in row-major order.
  List<int> get values => _values;

  GridTileItem tileAt(int row, int col) {
    RangeError.checkValueInInterval(row, 0, side - 1, 'row');
    RangeError.checkValueInInterval(col, 0, side - 1, 'col');
    return _tiles[row * side + col];
  }

  int valueAt(int row, int col) => tileAt(row, col).value;

  static int _validateSide(int side) {
    RangeError.checkValueInInterval(side, minSide, maxSide, 'side');
    return side;
  }

  static List<GridTileItem> _shuffleTiles(
    List<GridTileItem> sequence,
    Random random,
  ) {
    final shuffled = List<GridTileItem>.of(sequence);
    shuffled.shuffle(random);
    return List<GridTileItem>.unmodifiable(shuffled);
  }

  static List<int> _validateSchulteValues(int side, List<int> values) {
    final expectedSize = side * side;
    if (values.length != expectedSize) {
      throw ArgumentError.value(
        values.length,
        'values',
        'Expected exactly $expectedSize values for a ${side}x$side board.',
      );
    }

    final seen = <int>{};
    for (final value in values) {
      if (value < 1 || value > expectedSize || !seen.add(value)) {
        throw ArgumentError.value(
          values,
          'values',
          'Values must contain every number from 1 to $expectedSize exactly once.',
        );
      }
    }

    return List<int>.unmodifiable(values);
  }

  static List<GridTileItem> _validateTiles(
    int side,
    GameMode mode,
    List<GridTileItem> tiles,
    List<GridTileItem> expectedSequence,
  ) {
    final expectedSize = side * side;
    if (tiles.length != expectedSize) {
      throw ArgumentError.value(
        tiles.length,
        'tiles',
        'Expected exactly $expectedSize tiles for a ${side}x$side $mode board.',
      );
    }

    final expectedSet = expectedSequence.toSet();
    final seen = <GridTileItem>{};
    for (final tile in tiles) {
      if (!expectedSet.contains(tile) || !seen.add(tile)) {
        throw ArgumentError.value(
          tiles,
          'tiles',
          'Tiles must be a permutation of the ${side}x$side $mode sequence.',
        );
      }
    }

    return List<GridTileItem>.unmodifiable(tiles);
  }
}
