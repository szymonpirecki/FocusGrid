import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/core/utils/duration_formatter.dart';

void main() {
  test(
    'formatElapsed formats durations rounded to nearest hundredth (MM:SS:CC)',
    () {
      expect(formatElapsed(Duration.zero), '00:00:00');
      expect(
        formatElapsed(const Duration(seconds: 3, milliseconds: 944)),
        '00:03:94',
      );
      expect(
        formatElapsed(const Duration(seconds: 3, milliseconds: 946)),
        '00:03:95',
      );
      expect(
        formatElapsed(
          const Duration(minutes: 1, seconds: 12, milliseconds: 50),
        ),
        '01:12:05',
      );
    },
  );

  test('formatElapsed clamps negative durations to zero', () {
    expect(formatElapsed(const Duration(milliseconds: -500)), '00:00:00');
  });

  test(
    'formatDeltaSeconds formats <60s with 2 decimals and >=60s in min/sec',
    () {
      expect(formatDeltaSeconds(const Duration(milliseconds: -600)), '-0.60 s');
      expect(formatDeltaSeconds(const Duration(milliseconds: 840)), '+0.84 s');
      expect(
        formatDeltaSeconds(const Duration(seconds: 59, milliseconds: 990)),
        '+59.99 s',
      );
      expect(
        formatDeltaSeconds(const Duration(seconds: 59, milliseconds: 996)),
        '+1m 00s',
      );
      expect(formatDeltaSeconds(const Duration(seconds: 60)), '+1m 00s');
      expect(formatDeltaSeconds(const Duration(seconds: 290)), '+4m 50s');
      expect(
        formatDeltaSeconds(const Duration(minutes: -1, seconds: -5)),
        '-1m 05s',
      );
      expect(formatDeltaSeconds(const Duration(milliseconds: -4)), '+0.00 s');
    },
  );

  test(
    'formatCompactDelta formats <60s with 2 decimals and >=60s in min/sec',
    () {
      expect(formatCompactDelta(const Duration(milliseconds: 840)), '+0.84s');
      expect(
        formatCompactDelta(const Duration(seconds: 42, milliseconds: 500)),
        '+42.50s',
      );
      expect(formatCompactDelta(const Duration(seconds: 60)), '+1m 00s');
      expect(formatCompactDelta(const Duration(seconds: 290)), '+4m 50s');
      expect(formatCompactDelta(const Duration(milliseconds: -4)), '+0.00s');
    },
  );

  test(
    'formatAveragePace stays mathematically consistent with formatElapsed',
    () {
      // 4944ms rounds to 4.94s -> 4.94 / 9 = 0.5488s -> 0.55 s.
      const raw = Duration(seconds: 4, milliseconds: 944);
      expect(formatElapsed(raw), '00:04:94');
      expect(formatAveragePace(raw, 9), '0.55 s');

      expect(formatAveragePace(const Duration(seconds: 8), 16), '0.50 s');
      expect(
        formatAveragePace(const Duration(seconds: 2, milliseconds: 900), 9),
        '0.32 s',
      );
    },
  );
}
