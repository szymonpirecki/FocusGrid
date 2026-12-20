import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/board.dart';
import 'package:focus_grid/features/game/domain/game_result.dart';
import 'package:focus_grid/features/game/domain/game_session.dart';
import 'package:focus_grid/features/game/domain/tap_result.dart';

void main() {
  group('GameSession', () {
    late Board board2x2;
    late DateTime now;
    late GameSession session;

    setUp(() {
      board2x2 = Board.fromValues(side: 2, values: [3, 1, 4, 2]);
      now = DateTime.utc(2026, 12, 20, 18, 0, 0);
      session = GameSession(board: board2x2, clock: () => now);
    });

    test('starts immediately with expectedNumber 1 and zero elapsed time', () {
      expect(session.expectedNumber, 1);
      expect(session.isFinished, isFalse);
      expect(session.result, isNull);
      expect(session.elapsed, Duration.zero);

      now = now.add(const Duration(seconds: 3));
      expect(session.elapsed, const Duration(seconds: 3));
    });

    test('adds 500ms time penalty for each wrong tap', () {
      expect(session.tap(2), TapResult.miss);
      expect(session.expectedNumber, 1);
      expect(session.elapsed, const Duration(milliseconds: 500));

      expect(session.tap(1), TapResult.hit);
      expect(session.expectedNumber, 2);
      expect(session.elapsed, const Duration(milliseconds: 500));

      expect(session.tap(1), TapResult.miss);
      expect(session.expectedNumber, 2);
      expect(session.elapsed, const Duration(seconds: 1));
    });

    test(
      'includes penalties in final GameResult and freezes time on finish',
      () {
        now = now.add(const Duration(seconds: 2));
        expect(session.tap(1), TapResult.hit);

        // 1 wrong tap -> +0.5s penalty
        now = now.add(const Duration(seconds: 1));
        expect(session.tap(4), TapResult.miss);

        now = now.add(const Duration(seconds: 2));
        expect(session.tap(2), TapResult.hit);
        expect(session.tap(3), TapResult.hit);

        now = now.add(const Duration(milliseconds: 500));
        expect(session.tap(4), TapResult.finished);

        // 5.5s real time + 0.5s penalty = 6.0s total
        expect(session.isFinished, isTrue);
        expect(session.expectedNumber, isNull);
        expect(session.elapsed, const Duration(seconds: 6));
        expect(
          session.result,
          GameResult(
            boardSide: 2,
            elapsed: const Duration(seconds: 6),
            completedAt: DateTime.utc(2026, 12, 20, 18, 0, 5, 500),
          ),
        );

        // Time stays frozen and further taps are ignored after completion.
        now = now.add(const Duration(seconds: 10));
        expect(session.elapsed, const Duration(seconds: 6));
        expect(session.tap(4), TapResult.ignored);
      },
    );
  });
}
