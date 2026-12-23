import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/echo_config.dart';
import 'package:focus_grid/features/game/domain/echo_sequence_generator.dart';

void main() {
  group('EchoConfig', () {
    test('uses expected defaults and timing constants', () {
      final config = EchoConfig();

      expect(EchoConfig.gridSide, 3);
      expect(EchoConfig.cellCount, 9);
      expect(config.nLevel, 2);
      expect(config.rounds, 20);
      expect(config.totalSteps, 22);
      expect(config.stimulusDuration, const Duration(milliseconds: 650));
      expect(config.interStimulusDuration, const Duration(milliseconds: 1350));
      expect(config.stepDuration, const Duration(milliseconds: 2000));
      expect(config.targetMatchCount, 7);
    });

    test('computes expected targetMatchCount for all supported rounds', () {
      const expectedMatches = <int, int>{10: 3, 15: 5, 20: 7};

      for (final entry in expectedMatches.entries) {
        final config = EchoConfig(rounds: entry.key);
        expect(config.targetMatchCount, entry.value);
      }
    });

    test('rejects invalid nLevel, rounds, or durations', () {
      expect(() => EchoConfig(nLevel: 1), throwsArgumentError);
      expect(() => EchoConfig(nLevel: 5), throwsArgumentError);
      expect(() => EchoConfig(rounds: 12), throwsArgumentError);
      expect(() => EchoConfig(rounds: 30), throwsArgumentError);
      expect(
        () => EchoConfig(stimulusDuration: Duration.zero),
        throwsArgumentError,
      );
      expect(
        () =>
            EchoConfig(interStimulusDuration: const Duration(milliseconds: -1)),
        throwsArgumentError,
      );
    });
  });

  group('EchoSequenceGenerator', () {
    test('produces identical sequences for the same Random seed', () {
      final config = EchoConfig(nLevel: 2, rounds: 20);
      final first = EchoSequenceGenerator.generate(
        config: config,
        random: Random(1337),
      );
      final second = EchoSequenceGenerator.generate(
        config: config,
        random: Random(1337),
      );
      final third = EchoSequenceGenerator.generate(
        config: config,
        random: Random(42),
      );

      expect(first.positions, equals(second.positions));
      expect(first.positions, isNot(equals(third.positions)));
    });

    for (final nLevel in EchoConfig.supportedLevels) {
      for (final rounds in EchoConfig.supportedRounds) {
        test(
          'generates valid sequence for $nLevel-Back with $rounds rounds',
          () {
            final config = EchoConfig(nLevel: nLevel, rounds: rounds);
            final sequence = EchoSequenceGenerator.generate(
              config: config,
              random: Random(nLevel * 100 + rounds),
            );

            expect(sequence.length, nLevel + rounds);
            expect(
              sequence.positions.every(
                (cell) => cell >= 0 && cell < EchoConfig.cellCount,
              ),
              isTrue,
            );

            // Warmup steps are never classified as matches.
            for (var i = 0; i < nLevel; i++) {
              expect(sequence.isMatchAt(i), isFalse);
            }

            var matches = 0;
            var nonMatches = 0;
            for (var i = nLevel; i < sequence.length; i++) {
              final equalToNBack =
                  sequence.positions[i] == sequence.positions[i - nLevel];
              expect(sequence.isMatchAt(i), equalToNBack);
              if (equalToNBack) {
                matches++;
              } else {
                nonMatches++;
              }
            }

            expect(matches, config.targetMatchCount);
            expect(sequence.matchCount, config.targetMatchCount);
            expect(nonMatches, rounds - config.targetMatchCount);
          },
        );
      }
    }

    test('exposes unmodifiable positions list', () {
      final sequence = EchoSequenceGenerator.generate(
        config: EchoConfig(nLevel: 2, rounds: 10),
        random: Random(7),
      );

      expect(() => sequence.positions[0] = 0, throwsUnsupportedError);
    });

    test('validates EchoSequence length, cell range, and isMatchAt bounds', () {
      final config = EchoConfig(nLevel: 2, rounds: 10);

      expect(
        () => EchoSequence(config: config, positions: const [0, 1, 2]),
        throwsArgumentError,
      );
      expect(
        () => EchoSequence(
          config: config,
          positions: const [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 0, 1],
        ),
        throwsRangeError,
      );
      expect(
        () => EchoSequence(
          config: config,
          positions: const [-1, 1, 2, 3, 4, 5, 6, 7, 8, 0, 1, 2],
        ),
        throwsRangeError,
      );

      final sequence = EchoSequenceGenerator.generate(
        config: config,
        random: Random(5),
      );
      expect(() => sequence.isMatchAt(-1), throwsRangeError);
      expect(() => sequence.isMatchAt(sequence.length), throwsRangeError);
    });
  });
}
