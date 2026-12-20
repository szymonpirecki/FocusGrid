/// Result of comparing a completed game time against the stored personal best.
final class RecordOutcome {
  final Duration? previousBest;
  final Duration bestTime;
  final bool isNewRecord;

  /// Difference between the current run and the reference record.
  ///
  /// Negative when an existing record was beaten, non-negative otherwise,
  /// and `null` when this run sets the very first record for the board size.
  final Duration? delta;

  const RecordOutcome({
    required this.previousBest,
    required this.bestTime,
    required this.isNewRecord,
    required this.delta,
  });

  bool get isFirstRecord => isNewRecord && previousBest == null;

  factory RecordOutcome.evaluate({
    required Duration elapsed,
    required Duration? previousBest,
  }) {
    if (previousBest == null) {
      return RecordOutcome(
        previousBest: null,
        bestTime: elapsed,
        isNewRecord: true,
        delta: null,
      );
    }

    if (elapsed < previousBest) {
      return RecordOutcome(
        previousBest: previousBest,
        bestTime: elapsed,
        isNewRecord: true,
        delta: elapsed - previousBest,
      );
    }

    return RecordOutcome(
      previousBest: previousBest,
      bestTime: previousBest,
      isNewRecord: false,
      delta: elapsed - previousBest,
    );
  }
}
