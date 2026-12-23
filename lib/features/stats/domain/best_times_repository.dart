import '../../game/domain/game_mode.dart';
import '../../game/domain/game_result.dart';
import 'record_outcome.dart';

/// Persistence contract for storing personal best times per mode and board size.
abstract interface class BestTimesRepository {
  Future<Duration?> getBestTime(
    int boardSide, {
    GameMode mode = GameMode.schulte,
  });

  Future<RecordOutcome> recordResult(GameResult result);
}
