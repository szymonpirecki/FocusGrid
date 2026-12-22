import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'feedback_settings.dart';
import 'feedback_settings_repository.dart';
import 'sound_effect.dart';
import 'web_vibration.dart';

/// Platform-agnostic sound player interface supporting selectable [SoundPack]s.
abstract interface class SoundPlayer {
  /// Synchronously unlocks platform audio inside a user gesture (needed on Web/iOS Safari).
  void unlock();

  Future<void> playTap(SoundPack pack);
  Future<void> playNewBest(SoundPack pack);
  Future<void> dispose();
}

/// Platform-agnostic haptics performer interface for deterministic unit tests.
abstract interface class HapticPerformer {
  Future<void> perform(HapticCue cue);
  void startSustainedVibration(Duration duration);
  void stopSustainedVibration();
}

/// Default [HapticPerformer] backed by Flutter's [HapticFeedback] on native
/// platforms and `navigator.vibrate` on Web browsers that support it.
final class PlatformHapticPerformer implements HapticPerformer {
  const PlatformHapticPerformer();

  @override
  Future<void> perform(HapticCue cue) {
    return switch (cue) {
      HapticCue.selection => HapticFeedback.selectionClick(),
      HapticCue.light => HapticFeedback.lightImpact(),
      HapticCue.medium => HapticFeedback.mediumImpact(),
      HapticCue.heavy => HapticFeedback.heavyImpact(),
    };
  }

  @override
  void startSustainedVibration(Duration duration) {
    vibrateWeb(duration.inMilliseconds);
  }

  @override
  void stopSustainedVibration() {
    cancelWebVibration();
  }
}

/// No-op [SoundPlayer] used as a safe fallback (e.g. in widget tests).
final class NoOpSoundPlayer implements SoundPlayer {
  const NoOpSoundPlayer();

  @override
  void unlock() {}

  @override
  Future<void> playTap(SoundPack pack) async {}

  @override
  Future<void> playNewBest(SoundPack pack) async {}

  @override
  Future<void> dispose() async {}
}

/// Coordinates sound packs, haptics, and persisted user toggles.
///
/// All storage and audio errors degrade gracefully so feedback never blocks
/// gameplay or UI interactions.
final class GameFeedbackController extends ChangeNotifier {
  final FeedbackSettingsRepository? _repository;
  final SoundPlayer _soundPlayer;
  final HapticPerformer _hapticPerformer;

  FeedbackSettings _settings;
  int _mutationVersion = 0;
  bool _disposed = false;

  GameFeedbackController({
    FeedbackSettingsRepository? repository,
    SoundPlayer? soundPlayer,
    HapticPerformer? hapticPerformer,
    FeedbackSettings initialSettings = const FeedbackSettings(),
  }) : this._internal(
         repository,
         soundPlayer ?? const NoOpSoundPlayer(),
         hapticPerformer ?? const PlatformHapticPerformer(),
         initialSettings,
       );

  GameFeedbackController._internal(
    this._repository,
    this._soundPlayer,
    this._hapticPerformer,
    this._settings,
  );

  FeedbackSettings get settings => _settings;
  bool get soundEnabled => _settings.soundEnabled;
  bool get hapticsEnabled => _settings.hapticsEnabled;
  SoundPack get soundPack => _settings.soundPack;

  Future<void> load() async {
    final repository = _repository;
    if (repository == null || _disposed) return;
    final versionAtStart = _mutationVersion;
    try {
      final loaded = await repository.load();
      if (_disposed ||
          versionAtStart != _mutationVersion ||
          loaded == _settings) {
        return;
      }
      _settings = loaded;
      notifyListeners();
    } on Object {
      // Keep defaults if storage is unavailable.
    }
  }

  Future<void> setSoundEnabled(bool enabled) async {
    if (_disposed || _settings.soundEnabled == enabled) return;
    _mutationVersion++;
    _settings = _settings.copyWith(soundEnabled: enabled);
    notifyListeners();
    if (enabled) {
      // Trigger preview tap synchronously inside the user gesture before
      // awaiting persistence so Web/iOS Safari unlocks AudioContext immediately.
      _triggerTapSound();
    }
    await _persist();
  }

  Future<void> toggleSound() => setSoundEnabled(!soundEnabled);

