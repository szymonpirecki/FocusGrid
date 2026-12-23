import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/echo_config.dart';
import 'package:focus_grid/features/game/domain/echo_result.dart';
import 'package:focus_grid/features/game/domain/echo_sequence_generator.dart';
import 'package:focus_grid/features/game/domain/echo_session.dart';

void main() {
  group('EchoSession', () {
    test('ignores Match taps during warmup steps without penalty', () {
      final config = EchoConfig(nLevel: 3);
      final sequence = EchoSequenceGenerator.generate(
        config: config,
        random: Random(11),
      );
      final session = EchoSession(sequence: sequence);

      for (var step = 0; step < config.nLevel; step++) {
        expect(session.currentStepIndex, step);
        expect(session.isWarmupStep, isTrue);
        expect(session.canSubmitMatch, isFalse);

        // Even if called repeatedly, warmup taps are ignored and never penalized.
        expect(session.submitMatch(), EchoTapOutcome.ignored);
        expect(session.submitMatch(), EchoTapOutcome.ignored);
        expect(session.advanceStep(), isNull);
      }

      expect(session.isWarmupStep, isFalse);
      expect(session.currentStepIndex, config.nLevel);
      expect(session.hits, 0);
      expect(session.misses, 0);
      expect(session.falseAlarms, 0);
      expect(session.correctRejections, 0);
      expect(session.evaluatedStepsCompleted, 0);
    });

    test(
      'classifies hit, miss, falseAlarm, and correctRejection accurately',
      () {
        // N = 2, rounds = 20 -> total 22 steps.
        // Warmup: [0, 1]
        // Evaluated indices 2..21:
        //  2: 0 == pos[0](0) -> MATCH  (tap -> hit)
        //  3: 1 == pos[1](1) -> MATCH  (no tap -> miss)
        //  4: 2 != pos[2](0) -> NON    (tap -> falseAlarm)
        //  5: 3 != pos[3](1) -> NON    (no tap -> correctRejection)
        //  6: 2 == pos[4](2) -> MATCH  (tap -> hit)
        //  7..21: non-matches (no tap -> 15 correctRejections)
        final config = EchoConfig(nLevel: 2);
        final sequence = EchoSequence(
          config: config,
          positions: const [
            0,
            1,
            0,
            1,
            2,
            3,
            2,
            4,
            5,
            6,
            7,
            8,
            0,
            1,
            2,
            3,
            4,
            5,
            6,
            7,
            8,
            0,
          ],
        );
        final completedAt = DateTime.utc(2026, 12, 23, 12, 0);
        final session = EchoSession(
          sequence: sequence,
          wallClock: () => completedAt,
        );

        // Skip 2 warmup steps.
        expect(session.advanceStep(), isNull);
        expect(session.advanceStep(), isNull);

        // Step 2: match + tap -> hit (counters commit only on advanceStep)
        expect(session.submitMatch(), EchoTapOutcome.hit);
        expect(session.hits, 0);
        expect(session.evaluatedStepsCompleted, 0);
        expect(session.advanceStep(), EchoStepOutcome.hit);
        expect(session.hits, 1);
        expect(session.evaluatedStepsCompleted, 1);

        // Step 3: match + no tap -> miss
        expect(session.advanceStep(), EchoStepOutcome.miss);

        // Step 4: non-match + tap -> falseAlarm (counters commit only on advanceStep)
        expect(session.submitMatch(), EchoTapOutcome.falseAlarm);
        expect(session.falseAlarms, 0);
        expect(session.evaluatedStepsCompleted, 2);
        expect(session.advanceStep(), EchoStepOutcome.falseAlarm);
        expect(session.falseAlarms, 1);
        expect(session.evaluatedStepsCompleted, 3);

        // Step 5: non-match + no tap -> correctRejection
        expect(session.advanceStep(), EchoStepOutcome.correctRejection);

        // Step 6: match + tap -> hit
        expect(session.submitMatch(), EchoTapOutcome.hit);
        expect(session.advanceStep(), EchoStepOutcome.hit);

        // Steps 7..11: non-match + no tap -> correctRejection
        for (var i = 7; i < sequence.length; i++) {
          expect(session.advanceStep(), EchoStepOutcome.correctRejection);
        }

        expect(session.isFinished, isTrue);
        expect(session.currentStepIndex, isNull);
        expect(session.currentPosition, isNull);
        expect(session.canSubmitMatch, isFalse);

        // Extra calls after finish are safely ignored.
        expect(session.submitMatch(), EchoTapOutcome.ignored);
        expect(session.advanceStep(), isNull);

        final result = session.result;
        expect(result, isNotNull);
        expect(result!.nLevel, 2);
        expect(result.rounds, 20);
        expect(result.hits, 2);
        expect(result.misses, 1);
        expect(result.falseAlarms, 1);
        expect(result.correctRejections, 16);
        expect(result.totalTargets, 3);
        // 2 / (2 + 1 + 1) = 50%
        expect(result.accuracyPercent, 50);
        expect(result.completedAt, completedAt);
      },
    );

    test('ignores duplicate taps within the same evaluated step', () {
      // N = 2, rounds = 20 -> total 22 steps.
      // Steps 0..1: [4, 1] (warmup)
      // Step 2: 4 (match)
      // Step 3: 5 (non-match)
      final config = EchoConfig(nLevel: 2);
      final sequence = EchoSequence(
        config: config,
        positions: const [
          4,
          1,
          4,
          5,
          6,
          7,
          8,
          0,
          1,
          2,
          3,
          4,
          5,
          6,
          7,
          8,
          0,
          1,
          2,
          3,
          4,
          5,
        ],
      );
      final session = EchoSession(sequence: sequence);

      session.advanceStep(); // warmup 0
      session.advanceStep(); // warmup 1

      // Duplicate tap on a matching step counts only once as a hit.
      expect(session.submitMatch(), EchoTapOutcome.hit);
      expect(session.hasSubmittedInCurrentStep, isTrue);
      expect(session.canSubmitMatch, isFalse);
      expect(session.submitMatch(), EchoTapOutcome.ignored);
      expect(session.hits, 0);
      expect(session.evaluatedStepsCompleted, 0);
      expect(session.advanceStep(), EchoStepOutcome.hit);
      expect(session.hits, 1);
      expect(session.evaluatedStepsCompleted, 1);

      // Duplicate tap on a non-matching step counts only once as a falseAlarm.
      expect(session.submitMatch(), EchoTapOutcome.falseAlarm);
      expect(session.submitMatch(), EchoTapOutcome.ignored);
      expect(session.falseAlarms, 0);
      expect(session.advanceStep(), EchoStepOutcome.falseAlarm);
      expect(session.falseAlarms, 1);
      expect(session.evaluatedStepsCompleted, 2);
    });

    test('EchoSession.create builds a deterministic session from config', () {
      final completedAt = DateTime.utc(2026, 12, 23, 18, 30);
      final session = EchoSession.create(
        config: EchoConfig(nLevel: 2),
        random: Random(123),
        wallClock: () => completedAt,
      );

      expect(session.config, EchoConfig(nLevel: 2));
      expect(session.sequence.length, 22);
      while (!session.isFinished) {
        session.advanceStep();
      }
      expect(session.result!.completedAt, completedAt);
    });

    test(
      'EchoResult.accuracyPercent defaults to 100 when denominator is 0',
      () {
        final result = EchoResult(
          nLevel: 1,
          rounds: 10,
          hits: 0,
          misses: 0,
          falseAlarms: 0,
          correctRejections: 10,
          completedAt: DateTime.utc(2026, 12, 23),
        );

        expect(result.totalTargets, 0);
        expect(result.accuracyPercent, 100);
      },
    );

    test('scores 100% on a perfect run and 0% when never tapping', () {
      final config = EchoConfig(nLevel: 2, rounds: 20);
      final sequence = EchoSequenceGenerator.generate(
        config: config,
        random: Random(99),
      );

      // Perfect run
      final perfect = EchoSession(sequence: sequence);
      while (!perfect.isFinished) {
        final step = perfect.currentStepIndex!;
        if (sequence.isMatchAt(step)) {
          expect(perfect.submitMatch(), EchoTapOutcome.hit);
        }
        perfect.advanceStep();
      }
      expect(perfect.result!.accuracyPercent, 100);
      expect(perfect.result!.hits, config.targetMatchCount);
      expect(perfect.result!.misses, 0);
      expect(perfect.result!.falseAlarms, 0);
      expect(
        perfect.result!.correctRejections,
        config.rounds - config.targetMatchCount,
      );

      // Passive run (never taps Match)
      final passive = EchoSession(sequence: sequence);
      while (!passive.isFinished) {
        passive.advanceStep();
      }
      expect(passive.result!.accuracyPercent, 0);
      expect(passive.result!.hits, 0);
      expect(passive.result!.misses, config.targetMatchCount);
      expect(passive.result!.falseAlarms, 0);
      expect(
        passive.result!.correctRejections,
        config.rounds - config.targetMatchCount,
      );
    });
  });
}
