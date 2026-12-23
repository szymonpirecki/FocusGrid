import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/echo_result.dart';
import 'package:focus_grid/features/game/domain/game_mode.dart';
import 'package:focus_grid/features/game/domain/game_result.dart';
import 'package:focus_grid/features/stats/data/shared_prefs_best_times_repository.dart';
import 'package:focus_grid/features/stats/data/shared_prefs_echo_stats_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

EchoResult _makeResult({
  required int nLevel,
  required int rounds,
  required int hits,
  required int misses,
  int falseAlarms = 0,
}) {
  return EchoResult(
    nLevel: nLevel,
    rounds: rounds,
    hits: hits,
    misses: misses,
    falseAlarms: falseAlarms,
    correctRejections: rounds - hits - misses - falseAlarms,
    completedAt: DateTime.utc(2026, 12, 23),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SharedPrefsEchoStatsRepository', () {
    test('returns null when no record exists yet', () async {
      final repo = SharedPrefsEchoStatsRepository();

      expect(await repo.getBestAccuracy(nLevel: 2, rounds: 20), isNull);
    });

    test(
      'saves first record and beats it only with strictly higher accuracy',
      () async {
        final repo = SharedPrefsEchoStatsRepository();

        // First run: 4 / (4 + 2 + 0) = 67%
        final first = await repo.recordResult(
          _makeResult(nLevel: 2, rounds: 20, hits: 4, misses: 2),
        );
        expect(first.isNewRecord, isTrue);
        expect(first.isFirstRecord, isTrue);
        expect(first.previousBestAccuracy, isNull);
        expect(first.bestAccuracy, 67);
        expect(first.delta, isNull);
        expect(await repo.getBestAccuracy(nLevel: 2, rounds: 20), 67);

        // Equal accuracy: 67% -> not a new record
        final tied = await repo.recordResult(
          _makeResult(nLevel: 2, rounds: 20, hits: 4, misses: 2),
        );
        expect(tied.isNewRecord, isFalse);
        expect(tied.isFirstRecord, isFalse);
        expect(tied.previousBestAccuracy, 67);
        expect(tied.bestAccuracy, 67);
        expect(tied.delta, 0);

        // Lower accuracy: 3 / (3 + 3 + 0) = 50% -> not a new record
        final worse = await repo.recordResult(
          _makeResult(nLevel: 2, rounds: 20, hits: 3, misses: 3),
        );
        expect(worse.isNewRecord, isFalse);
        expect(worse.previousBestAccuracy, 67);
        expect(worse.bestAccuracy, 67);
        expect(worse.delta, -17);
        expect(await repo.getBestAccuracy(nLevel: 2, rounds: 20), 67);

        // Higher accuracy: 6 / (6 + 0 + 1) = 86% -> new record
        final better = await repo.recordResult(
          _makeResult(
            nLevel: 2,
            rounds: 20,
            hits: 6,
            misses: 0,
            falseAlarms: 1,
          ),
        );
        expect(better.isNewRecord, isTrue);
        expect(better.isFirstRecord, isFalse);
        expect(better.previousBestAccuracy, 67);
        expect(better.bestAccuracy, 86);
        expect(better.delta, 19);
        expect(await repo.getBestAccuracy(nLevel: 2, rounds: 20), 86);
      },
    );

    test('stores records independently per (nLevel, rounds) pair', () async {
      final repo = SharedPrefsEchoStatsRepository();

      await repo.recordResult(
        _makeResult(nLevel: 1, rounds: 10, hits: 3, misses: 0), // 100%
      );
      await repo.recordResult(
        _makeResult(nLevel: 1, rounds: 20, hits: 5, misses: 2), // 71%
      );
      await repo.recordResult(
        _makeResult(nLevel: 3, rounds: 10, hits: 2, misses: 1), // 67%
      );
      await repo.recordResult(
        _makeResult(nLevel: 3, rounds: 20, hits: 6, misses: 1), // 86%
      );

      expect(await repo.getBestAccuracy(nLevel: 1, rounds: 10), 100);
      expect(await repo.getBestAccuracy(nLevel: 1, rounds: 20), 71);
      expect(await repo.getBestAccuracy(nLevel: 3, rounds: 10), 67);
      expect(await repo.getBestAccuracy(nLevel: 3, rounds: 20), 86);
      expect(await repo.getBestAccuracy(nLevel: 2, rounds: 15), isNull);
    });

    test(
      'does not interfere with existing Schulte, Switch, or Ghost storage keys',
      () async {
        final bestTimesRepo = SharedPrefsBestTimesRepository();
        final echoRepo = SharedPrefsEchoStatsRepository();

        await bestTimesRepo.recordResult(
          GameResult(
            boardSide: 3,
            mode: GameMode.schulte,
            elapsed: const Duration(seconds: 7),
            completedAt: DateTime.utc(2026, 12, 23),
          ),
        );
        await bestTimesRepo.recordResult(
          GameResult(
            boardSide: 3,
            mode: GameMode.switchGrid,
            elapsed: const Duration(seconds: 9),
            completedAt: DateTime.utc(2026, 12, 23),
          ),
        );
        await bestTimesRepo.recordResult(
          GameResult(
            boardSide: 3,
            mode: GameMode.ghost,
            elapsed: const Duration(seconds: 5),
            completedAt: DateTime.utc(2026, 12, 23),
          ),
        );

        await echoRepo.recordResult(
          _makeResult(nLevel: 3, rounds: 20, hits: 6, misses: 1), // 86%
        );

        expect(
          await bestTimesRepo.getBestTime(3, mode: GameMode.schulte),
          const Duration(seconds: 7),
        );
        expect(
          await bestTimesRepo.getBestTime(3, mode: GameMode.switchGrid),
          const Duration(seconds: 9),
        );
        expect(
          await bestTimesRepo.getBestTime(3, mode: GameMode.ghost),
          const Duration(seconds: 5),
        );
        expect(await echoRepo.getBestAccuracy(nLevel: 3, rounds: 20), 86);
      },
    );

    test('ignores and overwrites out-of-range corrupted values in SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({
        SharedPrefsEchoStatsRepository.keyFor(nLevel: 2, rounds: 20): -5,
        SharedPrefsEchoStatsRepository.keyFor(nLevel: 3, rounds: 20): 150,
      });

      final repo = SharedPrefsEchoStatsRepository();
      expect(await repo.getBestAccuracy(nLevel: 2, rounds: 20), isNull);
      expect(await repo.getBestAccuracy(nLevel: 3, rounds: 20), isNull);

      final outcome = await repo.recordResult(
        _makeResult(nLevel: 2, rounds: 20, hits: 5, misses: 2), // 71%
      );
      expect(outcome.isFirstRecord, isTrue);
      expect(outcome.isNewRecord, isTrue);
      expect(outcome.previousBestAccuracy, isNull);
      expect(outcome.bestAccuracy, 71);
      expect(await repo.getBestAccuracy(nLevel: 2, rounds: 20), 71);
    });
  });
}
