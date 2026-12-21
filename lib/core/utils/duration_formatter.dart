/// Normalizes a [Duration] to the nearest tenth of a second (decisecond),
/// clamping negative durations to [Duration.zero].
///
/// Using this single normalized value for displayed time, record deltas, and
/// average pace keeps all numbers on the result modal mathematically consistent.
Duration normalizeToDeciseconds(Duration duration) {
  final safeDuration = duration.isNegative ? Duration.zero : duration;
  final deciseconds = (safeDuration.inMilliseconds / 100).round();
  return Duration(milliseconds: deciseconds * 100);
}

/// Formats a [Duration] into a fixed-width stopwatch string (MM:SS.d).
String formatElapsed(Duration duration) {
  final normalized = normalizeToDeciseconds(duration);
  final totalDeciseconds = normalized.inMilliseconds ~/ 100;
  final deciseconds = totalDeciseconds % 10;
  final totalSeconds = totalDeciseconds ~/ 10;
  final seconds = totalSeconds % 60;
  final minutes = totalSeconds ~/ 60;

  final minutesStr = minutes.toString().padLeft(2, '0');
  final secondsStr = seconds.toString().padLeft(2, '0');
  return '$minutesStr:$secondsStr.$deciseconds';
}

/// Formats a signed time difference in seconds with one decimal place
/// (e.g. `-0.6 s` or `+0.4 s`).
String formatDeltaSeconds(Duration delta) {
  final sign = delta.isNegative ? '-' : '+';
  final absDeciseconds = (delta.abs().inMilliseconds / 100).round();
  final absSeconds = absDeciseconds / 10.0;
  return '$sign${absSeconds.toStringAsFixed(1)} s';
}

/// Formats average pace per cell in seconds with two decimal places
/// (e.g. `0.54 s`), derived from the same decisecond-normalized duration
/// displayed as the final time.
String formatAveragePace(Duration elapsed, int cellCount) {
  if (cellCount <= 0) return '0.00 s';
  final normalized = normalizeToDeciseconds(elapsed);
  final avgSeconds = (normalized.inMilliseconds / 1000.0) / cellCount;
  return '${avgSeconds.toStringAsFixed(2)} s';
}
