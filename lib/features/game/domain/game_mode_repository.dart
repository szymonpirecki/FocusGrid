import 'game_mode.dart';

/// Persistence contract for storing the last selected [GameMode].
abstract interface class GameModeRepository {
  Future<GameMode> loadSelectedMode();

  Future<void> saveSelectedMode(GameMode mode);
}
