import '../../game/domain/game_result.dart';
import '../domain/best_times_repository.dart';
import '../domain/record_outcome.dart';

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
