import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/board.dart';
import 'package:focus_grid/features/game/domain/game_result.dart';
import 'package:focus_grid/features/game/domain/game_session.dart';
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
  });
}
