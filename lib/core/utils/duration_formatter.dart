/// Normalizes a [Duration] to the nearest hundredth of a second (centisecond),
/// clamping negative durations to [Duration.zero].
///
/// Using this single normalized value for displayed time, record deltas, and
/// average pace keeps all numbers on the result modal mathematically consistent.
Duration normalizeToCentiseconds(Duration duration) {
  final safeDuration = duration.isNegative ? Duration.zero : duration;
  final centiseconds = (safeDuration.inMilliseconds / 10).round();
  return Duration(milliseconds: centiseconds * 10);
}

/// Formats a [Duration] into a fixed-width stopwatch string (`MM:SS:CC`).
String formatElapsed(Duration duration) {
  final normalized = normalizeToCentiseconds(duration);
  final totalCentiseconds = normalized.inMilliseconds ~/ 10;
  final centiseconds = totalCentiseconds % 100;
  final totalSeconds = totalCentiseconds ~/ 100;
  final seconds = totalSeconds % 60;
  final minutes = totalSeconds ~/ 60;

  final minutesStr = minutes.toString().padLeft(2, '0');
  final secondsStr = seconds.toString().padLeft(2, '0');
  final centisecondsStr = centiseconds.toString().padLeft(2, '0');
  return '$minutesStr:$secondsStr:$centisecondsStr';
}

/// Formats a signed time difference, using two decimal places (`-0.60 s`,
/// `+42.50 s`) below 60 seconds and minutes + seconds (`+4m 50s`) at or above
/// 60 seconds.
String formatDeltaSeconds(Duration delta) {
  final absCentiseconds = (delta.abs().inMilliseconds / 10).round();
  final sign = (delta.isNegative && absCentiseconds > 0) ? '-' : '+';
  if (absCentiseconds >= 6000) {
    return _formatMinutesDelta(sign, absCentiseconds);
  }
  final absSeconds = absCentiseconds / 100.0;
  return '$sign${absSeconds.toStringAsFixed(2)} s';
}

/// Formats a compact signed time difference for tight stat badges
/// (`+0.84s`, `+42.50s`, `+4m 50s`).
String formatCompactDelta(Duration delta) {
  final absCentiseconds = (delta.abs().inMilliseconds / 10).round();
  final sign = (delta.isNegative && absCentiseconds > 0) ? '-' : '+';
  if (absCentiseconds >= 6000) {
    return _formatMinutesDelta(sign, absCentiseconds);
  }
  final absSeconds = absCentiseconds / 100.0;
  return '$sign${absSeconds.toStringAsFixed(2)}s';
}

String _formatMinutesDelta(String sign, int absCentiseconds) {
  final totalSeconds = (absCentiseconds / 100).round();
  final minutes = totalSeconds ~/ 60;
  final remSeconds = totalSeconds % 60;
  final secondsStr = remSeconds.toString().padLeft(2, '0');
  return '$sign${minutes}m ${secondsStr}s';
}

/// Formats average pace per cell in seconds with two decimal places
/// (e.g. `0.54 s`), derived from the same centisecond-normalized duration
/// displayed as the final time.
String formatAveragePace(Duration elapsed, int cellCount) {
  if (cellCount <= 0) return '0.00 s';
  final normalized = normalizeToCentiseconds(elapsed);
  final avgSeconds = (normalized.inMilliseconds / 1000.0) / cellCount;
  return '${avgSeconds.toStringAsFixed(2)} s';
}
