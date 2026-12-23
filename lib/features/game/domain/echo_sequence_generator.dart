import 'dart:math';

import 'echo_config.dart';

/// Immutable stimulus sequence for a single Echo (Spatial N-Back) round.
final class EchoSequence {
  final EchoConfig config;

  /// Row-major cell indices in `0 .. EchoConfig.cellCount - 1` for every step.
  final List<int> positions;

  EchoSequence({required this.config, required List<int> positions})
    : positions = List<int>.unmodifiable(positions) {
    if (this.positions.length != config.totalSteps) {
      throw ArgumentError.value(
        this.positions.length,
        'positions',
        'Expected ${config.totalSteps} positions for $config.',
      );
    }
    for (final pos in this.positions) {
      if (pos < 0 || pos >= EchoConfig.cellCount) {
        throw RangeError.range(pos, 0, EchoConfig.cellCount - 1, 'positions');
      }
    }
  }

  int get length => positions.length;

  /// Whether [stepIndex] is an evaluated trial (`>= nLevel`) whose cell
  /// matches the stimulus shown `nLevel` steps earlier.
  bool isMatchAt(int stepIndex) {
    RangeError.checkValidIndex(stepIndex, positions, 'stepIndex');
    if (stepIndex < config.nLevel) {
      return false;
    }
    return positions[stepIndex] == positions[stepIndex - config.nLevel];
  }

  /// Total number of match trials across all evaluated steps.
  int get matchCount {
    var count = 0;
    for (var i = config.nLevel; i < positions.length; i++) {
      if (isMatchAt(i)) {
        count++;
      }
    }
    return count;
  }
}

/// Deterministic generator for Echo (Spatial N-Back) stimulus sequences.
abstract final class EchoSequenceGenerator {
  /// Generates an [EchoSequence] with exact [EchoConfig.targetMatchCount]
  /// matches among the [EchoConfig.rounds] evaluated trials.
  ///
  /// Every chosen match step satisfies `positions[i] == positions[i - N]`, and
  /// every non-match evaluated step satisfies `positions[i] != positions[i - N]`.
  static EchoSequence generate({required EchoConfig config, Random? random}) {
    final rng = random ?? Random();
    final n = config.nLevel;
    final total = config.totalSteps;
    final positions = List<int>.filled(total, 0);

    // Warmup steps (0 .. N - 1) are uniformly random cells in 0..8.
    for (var i = 0; i < n; i++) {
      positions[i] = rng.nextInt(EchoConfig.cellCount);
    }

    // Choose exact indices among evaluated steps (N .. total - 1) to be matches.
    final evaluatedIndices = List<int>.generate(config.rounds, (i) => n + i);
    evaluatedIndices.shuffle(rng);
    final matchIndices = evaluatedIndices.take(config.targetMatchCount).toSet();

    for (var i = n; i < total; i++) {
      final referenceCell = positions[i - n];
      if (matchIndices.contains(i)) {
        positions[i] = referenceCell;
      } else {
        // Pick uniformly among the remaining 8 cells so positions[i] != referenceCell.
        final pick = rng.nextInt(EchoConfig.cellCount - 1);
        positions[i] = pick >= referenceCell ? pick + 1 : pick;
      }
    }

    return EchoSequence(config: config, positions: positions);
  }
}
