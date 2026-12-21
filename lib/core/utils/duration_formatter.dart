/// Formats a [Duration] into a fixed-width stopwatch string (MM:SS.d).
///
/// Negative durations are clamped to [Duration.zero].
String formatElapsed(Duration duration) {
  final safeDuration = duration.isNegative ? Duration.zero : duration;
  final totalDeciseconds = safeDuration.inMilliseconds ~/ 100;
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
  final absSeconds = delta.abs().inMilliseconds / 1000.0;
  return '$sign${absSeconds.toStringAsFixed(1)} s';
}

/// Formats average pace per cell in seconds with two decimal places
/// (e.g. `0.52 s`).
String formatAveragePace(Duration elapsed, int cellCount) {
  final safeDuration = elapsed.isNegative ? Duration.zero : elapsed;
  if (cellCount <= 0) return '0.00 s';
  final avgSeconds = (safeDuration.inMilliseconds / 1000.0) / cellCount;
  return '${avgSeconds.toStringAsFixed(2)} s';
}
