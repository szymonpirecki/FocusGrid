/// Result of comparing a completed Echo accuracy against the stored personal best.
final class EchoRecordOutcome {
  final int? previousBestAccuracy;
  final int bestAccuracy;
  final bool isNewRecord;

  /// Percentage-point difference between the current run and the reference
  /// record. Positive when an existing record was beaten, non-positive
  /// otherwise, and `null` when setting the very first record for `(N, rounds)`.
  final int? delta;

  const EchoRecordOutcome({
    required this.previousBestAccuracy,
    required this.bestAccuracy,
    required this.isNewRecord,
    required this.delta,
  });

  bool get isFirstRecord => isNewRecord && previousBestAccuracy == null;

  factory EchoRecordOutcome.evaluate({
    required int accuracyPercent,
    required int? previousBestAccuracy,
  }) {
    if (previousBestAccuracy == null) {
      return EchoRecordOutcome(
        previousBestAccuracy: null,
        bestAccuracy: accuracyPercent,
        isNewRecord: true,
        delta: null,
      );
    }

    if (accuracyPercent > previousBestAccuracy) {
      return EchoRecordOutcome(
        previousBestAccuracy: previousBestAccuracy,
        bestAccuracy: accuracyPercent,
        isNewRecord: true,
        delta: accuracyPercent - previousBestAccuracy,
      );
    }

    return EchoRecordOutcome(
      previousBestAccuracy: previousBestAccuracy,
      bestAccuracy: previousBestAccuracy,
      isNewRecord: false,
      delta: accuracyPercent - previousBestAccuracy,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is EchoRecordOutcome &&
        other.previousBestAccuracy == previousBestAccuracy &&
        other.bestAccuracy == bestAccuracy &&
        other.isNewRecord == isNewRecord &&
        other.delta == delta;
  }

  @override
  int get hashCode =>
      Object.hash(previousBestAccuracy, bestAccuracy, isNewRecord, delta);

  @override
  String toString() {
    return 'EchoRecordOutcome(previousBestAccuracy: $previousBestAccuracy, '
        'bestAccuracy: $bestAccuracy, isNewRecord: $isNewRecord, '
        'delta: $delta)';
  }
}
