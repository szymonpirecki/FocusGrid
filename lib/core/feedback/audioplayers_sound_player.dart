import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'game_feedback_controller.dart';
import 'sound_effect.dart';

/// Native mobile/desktop [SoundPlayer] powered by `audioplayers`.
///
/// Uses a small round-robin pool of [AudioPlayer] instances and cycles across
/// 3 tap variations per [SoundPack] so rapid Schulte table taps stay organic
/// and never clip.
final class AudioplayersSoundPlayer implements SoundPlayer {
  static const int _poolSize = 4;
  static const int _tapVariants = 3;

  final List<AudioPlayer> _pool;
  final List<bool> _modeConfigured;
  int _nextPoolIndex = 0;
  int _nextTapVariant = 0;
  bool _disposed = false;

  AudioplayersSoundPlayer()
    : _pool = List<AudioPlayer>.generate(_poolSize, (_) => AudioPlayer()),
      _modeConfigured = List<bool>.filled(_poolSize, false);

  @override
  void unlock() {}

  @override
  Future<void> playTap(SoundPack pack) {
    final variant = _nextTapVariant;
    _nextTapVariant = (_nextTapVariant + 1) % _tapVariants;
    return _playAsset('sounds/${pack.id}_tap_$variant.wav');
  }

  @override
  Future<void> playNewBest(SoundPack pack) {
    return _playAsset('sounds/${pack.id}_new_best.wav');
  }

  Future<void> _playAsset(String assetPath) async {
    if (_disposed) return;
    final index = _nextPoolIndex;
    _nextPoolIndex = (_nextPoolIndex + 1) % _pool.length;
    final player = _pool[index];

    if (!kIsWeb && !_modeConfigured[index]) {
      await player.setPlayerMode(PlayerMode.lowLatency);
      if (_disposed) return;
      _modeConfigured[index] = true;
    }

    await player.stop();
    if (_disposed) return;

    await player.play(AssetSource(assetPath));
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    for (final player in _pool) {
      try {
        await player.dispose();
      } on Object {
        // Isolate disposal failures so every remaining player is still released.
      }
    }
  }
}
