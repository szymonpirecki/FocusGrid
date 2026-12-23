import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/board.dart';
import 'package:focus_grid/features/game/domain/game_mode.dart';
import 'package:focus_grid/features/game/domain/game_session.dart';
import 'package:focus_grid/features/game/domain/grid_tile_item.dart';
import 'package:focus_grid/features/game/domain/tap_result.dart';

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

      for (final side in GameMode.switchGrid.supportedGridSizes) {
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
      test('8x8 switchGrid has 64 steps (blue 1..32, white 32..1) and rejects wrong color', () {
        final board = Board(
          side: 8,
          mode: GameMode.switchGrid,
          random: Random(7),
        );
        final sequence = board.sequence;

        expect(board.size, 64);
        expect(sequence.length, 64);
        expect(
          sequence.first,
          const GridTileItem(
            stepIndex: 0,
            value: 1,
            series: TileSeries.primary,
          ),
        );
        expect(
          sequence[1],
          const GridTileItem(
            stepIndex: 1,
            value: 32,
            series: TileSeries.secondary,
          ),
        );
        expect(
          sequence[62],
          const GridTileItem(
            stepIndex: 62,
            value: 32,
            series: TileSeries.primary,
          ),
        );
        expect(
          sequence.last,
          const GridTileItem(
            stepIndex: 63,
            value: 1,
            series: TileSeries.secondary,
          ),
        );

        // Session expects blue 1 first; tapping white 1 must be a miss.
        final session = GameSession(
          board: board,
          elapsedClock: () => Duration.zero,
        );
        final whiteOne = sequence.last;
        expect(whiteOne.value, 1);
        expect(whiteOne.series, TileSeries.secondary);
        expect(session.tapTile(whiteOne), TapResult.miss);
        expect(session.isLocked, isTrue);
      });
    });

    group('GameMode', () {
      for (final side in const [4, 5, 6]) {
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
        expect(GameMode.ghost.bestTimeKeyPrefix, 'ghost');
      });

      test('exposes per-mode supportedGridSizes and resolves fallback sizes safely', () {
        expect(GameMode.schulte.supportedGridSizes, const [4, 5, 6]);
        expect(GameMode.switchGrid.supportedGridSizes, const [4, 6]);
        expect(GameMode.ghost.supportedGridSizes, const [4, 5, 6]);
        expect(GameMode.echo.supportedGridSizes, isEmpty);

        expect(GameMode.schulte.defaultGridSize, 4);
        expect(GameMode.switchGrid.defaultGridSize, 4);
        expect(GameMode.ghost.defaultGridSize, 4);

        // Shared sizes are preserved.
        expect(GameMode.switchGrid.resolveGridSize(4), 4);
        expect(GameMode.switchGrid.resolveGridSize(6), 6);
        expect(GameMode.schulte.resolveGridSize(4), 4);
        expect(GameMode.schulte.resolveGridSize(6), 6);

        // Unsupported sizes fall back smoothly to nearest supported size.
        expect(GameMode.switchGrid.resolveGridSize(5), 4);
        expect(GameMode.switchGrid.resolveGridSize(8), 6);
        expect(GameMode.schulte.resolveGridSize(8), 6);
        expect(GameMode.ghost.resolveGridSize(8), 6);

        // Legacy persisted 3x3 falls back safely to 4x4.
        expect(GameMode.schulte.resolveGridSize(3), 4);
        expect(GameMode.switchGrid.resolveGridSize(3), 4);
        expect(GameMode.ghost.resolveGridSize(3), 4);
        expect(GameMode.schulte.resolveGridSize(null), 4);
      });

      test(
        'computes expected targetCountForSide across all supported sizes',
        () {
          expect(GameMode.ghost.targetCountForSide(4), 7);
          expect(GameMode.ghost.targetCountForSide(5), 9);
          expect(GameMode.ghost.targetCountForSide(6), 11);

          for (final side in GameMode.schulte.supportedGridSizes) {
            expect(GameMode.schulte.targetCountForSide(side), side * side);
          }
          for (final side in GameMode.switchGrid.supportedGridSizes) {
            expect(GameMode.switchGrid.targetCountForSide(side), side * side);
          }
          for (final side in GameMode.ghost.supportedGridSizes) {
            expect(GameMode.ghost.targetCountForSide(side), 2 * side - 1);
          }
        },
      );
    });

    group('GameMode.ghost board', () {
      for (final side in GameMode.ghost.supportedGridSizes) {
        test(
          'generates K = 2N - 1 active tiles (1..K) and N^2 - K empty cells for ${side}x$side',
          () {
            final expectedActive = 2 * side - 1;
            final expectedEmpty = side * side - expectedActive;
            final board = Board(
              side: side,
              mode: GameMode.ghost,
              random: Random(42),
            );

            expect(board.mode, GameMode.ghost);
            expect(board.size, side * side);
            expect(board.targetCount, expectedActive);
            expect(board.cells.length, side * side);
            expect(board.tiles.length, expectedActive);
            expect(board.sequence.length, expectedActive);
            expect(
              board.cells.where((cell) => cell == null).length,
              expectedEmpty,
            );

            final sortedValues = [...board.values]..sort();
            expect(
              sortedValues,
              List<int>.generate(expectedActive, (i) => i + 1),
            );

            for (var i = 0; i < expectedActive; i++) {
              expect(board.sequence[i].stepIndex, i);
              expect(board.sequence[i].value, i + 1);
              expect(board.sequence[i].series, TileSeries.primary);
            }
          },
        );
      }

      test('validates Board.fromCells and rejects malformed sparse grids', () {
        final sequence = Board.generateSequence(side: 3, mode: GameMode.ghost);
        final validCells = <GridTileItem?>[
          sequence[0],
          null,
          sequence[1],
          null,
          sequence[2],
          null,
          sequence[3],
          null,
          sequence[4],
        ];
        final board = Board.fromCells(
          side: 3,
          mode: GameMode.ghost,
          cells: validCells,
        );

        expect(board.cellAt(0, 0), sequence[0]);
        expect(board.cellAt(0, 1), isNull);
        expect(() => board.tileAt(0, 1), throwsStateError);
        expect(board.valueAt(0, 0), 1);

        // Wrong cell count or missing active tile must throw ArgumentError.
        expect(
          () => Board.fromCells(
            side: 3,
            mode: GameMode.ghost,
            cells: validCells.sublist(0, 8),
          ),
          throwsArgumentError,
        );
        expect(
          () => Board.fromCells(
            side: 3,
            mode: GameMode.ghost,
            cells: [
              sequence[0],
              null,
              sequence[1],
              null,
              sequence[2],
              null,
              sequence[3],
              null,
              null,
            ],
          ),
          throwsArgumentError,
        );
      });
    });
  });
}
