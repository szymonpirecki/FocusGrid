import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/board.dart';
import 'package:focus_grid/features/game/domain/game_mode.dart';
import 'package:focus_grid/features/game/domain/grid_tile_item.dart';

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

    group('GameMode.switchGrid sequence', () {
      test('matches exact 3x3 sequence', () {
        final sequence = Board.generateSequence(
          side: 3,
          mode: GameMode.switchGrid,
        );

        expect(sequence.map((t) => (t.value, t.series)).toList(), const [
          (1, TileSeries.primary),
          (4, TileSeries.secondary),
          (2, TileSeries.primary),
          (3, TileSeries.secondary),
          (3, TileSeries.primary),
          (2, TileSeries.secondary),
          (4, TileSeries.primary),
          (1, TileSeries.secondary),
          (5, TileSeries.primary),
        ]);
      });

      for (final side in Board.standardSides) {
        test('generates valid alternating sequence for ${side}x$side', () {
          final total = side * side;
          final ascCount = (total + 1) ~/ 2;
          final descCount = total ~/ 2;
          final sequence = Board.generateSequence(
            side: side,
            mode: GameMode.switchGrid,
          );

          expect(sequence.length, total);

          for (var i = 0; i < total; i++) {
            final tile = sequence[i];
            expect(tile.stepIndex, i);
            if (i.isEven) {
              expect(tile.series, TileSeries.primary);
              expect(tile.value, (i ~/ 2) + 1);
            } else {
              expect(tile.series, TileSeries.secondary);
              expect(tile.value, descCount - (i ~/ 2));
            }
          }

          final primaryValues = sequence
              .where((t) => t.series == TileSeries.primary)
              .map((t) => t.value)
              .toList();
          final secondaryValues = sequence
              .where((t) => t.series == TileSeries.secondary)
              .map((t) => t.value)
              .toList();

          expect(primaryValues.length, ascCount);
          expect(primaryValues.first, 1);
          expect(primaryValues.last, ascCount);

          expect(secondaryValues.length, descCount);
          expect(secondaryValues.first, descCount);
          expect(secondaryValues.last, 1);
        });
      }

      test('shuffles switchGrid board and validates fromTiles', () {
        final board = Board(
          side: 4,
          mode: GameMode.switchGrid,
          random: Random(42),
        );

        expect(board.mode, GameMode.switchGrid);
        expect(board.tiles.length, 16);
        expect(board.tiles.toSet(), equals(board.sequence.toSet()));
        expect(board.tiles, isNot(equals(board.sequence)));

        final reconstructed = Board.fromTiles(
          side: 4,
          mode: GameMode.switchGrid,
          tiles: board.tiles,
        );
        expect(reconstructed.tiles, equals(board.tiles));

        expect(
          () => Board.fromTiles(
            side: 3,
            mode: GameMode.switchGrid,
            tiles: board.sequence.take(9).toList(),
          ),
          throwsArgumentError,
        );
      });
    });

    group('GameMode', () {
      for (final side in Board.standardSides) {
        test(
          'assignRandomSlots picks unique non-adjacent indices (Manhattan >= 2) for ${side}x$side',
          () {
            final total = side * side;
            for (var seed = 0; seed < 30; seed++) {
              final slots = GameMode.assignRandomSlots(
                boardSide: side,
                random: Random(seed),
              );

              expect(slots.keys.toSet(), GameMode.values.toSet());
              expect(slots.values.toSet().length, GameMode.values.length);
              final chosen = slots.values.toList();
              for (final index in chosen) {
                expect(index, inInclusiveRange(0, total - 1));
              }

              for (var i = 0; i < chosen.length; i++) {
                for (var j = i + 1; j < chosen.length; j++) {
                  final rA = chosen[i] ~/ side;
                  final cA = chosen[i] % side;
                  final rB = chosen[j] ~/ side;
                  final cB = chosen[j] % side;
                  expect(
                    (rA - rB).abs() + (cA - cB).abs(),
                    greaterThanOrEqualTo(2),
                  );
                }
              }
            }

            // Deterministic for the same Random seed.
            final first = GameMode.assignRandomSlots(
              boardSide: side,
              random: Random(42),
            );
            final repeated = GameMode.assignRandomSlots(
              boardSide: side,
              random: Random(42),
            );
            expect(repeated, equals(first));
          },
        );
      }

      test(
        'assignRandomSlots throws RangeError when board cannot fit modes',
        () {
          expect(
            () => GameMode.assignRandomSlots(boardSide: 0),
            throwsRangeError,
          );
          expect(
            () => GameMode.assignRandomSlots(boardSide: 1),
            throwsRangeError,
          );
        },
      );

      test('exposes backward-compatible bestTimeKeyPrefix values', () {
        expect(GameMode.schulte.bestTimeKeyPrefix, isEmpty);
        expect(GameMode.switchGrid.bestTimeKeyPrefix, 'switch_grid');
      });
    });
  });
}
