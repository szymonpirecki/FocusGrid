import 'sound_effect.dart';

/// User preferences for tactile audio and haptic feedback.
final class FeedbackSettings {
  final bool soundEnabled;
  final bool hapticsEnabled;
  final SoundPack soundPack;

  const FeedbackSettings({
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.soundPack = SoundPack.whisperLinear,
  });

  FeedbackSettings copyWith({
    bool? soundEnabled,
    bool? hapticsEnabled,
    SoundPack? soundPack,
  }) {
    return FeedbackSettings(
      soundEnabled: soundEnabled ?? this.soundEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      soundPack: soundPack ?? this.soundPack,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is FeedbackSettings &&
            other.soundEnabled == soundEnabled &&
            other.hapticsEnabled == hapticsEnabled &&
            other.soundPack == soundPack;
  }

  @override
  int get hashCode => Object.hash(soundEnabled, hapticsEnabled, soundPack);
}