  Future<void> setHapticsEnabled(bool enabled) async {
    if (_disposed || _settings.hapticsEnabled == enabled) return;
    _mutationVersion++;
    _settings = _settings.copyWith(hapticsEnabled: enabled);
    notifyListeners();
    if (enabled) {
      _triggerHaptic(HapticCue.selection);
    } else {
      onLockoutVibrationStop();
    }
    await _persist();
  }

  Future<void> toggleHaptics() => setHapticsEnabled(!hapticsEnabled);

  Future<void> setSoundPack(SoundPack pack) async {
    if (_disposed || _settings.soundPack == pack) return;
    _mutationVersion++;
    _settings = _settings.copyWith(soundPack: pack);
    notifyListeners();
    if (_settings.soundEnabled) {
      _triggerTapSound();
    }
    await _persist();
  }

  Future<void> _persist() async {
    final repository = _repository;
    if (repository == null) return;
    try {
      await repository.save(_settings);
    } on Object {
      // Ignore persistence errors (e.g. private browsing / quota exceeded).
    }
  }

  void onSizeSelected() {
    _unlockSoundSafely();
    _triggerHaptic(HapticCue.selection);
  }

  void onPlayTapped() {
    _unlockSoundSafely();
    _triggerHaptic(HapticCue.light);
  }

  void onRoundStart() {
    _unlockSoundSafely();
    _triggerHaptic(HapticCue.selection);
  }

  void onHit() {
    _triggerTapSound();
    _triggerHaptic(HapticCue.light);
  }

  /// Final tile tap: plays the same cosy tap sound (no separate finish cue)
  /// paired with a medium haptic confirmation.
  void onFinalTileTap() {
    _triggerTapSound();
    _triggerHaptic(HapticCue.medium);
  }

  /// Wrong tile: haptics/vibration only (no error sound).
  void onMiss() {
    _triggerHaptic(HapticCue.heavy);
  }

  /// Starts continuous vibration on Web browsers that support `navigator.vibrate`.
  void onLockoutVibrationStart(Duration duration) {
    if (!_settings.hapticsEnabled || _disposed) return;
    try {
      _hapticPerformer.startSustainedVibration(duration);
    } on Object {
      // Ignore platform vibration errors.
    }
  }

  /// Stops any active sustained Web vibration (`navigator.vibrate(0)`).
  void onLockoutVibrationStop() {
    try {
      _hapticPerformer.stopSustainedVibration();
    } on Object {
      // Ignore platform vibration errors.
    }
  }

  /// Additional haptic pulse fired periodically during the 1-second lockout
  /// on native mobile (without replaying the error sound).
  void onLockoutPulse() {
    _triggerHaptic(HapticCue.heavy);
  }

  /// Plays the warm celebratory arpeggio only when a new personal best is set.
  void onNewBest() {
    _triggerNewBestSound();
  }

  void _unlockSoundSafely() {
    if (!_settings.soundEnabled || _disposed) return;
    try {
      _soundPlayer.unlock();
    } on Object {
      // Ignore audio unlock errors.
    }
  }

  void _triggerTapSound() {
    if (!_settings.soundEnabled || _disposed) return;
    unawaited(_runAudioSafely(() => _soundPlayer.playTap(_settings.soundPack)));
  }

  void _triggerNewBestSound() {
    if (!_settings.soundEnabled || _disposed) return;
    unawaited(
      _runAudioSafely(() => _soundPlayer.playNewBest(_settings.soundPack)),
    );
  }

  void _triggerHaptic(HapticCue cue) {
    if (!_settings.hapticsEnabled || _disposed) return;
    unawaited(_hapticSafely(cue));
  }

  Future<void> _runAudioSafely(Future<void> Function() action) async {
    try {
      await action();
    } on Object {
      // Audio playback errors (e.g. autoplay policy) must never crash gameplay.
    }
  }

  Future<void> _hapticSafely(HapticCue cue) async {
    try {
      await _hapticPerformer.perform(cue);
    } on Object {
      // Ignore platform haptic errors.
    }
  }

  Future<void> _disposeSoundSafely() async {
    try {
      await _soundPlayer.dispose();
    } on Object {
      // Ignore audio teardown errors on shutdown.
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    onLockoutVibrationStop();
    unawaited(_disposeSoundSafely());
    super.dispose();
  }
}
