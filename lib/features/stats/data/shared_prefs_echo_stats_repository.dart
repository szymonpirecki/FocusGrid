import 'package:shared_preferences/shared_preferences.dart';

import '../../game/domain/echo_result.dart';
import '../domain/echo_record_outcome.dart';
import '../domain/echo_stats_repository.dart';

/// Stores Echo (Spatial N-Back) personal best accuracy percentages locally
/// using [SharedPreferences], keyed independently per `(nLevel, rounds)`.
final class SharedPrefsEchoStatsRepository implements EchoStatsRepository {
  static String keyFor({required int nLevel, required int rounds}) {
    return 'echo_best_accuracy_n${nLevel}_r$rounds';
  }

  final Future<SharedPreferences> Function() _prefsProvider;

  SharedPrefsEchoStatsRepository({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  int? _readValidAccuracy(SharedPreferences prefs, String key) {
    final stored = prefs.getInt(key);
    if (stored == null || stored < 0 || stored > 100) {
      return null;
    }
    return stored;
  }

  @override
  Future<int?> getBestAccuracy({
    required int nLevel,
    required int rounds,
  }) async {
    final prefs = await _prefsProvider();
    return _readValidAccuracy(prefs, keyFor(nLevel: nLevel, rounds: rounds));
  }

  @override
  Future<EchoRecordOutcome> recordResult(EchoResult result) async {
    final prefs = await _prefsProvider();
    final key = keyFor(nLevel: result.nLevel, rounds: result.rounds);
    final previousBest = _readValidAccuracy(prefs, key);

    final accuracy = result.accuracyPercent;
    final outcome = EchoRecordOutcome.evaluate(
      accuracyPercent: accuracy,
      previousBestAccuracy: previousBest,
    );

    if (outcome.isNewRecord) {
      await prefs.setInt(key, accuracy);
    }

    return outcome;
  }
}
