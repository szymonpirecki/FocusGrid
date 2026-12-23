import 'package:focus_grid/features/game/domain/echo_result.dart';
import 'package:focus_grid/features/stats/domain/echo_record_outcome.dart';
import 'package:focus_grid/features/stats/domain/echo_stats_repository.dart';

/// Lightweight in-memory implementation of [EchoStatsRepository] for tests.
final class InMemoryEchoStatsRepository implements EchoStatsRepository {
  final Map<(int, int), int> _bestAccuracies;

  InMemoryEchoStatsRepository([Map<(int, int), int>? initial])
    : _bestAccuracies = {...?initial};

  @override
  Future<int?> getBestAccuracy({
    required int nLevel,
    required int rounds,
  }) async => _bestAccuracies[(nLevel, rounds)];

  @override
  Future<EchoRecordOutcome> recordResult(EchoResult result) async {
    final key = (result.nLevel, result.rounds);
    final accuracy = result.accuracyPercent;
    final outcome = EchoRecordOutcome.evaluate(
      accuracyPercent: accuracy,
      previousBestAccuracy: _bestAccuracies[key],
    );

    if (outcome.isNewRecord) {
      _bestAccuracies[key] = accuracy;
    }

    return outcome;
  }
}
