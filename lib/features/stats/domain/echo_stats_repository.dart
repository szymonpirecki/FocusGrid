import '../../game/domain/echo_result.dart';
import 'echo_record_outcome.dart';

/// Persistence contract for storing personal best Echo accuracy percentages
/// per `(nLevel, rounds)` combination.
abstract interface class EchoStatsRepository {
  Future<int?> getBestAccuracy({required int nLevel, required int rounds});

  Future<EchoRecordOutcome> recordResult(EchoResult result);
}
