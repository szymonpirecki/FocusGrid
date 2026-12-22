/// Available tactile audio profiles for FocusGrid.
enum SoundPack {
  whisperLinear('whisper_linear', 'Whisper Linear'),
  liquidPlop('liquid_plop', 'Liquid Plop'),
  zenStone('zen_stone', 'Zen Stone'),
  hollowBamboo('hollow_bamboo', 'Hollow Bamboo'),
  watchmakerDial('watchmaker_dial', 'Watchmaker Dial'),
  softSynthPop('soft_synth_pop', 'Soft Synth Pop');

  final String id;
  final String displayName;

  const SoundPack(this.id, this.displayName);

  /// Resolves a stored pack identifier, safely falling back to [whisperLinear].
  static SoundPack fromId(String? id) {
    for (final pack in values) {
      if (pack.id == id) return pack;
    }
    return SoundPack.whisperLinear;
  }
}

/// Tactile haptic impulse types mapped to platform `HapticFeedback`.
enum HapticCue { selection, light, medium, heavy }
