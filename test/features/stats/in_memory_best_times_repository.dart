import 'package:focus_grid/features/game/domain/game_mode.dart';
import 'package:focus_grid/features/game/domain/game_result.dart';
import 'package:focus_grid/features/stats/domain/best_times_repository.dart';
import 'package:focus_grid/features/stats/domain/record_outcome.dart';

/// Lightweight in-memory implementation of [BestTimesRepository] for tests.
final class InMemoryBestTimesRepository implements BestTimesRepository {
  final Map<(GameMode, int), Duration> _bestTimes;

  InMemoryBestTimesRepository([
    Map<int, Duration>? initialSchulte,
    Map<(GameMode, int), Duration>? initialByMode,
  ]) : _bestTimes = {
         if (initialSchulte != null)
           for (final entry in initialSchulte.entries)
             (GameMode.schulte, entry.key): entry.value,
         ...?initialByMode,
       };

  @override
  Future<Duration?> getBestTime(
    int boardSide, {
    GameMode mode = GameMode.schulte,
  }) async => _bestTimes[(mode, boardSide)];

  @override
  Future<RecordOutcome> recordResult(GameResult result) async {
    final key = (result.mode, result.boardSide);
    final outcome = RecordOutcome.evaluate(
      elapsed: result.elapsed,
      previousBest: _bestTimes[key],
    );

    if (outcome.isNewRecord) {
      _bestTimes[key] = result.elapsed;
    }

    return outcome;
  }
}
