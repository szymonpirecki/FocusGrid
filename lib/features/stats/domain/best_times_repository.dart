import '../../game/domain/game_result.dart';
import 'record_outcome.dart';

/// Persistence contract for storing personal best times per board size.
abstract interface class BestTimesRepository {
  Future<Duration?> getBestTime(int boardSide);

  Future<RecordOutcome> recordResult(GameResult result);
}
