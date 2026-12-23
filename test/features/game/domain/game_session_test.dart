import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/board.dart';
import 'package:focus_grid/features/game/domain/game_mode.dart';
import 'package:focus_grid/features/game/domain/game_result.dart';
import 'package:focus_grid/features/game/domain/game_session.dart';
import 'package:focus_grid/features/game/domain/grid_tile_item.dart';
import 'package:focus_grid/features/game/domain/tap_result.dart';

void main() {
  group('GameSession', () {
    late Board board2x2;
    late Duration elapsed;
    late DateTime completedAt;
    late GameSession session;

    setUp(() {
      board2x2 = Board.fromValues(side: 2, values: [3, 1, 4, 2]);
      elapsed = Duration.zero;
      completedAt = DateTime.utc(2026, 12, 20, 18, 0, 0);
      session = GameSession(
        board: board2x2,
        elapsedClock: () => elapsed,
        wallClock: () => completedAt,
      );
    });

    test(
      'starts immediately with expectedNumber 1, unlocked, zero elapsed',
      () {
        expect(session.expectedNumber, 1);
        expect(session.isLocked, isFalse);
        expect(session.isFinished, isFalse);
        expect(session.result, isNull);
        expect(session.elapsed, Duration.zero);

        elapsed += const Duration(seconds: 3);
        expect(session.elapsed, const Duration(seconds: 3));
      },
    );

    test('locks board for 1s after a wrong tap and ignores taps while locked', () {
      expect(session.remainingLockout, Duration.zero);
      expect(session.tap(2), TapResult.miss);
      expect(session.isLocked, isTrue);
      expect(session.remainingLockout, const Duration(seconds: 1));
      expect(session.expectedNumber, 1);

      // Even a correct tap is ignored during the 1s lockout.
      elapsed += const Duration(milliseconds: 999);
      expect(session.isLocked, isTrue);
      expect(session.remainingLockout, const Duration(milliseconds: 1));
      expect(session.tap(1), TapResult.ignored);
      expect(session.expectedNumber, 1);

      // At exactly 1s the board unlocks and accepts taps again.
      elapsed += const Duration(milliseconds: 1);
      expect(session.isLocked, isFalse);
      expect(session.remainingLockout, Duration.zero);
      expect(session.tap(1), TapResult.hit);
      expect(session.expectedNumber, 2);

      // Tapping an already-found number is ignored and does not lock the board.
      expect(session.tap(1), TapResult.ignored);
      expect(session.isLocked, isFalse);
      expect(session.remainingLockout, Duration.zero);
      expect(session.expectedNumber, 2);
    });

    test('finishes on final number and freezes elapsed time', () {
      elapsed += const Duration(seconds: 2);
      expect(session.tap(1), TapResult.hit);

      // Wrong tap locks for 1s while real time keeps advancing.
      elapsed += const Duration(seconds: 1);
      expect(session.tap(4), TapResult.miss);
      elapsed += const Duration(seconds: 1);

      elapsed += const Duration(seconds: 2);
      expect(session.tap(2), TapResult.hit);
      expect(session.tap(3), TapResult.hit);

      elapsed += const Duration(milliseconds: 500);
      completedAt = DateTime.utc(2026, 12, 20, 18, 0, 6, 500);
      expect(session.tap(4), TapResult.finished);

      expect(session.isFinished, isTrue);
      expect(session.isLocked, isFalse);
      expect(session.expectedNumber, isNull);
      expect(session.elapsed, const Duration(seconds: 6, milliseconds: 500));
      expect(
        session.result,
        GameResult(
          boardSide: 2,
          elapsed: const Duration(seconds: 6, milliseconds: 500),
          completedAt: DateTime.utc(2026, 12, 20, 18, 0, 6, 500),
        ),
      );

      // Time stays frozen and further taps are ignored after completion.
      elapsed += const Duration(seconds: 10);
      expect(session.elapsed, const Duration(seconds: 6, milliseconds: 500));
      expect(session.tap(4), TapResult.ignored);
    });

    group('GameMode.switchGrid', () {
      test('treats tapping white 3 as a miss when target is blue 3', () {
        final sequence = Board.generateSequence(
          side: 4,
          mode: GameMode.switchGrid,
        );
        final board = Board.fromTiles(
          side: 4,
          mode: GameMode.switchGrid,
          tiles: sequence,
        );
        var switchElapsed = Duration.zero;
        final switchSession = GameSession(
          board: board,
          elapsedClock: () => switchElapsed,
          wallClock: () => completedAt,
        );

        // Advance to step 4: 1(B), 8(W), 2(B), 7(W) -> next is 3(B).
        for (var i = 0; i < 4; i++) {
          expect(switchSession.tapTile(sequence[i]), TapResult.hit);
        }

        final blueThree = sequence[4];
        final whiteThree = sequence.firstWhere(
          (tile) => tile.value == 3 && tile.series == TileSeries.secondary,
        );
        expect(switchSession.expectedTile, blueThree);
        expect(whiteThree.stepIndex, isNot(blueThree.stepIndex));

        // Tapping white 3 instead of blue 3 must be a miss and lock the board.
        expect(switchSession.tapTile(whiteThree), TapResult.miss);
        expect(switchSession.isLocked, isTrue);
        expect(switchSession.expectedTile, blueThree);

        // After lockout clears, tapping blue 3 succeeds.
        switchElapsed += const Duration(seconds: 1);
        expect(switchSession.tapTile(blueThree), TapResult.hit);
        expect(switchSession.expectedStepIndex, 5);
      });

      test('completes a full 3x3 Switch round and records switchGrid mode', () {
        final sequence = Board.generateSequence(
          side: 3,
          mode: GameMode.switchGrid,
        );
        final board = Board.fromTiles(
          side: 3,
          mode: GameMode.switchGrid,
          tiles: sequence.reversed.toList(),
        );
        var switchElapsed = Duration.zero;
        final switchSession = GameSession(
          board: board,
          elapsedClock: () => switchElapsed,
          wallClock: () => completedAt,
        );

        for (var i = 0; i < sequence.length - 1; i++) {
          expect(switchSession.expectedTile, sequence[i]);
          expect(switchSession.foundCount, i);
          expect(switchSession.tapTile(sequence[i]), TapResult.hit);
        }

        switchElapsed += const Duration(seconds: 5, milliseconds: 250);
        expect(switchSession.tapTile(sequence.last), TapResult.finished);
        expect(switchSession.isFinished, isTrue);
        expect(switchSession.expectedTile, isNull);
        expect(switchSession.foundCount, 9);
        expect(
          switchSession.result,
          GameResult(
            boardSide: 3,
            mode: GameMode.switchGrid,
            elapsed: const Duration(seconds: 5, milliseconds: 250),
            completedAt: completedAt,
          ),
        );
      });

      test('ignores tapping an already-found tile without locking', () {
        final sequence = Board.generateSequence(
          side: 3,
          mode: GameMode.switchGrid,
        );
        final board = Board.fromTiles(
          side: 3,
          mode: GameMode.switchGrid,
          tiles: sequence,
        );
        final switchSession = GameSession(
          board: board,
          elapsedClock: () => Duration.zero,
          wallClock: () => completedAt,
        );

        expect(switchSession.tapTile(sequence[0]), TapResult.hit);
        expect(switchSession.tapTile(sequence[1]), TapResult.hit);

        // Re-tapping previously found tiles is ignored and does not trigger lockout.
        expect(switchSession.tapTile(sequence[0]), TapResult.ignored);
        expect(switchSession.tapTile(sequence[1]), TapResult.ignored);
        expect(switchSession.isLocked, isFalse);
        expect(switchSession.expectedStepIndex, 2);
      });

      test(
        'throws StateError when convenience tap(int) is used in switchGrid',
        () {
          final board = Board(side: 3, mode: GameMode.switchGrid);
          final switchSession = GameSession(
            board: board,
            elapsedClock: () => Duration.zero,
            wallClock: () => completedAt,
          );

          expect(() => switchSession.tap(1), throwsStateError);
        },
      );
    });

    group('GameMode.ghost', () {
      test('hides numbers right after tapping 1, ignores empty cells, reveals temporarily on miss, and finishes at K', () {
        final sequence = Board.generateSequence(side: 3, mode: GameMode.ghost);
        final board = Board.fromCells(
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
            sequence[4],
          ],
        );
        var ghostElapsed = Duration.zero;
        final ghostSession = GameSession(
          board: board,
          elapsedClock: () => ghostElapsed,
          wallClock: () => completedAt,
        );

        // Before tapping 1, all K numbers are visible.
        expect(ghostSession.numbersHidden, isFalse);
        expect(ghostSession.shouldHideUnfoundNumbers, isFalse);
        expect(ghostSession.expectedNumber, 1);

        // Empty cell taps are ignored and never lock the board.
        expect(ghostSession.tapCell(null), TapResult.ignored);
        expect(ghostSession.isLocked, isFalse);
        expect(ghostSession.numbersHidden, isFalse);

        // Tapping 1 enables hidden-numbers phase.
        ghostElapsed += const Duration(seconds: 1);
        expect(ghostSession.tapCell(sequence[0]), TapResult.hit);
        expect(ghostSession.numbersHidden, isTrue);
        expect(ghostSession.shouldHideUnfoundNumbers, isTrue);
        expect(ghostSession.expectedNumber, 2);
        expect(ghostSession.foundCount, 1);

        // Tapping an empty cell or an already-found tile stays ignored.
        expect(ghostSession.tapCell(null), TapResult.ignored);
        expect(ghostSession.tapCell(sequence[0]), TapResult.ignored);
        expect(ghostSession.isLocked, isFalse);
        expect(ghostSession.shouldHideUnfoundNumbers, isTrue);

        // Tapping a wrong active tile locks for 1s and reveals numbers for 0.5s.
        expect(ghostSession.tapCell(sequence[3]), TapResult.miss);
        expect(ghostSession.isLocked, isTrue);
        expect(ghostSession.isRevealing, isTrue);
        expect(ghostSession.numbersHidden, isTrue);
        expect(ghostSession.shouldHideUnfoundNumbers, isFalse);

        // Still revealed at 499ms, hidden again once 500ms elapses while lockout continues.
        ghostElapsed += const Duration(milliseconds: 499);
        expect(ghostSession.isLocked, isTrue);
        expect(ghostSession.isRevealing, isTrue);
        expect(ghostSession.shouldHideUnfoundNumbers, isFalse);

        ghostElapsed += const Duration(milliseconds: 1);
        expect(ghostSession.isLocked, isTrue);
        expect(ghostSession.isRevealing, isFalse);
        expect(ghostSession.shouldHideUnfoundNumbers, isTrue);

        // Lockout clears once the full 1s elapses.
        ghostElapsed += const Duration(milliseconds: 500);
        expect(ghostSession.isLocked, isFalse);
        expect(ghostSession.shouldHideUnfoundNumbers, isTrue);

        // Complete remaining tiles 2..5.
        expect(ghostSession.tapCell(sequence[1]), TapResult.hit);
        expect(ghostSession.tapCell(sequence[2]), TapResult.hit);
        expect(ghostSession.tapCell(sequence[3]), TapResult.hit);

        ghostElapsed += const Duration(seconds: 2);
        expect(ghostSession.tapCell(sequence[4]), TapResult.finished);
        expect(ghostSession.isFinished, isTrue);
        expect(ghostSession.foundCount, 5);
        expect(ghostSession.numbersHidden, isFalse);
        expect(ghostSession.shouldHideUnfoundNumbers, isFalse);
        expect(
          ghostSession.result,
          GameResult(
            boardSide: 3,
            mode: GameMode.ghost,
            elapsed: const Duration(seconds: 4),
            completedAt: completedAt,
          ),
        );
      });
    });
  });
}
