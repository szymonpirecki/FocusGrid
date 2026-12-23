import 'dart:math';

import 'game_mode.dart';
import 'grid_tile_item.dart';

/// Immutable FocusGrid board containing [size] grid cells arranged for a [GameMode].
///
/// For modes with sparse boards (such as [GameMode.ghost]), inactive cells are
/// represented as `null` in [cells], while [tiles] and [sequence] contain only
/// the [targetCount] active tiles.
final class Board {
  static const int defaultSide = 5;
  static const int minSide = 2;
  static const int maxSide = 9;
  static const List<int> standardSides = [3, 4, 5, 6];

  final int side;
  final GameMode mode;
  final List<GridTileItem?> _cells;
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
    final cells = _shuffleCells(side * side, sequence, random ?? Random());
    return Board._(side, mode, cells, sequence);
  }

  Board._(this.side, this.mode, this._cells, this._sequence)
    : _tiles = List<GridTileItem>.unmodifiable(
        _cells.whereType<GridTileItem>(),
      ),
      _values = List<int>.unmodifiable(
        _cells.whereType<GridTileItem>().map((tile) => tile.value),
      );

  /// Creates a classic [GameMode.schulte] board from an explicit list of values.
  factory Board.fromValues({required int side, required List<int> values}) {
    _validateSide(side);
    final validatedValues = _validateSchulteValues(side, values);
    final sequence = generateSequence(side: side, mode: GameMode.schulte);
    final cells = List<GridTileItem?>.unmodifiable(
      validatedValues.map(
        (value) => GridTileItem(
          stepIndex: value - 1,
          value: value,
          series: TileSeries.primary,
        ),
      ),
    );
    return Board._(side, GameMode.schulte, cells, sequence);
  }

  /// Creates a full board for any dense [GameMode] from an explicit list of [tiles].
  factory Board.fromTiles({
    required int side,
    required GameMode mode,
    required List<GridTileItem> tiles,
  }) {
    return Board.fromCells(side: side, mode: mode, cells: tiles);
  }

  /// Creates a board for any [GameMode] (including sparse modes like
  /// [GameMode.ghost]) from an explicit row-major list of [cells] where `null`
  /// represents an empty, non-interactive cell.
  factory Board.fromCells({
    required int side,
    required GameMode mode,
    required List<GridTileItem?> cells,
  }) {
    _validateSide(side);
    final sequence = generateSequence(side: side, mode: mode);
    final validatedCells = _validateCells(side, mode, cells, sequence);
    return Board._(side, mode, validatedCells, sequence);
  }

  /// Generates the ordered target sequence (`stepIndex = 0 .. K - 1`) for a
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
      GameMode.ghost => List<GridTileItem>.unmodifiable(
        List<GridTileItem>.generate(
          mode.targetCountForSide(side),
          (index) => GridTileItem(
            stepIndex: index,
            value: index + 1,
            series: TileSeries.primary,
          ),
        ),
      ),
      GameMode.echo => throw UnsupportedError(
        'GameMode.echo uses EchoSequenceGenerator instead of Board.',
      ),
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

  /// Total number of grid cells (`side * side`).
  int get size => side * side;

  /// Number of active target tiles in this round (`K`).
  int get targetCount => _sequence.length;

  /// Unmodifiable list of all [size] grid cells in row-major order (`null` for
  /// empty cells in sparse modes such as [GameMode.ghost]).
  List<GridTileItem?> get cells => _cells;

  /// Unmodifiable list of active board tiles in row-major order.
  List<GridTileItem> get tiles => _tiles;

  /// Unmodifiable ordered target sequence for this board's [mode] and [side].
  List<GridTileItem> get sequence => _sequence;

  /// Unmodifiable list of displayed active tile values in row-major order.
  List<int> get values => _values;

  /// Returns the cell at ([row], [col]), or `null` if that cell is empty.
  GridTileItem? cellAt(int row, int col) {
    RangeError.checkValueInInterval(row, 0, side - 1, 'row');
    RangeError.checkValueInInterval(col, 0, side - 1, 'col');
    return _cells[row * side + col];
  }

  GridTileItem tileAt(int row, int col) {
    final cell = cellAt(row, col);
    if (cell == null) {
      throw StateError('Cell ($row, $col) is empty on a $mode board.');
    }
    return cell;
  }

  int valueAt(int row, int col) => tileAt(row, col).value;

  static int _validateSide(int side) {
    RangeError.checkValueInInterval(side, minSide, maxSide, 'side');
    return side;
  }

  static List<GridTileItem?> _shuffleCells(
    int totalCells,
    List<GridTileItem> sequence,
    Random random,
  ) {
    final shuffled = List<GridTileItem?>.filled(totalCells, null);
    for (var i = 0; i < sequence.length; i++) {
      shuffled[i] = sequence[i];
    }
    shuffled.shuffle(random);
    return List<GridTileItem?>.unmodifiable(shuffled);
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

  static List<GridTileItem?> _validateCells(
    int side,
    GameMode mode,
    List<GridTileItem?> cells,
    List<GridTileItem> expectedSequence,
  ) {
    final expectedSize = side * side;
    if (cells.length != expectedSize) {
      throw ArgumentError.value(
        cells.length,
        'cells',
        'Expected exactly $expectedSize cells for a ${side}x$side $mode board.',
      );
    }

    final expectedSet = expectedSequence.toSet();
    final seen = <GridTileItem>{};
    for (final cell in cells) {
      if (cell == null) continue;
      if (!expectedSet.contains(cell) || !seen.add(cell)) {
        throw ArgumentError.value(
          cells,
          'cells',
          'Active cells must be a permutation of the ${side}x$side $mode sequence.',
        );
      }
    }

    if (seen.length != expectedSequence.length) {
      throw ArgumentError.value(
        cells,
        'cells',
        'Expected exactly ${expectedSequence.length} active tiles for a '
            '${side}x$side $mode board, got ${seen.length}.',
      );
    }

    return List<GridTileItem?>.unmodifiable(cells);
  }
}
