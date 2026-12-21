import 'package:focus_grid/features/game/domain/game_result.dart';
import 'package:focus_grid/features/stats/domain/best_times_repository.dart';
import 'package:focus_grid/features/stats/domain/record_outcome.dart';

/// Lightweight in-memory implementation of [BestTimesRepository] for tests.
final class InMemoryBestTimesRepository implements BestTimesRepository {
  final Map<int, Duration> _bestTimes;

  InMemoryBestTimesRepository([Map<int, Duration>? initial])
    : _bestTimes = Map<int, Duration>.of(initial ?? const {});

  @override
  Future<Duration?> getBestTime(int boardSide) async => _bestTimes[boardSide];

  @override
  Future<RecordOutcome> recordResult(GameResult result) async {
    final outcome = RecordOutcome.evaluate(
      elapsed: result.elapsed,
      previousBest: _bestTimes[result.boardSide],
    );

    if (outcome.isNewRecord) {
      _bestTimes[result.boardSide] = result.elapsed;
    }

    return outcome;
  }
}
