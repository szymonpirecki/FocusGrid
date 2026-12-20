import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/board.dart';

void main() {
  group('Board', () {
    test('uses default side of 5x5', () {
      final board = Board(random: Random(42));

      expect(board.side, Board.defaultSide);
      expect(board.size, 25);
      expect(board.values.length, 25);
    });

    test('contains every number from 1 to size exactly once', () {
      final board = Board(side: 4, random: Random(42));
      final sorted = [...board.values]..sort();

      expect(sorted, List<int>.generate(16, (i) => i + 1));
    });

    test('produces deterministic layout for the same Random seed', () {
      final first = Board(side: 5, random: Random(123));
      final second = Board(side: 5, random: Random(123));

      expect(first.values, equals(second.values));
      expect(first.values, isNot(equals(List<int>.generate(25, (i) => i + 1))));
    });

    test('exposes unmodifiable values list', () {
      final board = Board(side: 3, random: Random(1));

      expect(() => board.values[0] = 99, throwsUnsupportedError);
    });

    test('reads cell values by row and column', () {
      final board = Board.fromValues(side: 2, values: [3, 1, 4, 2]);

      expect(board.valueAt(0, 0), 3);
      expect(board.valueAt(0, 1), 1);
      expect(board.valueAt(1, 0), 4);
      expect(board.valueAt(1, 1), 2);
    });

    test('throws RangeError for out-of-bounds coordinates', () {
      final board = Board(side: 3, random: Random(1));

      expect(() => board.valueAt(-1, 0), throwsRangeError);
      expect(() => board.valueAt(0, 3), throwsRangeError);
    });

    for (final invalidSide in [-1, 0, 1, 10]) {
      test('throws RangeError for invalid side $invalidSide', () {
        expect(() => Board(side: invalidSide), throwsRangeError);
      });
    }

    test(
      'fromValues rejects wrong length, duplicates, or out-of-range numbers',
      () {
        expect(
          () => Board.fromValues(side: 2, values: [1, 2, 3]),
          throwsArgumentError,
        );
        expect(
          () => Board.fromValues(side: 2, values: [1, 2, 2, 4]),
          throwsArgumentError,
        );
        expect(
          () => Board.fromValues(side: 2, values: [0, 1, 2, 3]),
          throwsArgumentError,
        );
      },
    );
  });
}
