/// Immutable configuration for an Echo (Spatial N-Back) round.
final class EchoConfig {
  /// Echo always runs on a fixed 3×3 spatial grid (cell indices `0..8`).
  static const int gridSide = 3;
  static const int cellCount = gridSide * gridSide;

  /// Supported N-Back difficulty levels (`2` through `4` steps back).
  static const List<int> supportedLevels = [2, 3, 4];
  static const int defaultLevel = 2;

  /// Supported counts of evaluated trials per round.
  static const List<int> supportedRounds = [10, 15, 20];
  static const int defaultRounds = 20;

  /// Default stimulus presentation timings (650 ms lit + 1350 ms blank = 2000 ms).
  static const Duration defaultStimulusDuration = Duration(milliseconds: 650);
  static const Duration defaultInterStimulusDuration = Duration(
    milliseconds: 1350,
  );

  /// Target share of match trials within evaluated rounds (~33%).
  static const double defaultMatchRatio = 0.33;

  /// N-Back depth (`2..4`).
  final int nLevel;

  /// Number of evaluated trials following the [nLevel] warmup stimuli.
  final int rounds;

  /// Duration for which the active grid cell stays highlighted.
  final Duration stimulusDuration;

  /// Blank-grid interval between consecutive stimuli.
  final Duration interStimulusDuration;

  EchoConfig({
    this.nLevel = defaultLevel,
    this.rounds = defaultRounds,
    this.stimulusDuration = defaultStimulusDuration,
    this.interStimulusDuration = defaultInterStimulusDuration,
  }) {
    if (!supportedLevels.contains(nLevel)) {
      throw ArgumentError.value(
        nLevel,
        'nLevel',
        'Supported N-Back levels are $supportedLevels.',
      );
    }
    if (!supportedRounds.contains(rounds)) {
      throw ArgumentError.value(
        rounds,
        'rounds',
        'Supported round counts are $supportedRounds.',
      );
    }
    if (stimulusDuration <= Duration.zero) {
      throw ArgumentError.value(
        stimulusDuration,
        'stimulusDuration',
        'Stimulus duration must be positive.',
      );
    }
    if (interStimulusDuration.isNegative) {
      throw ArgumentError.value(
        interStimulusDuration,
        'interStimulusDuration',
        'Inter-stimulus duration cannot be negative.',
      );
    }
  }

  /// Total sequence length: [nLevel] warmup steps + [rounds] evaluated trials.
  int get totalSteps => nLevel + rounds;

  /// Full cycle duration of a single step.
  Duration get stepDuration => stimulusDuration + interStimulusDuration;

  /// Exact number of guaranteed match trials within [rounds] evaluated steps
  /// (`3` for 10, `5` for 15, `7` for 20).
  int get targetMatchCount => (rounds * defaultMatchRatio).round();

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EchoConfig &&
        other.nLevel == nLevel &&
        other.rounds == rounds &&
        other.stimulusDuration == stimulusDuration &&
        other.interStimulusDuration == interStimulusDuration;
  }

  @override
  int get hashCode =>
      Object.hash(nLevel, rounds, stimulusDuration, interStimulusDuration);

  @override
  String toString() {
    return 'EchoConfig(nLevel: $nLevel, rounds: $rounds, '
        'stimulusDuration: $stimulusDuration, '
        'interStimulusDuration: $interStimulusDuration)';
  }
}
