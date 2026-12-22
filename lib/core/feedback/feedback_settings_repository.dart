import 'package:shared_preferences/shared_preferences.dart';

import 'feedback_settings.dart';
import 'sound_effect.dart';

/// Persists sound, sound-pack, and haptics preferences across app launches.
abstract interface class FeedbackSettingsRepository {
  Future<FeedbackSettings> load();
  Future<void> save(FeedbackSettings settings);
}

/// Stores [FeedbackSettings] locally using [SharedPreferences].
final class SharedPrefsFeedbackSettingsRepository
    implements FeedbackSettingsRepository {
  static const String _soundKey = 'feedback_sound_enabled';
  static const String _hapticsKey = 'feedback_haptics_enabled';
  static const String _soundPackKey = 'focus_grid_sound_pack';

  final Future<SharedPreferences> Function() _prefsProvider;

  SharedPrefsFeedbackSettingsRepository({
    Future<SharedPreferences> Function()? prefsProvider,
  }) : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  @override
  Future<FeedbackSettings> load() async {
    final prefs = await _prefsProvider();
    return FeedbackSettings(
      soundEnabled: prefs.getBool(_soundKey) ?? true,
      hapticsEnabled: prefs.getBool(_hapticsKey) ?? true,
      soundPack: SoundPack.fromId(prefs.getString(_soundPackKey)),
    );
  }

  @override
  Future<void> save(FeedbackSettings settings) async {
    final prefs = await _prefsProvider();
    await prefs.setBool(_soundKey, settings.soundEnabled);
    await prefs.setBool(_hapticsKey, settings.hapticsEnabled);
    await prefs.setString(_soundPackKey, settings.soundPack.id);
  }
}
