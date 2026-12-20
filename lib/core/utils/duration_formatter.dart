/// Formats a [Duration] into a fixed-width stopwatch string (MM:SS.d).
String formatElapsed(Duration duration) {
  final totalDeciseconds = duration.inMilliseconds ~/ 100;
  final deciseconds = totalDeciseconds % 10;
  final totalSeconds = totalDeciseconds ~/ 10;
  final seconds = totalSeconds % 60;
  final minutes = totalSeconds ~/ 60;

  final minutesStr = minutes.toString().padLeft(2, '0');
  final secondsStr = seconds.toString().padLeft(2, '0');
  return '$minutesStr:$secondsStr.$deciseconds';
}
