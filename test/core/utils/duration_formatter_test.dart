import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/core/utils/duration_formatter.dart';

void main() {
  test('formatElapsed formats durations as MM:SS.d', () {
    expect(formatElapsed(Duration.zero), '00:00.0');
    expect(
      formatElapsed(const Duration(seconds: 7, milliseconds: 450)),
      '00:07.4',
    );
    expect(
      formatElapsed(const Duration(minutes: 2, seconds: 5, milliseconds: 900)),
      '02:05.9',
    );
  });

  test('formatElapsed clamps negative durations to zero', () {
    expect(formatElapsed(const Duration(milliseconds: -500)), '00:00.0');
  });

  test('formatDeltaSeconds formats signed seconds with one decimal', () {
    expect(formatDeltaSeconds(const Duration(milliseconds: -600)), '-0.6 s');
    expect(formatDeltaSeconds(const Duration(milliseconds: 400)), '+0.4 s');
  });

  test('formatAveragePace formats seconds per cell with two decimals', () {
    expect(formatAveragePace(const Duration(seconds: 8), 16), '0.50 s');
    expect(
      formatAveragePace(const Duration(seconds: 2, milliseconds: 900), 9),
      '0.32 s',
    );
  });
}
