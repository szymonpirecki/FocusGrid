import 'package:shared_preferences/shared_preferences.dart';

import '../../game/domain/game_mode.dart';
import '../../game/domain/game_result.dart';
import '../domain/best_times_repository.dart';
import '../domain/record_outcome.dart';

/// Stores personal best times locally using [SharedPreferences].
final class SharedPrefsBestTimesRepository implements BestTimesRepository {
  static String _keyFor(int boardSide, GameMode mode) {
    final prefix = mode.bestTimeKeyPrefix;
    if (prefix.isEmpty) {
      return 'best_time_ms_$boardSide';
    }
    return 'best_time_ms_${prefix}_$boardSide';
  }

  final Future<SharedPreferences> Function() _prefsProvider;

  SharedPrefsBestTimesRepository({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  @override
  Future<Duration?> getBestTime(
    int boardSide, {
    GameMode mode = GameMode.schulte,
  }) async {
    final prefs = await _prefsProvider();
    final millis = prefs.getInt(_keyFor(boardSide, mode));
    if (millis == null || millis < 0) {
      return null;
    }
    return Duration(milliseconds: millis);
  }

  @override
  Future<RecordOutcome> recordResult(GameResult result) async {
    final prefs = await _prefsProvider();
    final key = _keyFor(result.boardSide, result.mode);
    final previousMillis = prefs.getInt(key);
    final previousBest = previousMillis != null && previousMillis >= 0
        ? Duration(milliseconds: previousMillis)
        : null;

    final outcome = RecordOutcome.evaluate(
      elapsed: result.elapsed,
      previousBest: previousBest,
    );

    if (outcome.isNewRecord) {
      await prefs.setInt(key, result.elapsed.inMilliseconds);
    }

    return outcome;
  }
}
