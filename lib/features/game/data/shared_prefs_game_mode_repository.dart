import 'package:shared_preferences/shared_preferences.dart';

import '../domain/game_mode.dart';
import '../domain/game_mode_repository.dart';

/// Stores the last selected [GameMode] locally using [SharedPreferences].
final class SharedPrefsGameModeRepository implements GameModeRepository {
  static const String storageKey = 'focus_grid_game_mode';

  final Future<SharedPreferences> Function() _prefsProvider;

  SharedPrefsGameModeRepository({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  @override
  Future<GameMode> loadSelectedMode() async {
    final prefs = await _prefsProvider();
    return GameMode.fromStorageId(prefs.getString(storageKey));
  }

  @override
  Future<void> saveSelectedMode(GameMode mode) async {
    final prefs = await _prefsProvider();
    await prefs.setString(storageKey, mode.storageId);
  }
}
