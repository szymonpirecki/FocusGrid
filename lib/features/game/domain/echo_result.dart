/// Signal-detection classification of a completed evaluated Echo trial.
enum EchoStepOutcome {
  /// Target matched N steps back and the player tapped Match.
  hit,

  /// Target matched N steps back, but the player did not tap Match in time.
  miss,

  /// Target did not match N steps back, yet the player tapped Match.
  falseAlarm,

  /// Target did not match N steps back and the player correctly withheld input.
  correctRejection,
}

/// Immediate outcome of tapping Match during an Echo step.
enum EchoTapOutcome {
  /// Correct Match tap on an evaluated matching step.
  hit,

  /// Incorrect Match tap on an evaluated non-matching step.
  falseAlarm,

  /// Ignored tap (warmup step, duplicate tap in the same step, or finished).
  ignored,
}

/// Immutable summary of a completed Echo (Spatial N-Back) round.
///
/// Accuracy uses the target-based formula (Critical Success Index / Jaccard):
/// `accuracyPercent = round(100 * hits / (hits + misses + falseAlarms))`.
///
/// This prevents passive non-responding from scoring ~67% via correct
/// rejections alone: doing nothing yields `0%`, while every missed target and
/// every false alarm lowers the score symmetrically. If `hits + misses +
/// falseAlarms == 0`, accuracy defaults to `100%`.
final class EchoResult {
  final int nLevel;
  final int rounds;
  final int hits;
  final int misses;
  final int falseAlarms;
  final int correctRejections;
  final DateTime completedAt;

  const EchoResult({
    required this.nLevel,
    required this.rounds,
    required this.hits,
    required this.misses,
    required this.falseAlarms,
    required this.correctRejections,
    required this.completedAt,
  }) : assert(nLevel >= 1, 'nLevel must be positive'),
       assert(rounds >= 1, 'rounds must be positive'),
       assert(hits >= 0, 'hits cannot be negative'),
       assert(misses >= 0, 'misses cannot be negative'),
       assert(falseAlarms >= 0, 'falseAlarms cannot be negative'),
       assert(correctRejections >= 0, 'correctRejections cannot be negative'),
       assert(
         hits + misses + falseAlarms + correctRejections == rounds,
         'Sum of step outcomes must equal rounds',
       );

  /// Total number of matching trials in the round (`hits + misses`).
  int get totalTargets => hits + misses;

  /// Rounded percentage (`0..100`) computed as
  /// `round(100 * hits / (hits + misses + falseAlarms))`.
  int get accuracyPercent {
    final denominator = hits + misses + falseAlarms;
    if (denominator == 0) {
      return 100;
    }
    return ((hits * 100) / denominator).round().clamp(0, 100);
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EchoResult &&
        other.nLevel == nLevel &&
        other.rounds == rounds &&
        other.hits == hits &&
        other.misses == misses &&
        other.falseAlarms == falseAlarms &&
        other.correctRejections == correctRejections &&
        other.completedAt == completedAt;
  }

  @override
  int get hashCode => Object.hash(
    nLevel,
    rounds,
    hits,
    misses,
    falseAlarms,
    correctRejections,
    completedAt,
  );

  @override
  String toString() {
    return 'EchoResult(nLevel: $nLevel, rounds: $rounds, '
        'accuracyPercent: $accuracyPercent%, hits: $hits, misses: $misses, '
        'falseAlarms: $falseAlarms, correctRejections: $correctRejections, '
        'completedAt: $completedAt)';
  }
}
