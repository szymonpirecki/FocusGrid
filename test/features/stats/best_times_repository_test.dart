import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/data/shared_prefs_game_mode_repository.dart';
import 'package:focus_grid/features/game/domain/game_mode.dart';
import 'package:focus_grid/features/game/domain/game_result.dart';
import 'package:focus_grid/features/stats/data/shared_prefs_best_times_repository.dart';
import 'package:focus_grid/features/stats/domain/record_outcome.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('RecordOutcome.evaluate', () {
    test('marks first run as first record without delta', () {
      final outcome = RecordOutcome.evaluate(
        elapsed: const Duration(seconds: 15),
        previousBest: null,
      );

      expect(outcome.isNewRecord, isTrue);
      expect(outcome.isFirstRecord, isTrue);
      expect(outcome.bestTime, const Duration(seconds: 15));
      expect(outcome.delta, isNull);
    });

    test('computes negative delta when beating an existing record', () {
      final outcome = RecordOutcome.evaluate(
        elapsed: const Duration(seconds: 14, milliseconds: 400),
        previousBest: const Duration(seconds: 15),
      );

      expect(outcome.isNewRecord, isTrue);
      expect(outcome.isFirstRecord, isFalse);
      expect(outcome.bestTime, const Duration(seconds: 14, milliseconds: 400));
      expect(outcome.delta, const Duration(milliseconds: -600));
    });

    test('computes positive delta when slower than existing record', () {
      final outcome = RecordOutcome.evaluate(
        elapsed: const Duration(seconds: 15, milliseconds: 400),
        previousBest: const Duration(seconds: 15),
      );

      expect(outcome.isNewRecord, isFalse);
      expect(outcome.isFirstRecord, isFalse);
      expect(outcome.previousBest, const Duration(seconds: 15));
      expect(outcome.bestTime, const Duration(seconds: 15));
      expect(outcome.delta, const Duration(milliseconds: 400));
    });

    test('treats exact tie as non-record with zero delta', () {
      final outcome = RecordOutcome.evaluate(
        elapsed: const Duration(seconds: 15),
        previousBest: const Duration(seconds: 15),
      );

      expect(outcome.isNewRecord, isFalse);
      expect(outcome.isFirstRecord, isFalse);
      expect(outcome.previousBest, const Duration(seconds: 15));
      expect(outcome.bestTime, const Duration(seconds: 15));
      expect(outcome.delta, Duration.zero);
    });
  });

  group('SharedPrefsBestTimesRepository', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('persists best times independently per board side', () async {
      final repo = SharedPrefsBestTimesRepository();
      final now = DateTime.utc(2026, 12, 20, 20, 0);

      expect(await repo.getBestTime(5), isNull);

      final first = await repo.recordResult(
        GameResult(
          boardSide: 5,
          elapsed: const Duration(seconds: 20),
          completedAt: now,
        ),
      );
      expect(first.isFirstRecord, isTrue);
      expect(await repo.getBestTime(5), const Duration(seconds: 20));
      expect(await repo.getBestTime(3), isNull);

      final slower = await repo.recordResult(
        GameResult(
          boardSide: 5,
          elapsed: const Duration(seconds: 22),
          completedAt: now,
        ),
      );
      expect(slower.isNewRecord, isFalse);
      expect(await repo.getBestTime(5), const Duration(seconds: 20));

      final faster = await repo.recordResult(
        GameResult(
          boardSide: 5,
          elapsed: const Duration(seconds: 18, milliseconds: 500),
          completedAt: now,
        ),
      );
      expect(faster.isNewRecord, isTrue);
      expect(faster.delta, const Duration(milliseconds: -1500));
      expect(
        await repo.getBestTime(5),
        const Duration(seconds: 18, milliseconds: 500),
      );
    });

    test(
      'ignores negative stored values and overwrites them on next run',
      () async {
        SharedPreferences.setMockInitialValues({'best_time_ms_5': -250});
        final repo = SharedPrefsBestTimesRepository();
        final now = DateTime.utc(2026, 12, 22, 18, 0);

        expect(await repo.getBestTime(5), isNull);

        final outcome = await repo.recordResult(
          GameResult(
            boardSide: 5,
            elapsed: const Duration(seconds: 12),
            completedAt: now,
          ),
        );

        expect(outcome.isNewRecord, isTrue);
        expect(outcome.isFirstRecord, isTrue);
        expect(await repo.getBestTime(5), const Duration(seconds: 12));
      },
    );

    test('does not overwrite stored value on an exact tie', () async {
      SharedPreferences.setMockInitialValues({'best_time_ms_4': 9500});
      final repo = SharedPrefsBestTimesRepository();
      final now = DateTime.utc(2026, 12, 22, 18, 0);

      final outcome = await repo.recordResult(
        GameResult(
          boardSide: 4,
          elapsed: const Duration(milliseconds: 9500),
          completedAt: now,
        ),
      );

      expect(outcome.isNewRecord, isFalse);
      expect(outcome.delta, Duration.zero);
      expect(await repo.getBestTime(4), const Duration(milliseconds: 9500));
    });

    test('keeps Schulte legacy keys intact and stores Switch and Ghost records separately', () async {
      SharedPreferences.setMockInitialValues({'best_time_ms_5': 14200});
      final repo = SharedPrefsBestTimesRepository();
      final now = DateTime.utc(2026, 12, 23, 1, 0);

      // Existing Schulte record is readable under legacy key.
      expect(
        await repo.getBestTime(5, mode: GameMode.schulte),
        const Duration(milliseconds: 14200),
      );
      // Switch and Ghost records for the same board size start empty.
      expect(await repo.getBestTime(5, mode: GameMode.switchGrid), isNull);
      expect(await repo.getBestTime(5, mode: GameMode.ghost), isNull);

      // Recording Switch and Ghost results does not overwrite Schulte or each other.
      final switchOutcome = await repo.recordResult(
        GameResult(
          boardSide: 5,
          mode: GameMode.switchGrid,
          elapsed: const Duration(seconds: 19, milliseconds: 500),
          completedAt: now,
        ),
      );
      final ghostOutcome = await repo.recordResult(
        GameResult(
          boardSide: 5,
          mode: GameMode.ghost,
          elapsed: const Duration(seconds: 8, milliseconds: 750),
          completedAt: now,
        ),
      );
      expect(switchOutcome.isFirstRecord, isTrue);
      expect(ghostOutcome.isFirstRecord, isTrue);
      expect(
        await repo.getBestTime(5, mode: GameMode.switchGrid),
        const Duration(seconds: 19, milliseconds: 500),
      );
      expect(
        await repo.getBestTime(5, mode: GameMode.ghost),
        const Duration(seconds: 8, milliseconds: 750),
      );
      expect(
        await repo.getBestTime(5, mode: GameMode.schulte),
        const Duration(milliseconds: 14200),
      );

      // Verify exact underlying SharedPreferences keys.
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('best_time_ms_5'), 14200);
      expect(prefs.getInt('best_time_ms_switch_grid_5'), 19500);
      expect(prefs.getInt('best_time_ms_ghost_5'), 8750);
    });
  });

  group('SharedPrefsGameModeRepository', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('defaults to schulte when unset or invalid', () async {
      final repo = SharedPrefsGameModeRepository();
      expect(await repo.loadSelectedMode(), GameMode.schulte);

      SharedPreferences.setMockInitialValues({
        SharedPrefsGameModeRepository.storageKey: 'unknown_mode',
      });
      expect(await repo.loadSelectedMode(), GameMode.schulte);
    });

    test('persists and restores selected mode', () async {
      final repo = SharedPrefsGameModeRepository();
      await repo.saveSelectedMode(GameMode.switchGrid);
      expect(await repo.loadSelectedMode(), GameMode.switchGrid);

      await repo.saveSelectedMode(GameMode.ghost);
      expect(await repo.loadSelectedMode(), GameMode.ghost);

      await repo.saveSelectedMode(GameMode.schulte);
      expect(await repo.loadSelectedMode(), GameMode.schulte);
    });
  });
}
