import 'dart:math';

/// Immutable Schulte table board containing numbers from 1 to [size].
final class Board {
  static const int defaultSide = 5;
  static const int minSide = 2;
  static const int maxSide = 9;
  static const List<int> standardSides = [3, 4, 5, 6];

  final int side;
  final List<int> _values;

  Board({int side = defaultSide, Random? random})
    : side = _validateSide(side),
      _values = _generateShuffledValues(side, random ?? Random());

  Board.fromValues({required int side, required List<int> values})
    : side = _validateSide(side),
      _values = _validateValues(side, values);

  int get size => side * side;

  /// Unmodifiable list of board values in row-major order.
  List<int> get values => List.unmodifiable(_values);

  int valueAt(int row, int col) {
    RangeError.checkValueInInterval(row, 0, side - 1, 'row');
    RangeError.checkValueInInterval(col, 0, side - 1, 'col');
    return _values[row * side + col];
  }

  static int _validateSide(int side) {
    RangeError.checkValueInInterval(side, minSide, maxSide, 'side');
    return side;
  }

  static List<int> _generateShuffledValues(int side, Random random) {
    final values = List<int>.generate(side * side, (index) => index + 1);
    values.shuffle(random);
    return List.unmodifiable(values);
  }

  static List<int> _validateValues(int side, List<int> values) {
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

    return List.unmodifiable(values);
  }
}
