import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/core/feedback/feedback_settings.dart';
import 'package:focus_grid/core/feedback/game_feedback_controller.dart';
import 'package:focus_grid/core/feedback/sound_effect.dart';
import 'package:focus_grid/core/theme/app_theme.dart';
import 'package:focus_grid/features/game/domain/echo_config.dart';
import 'package:focus_grid/features/game/domain/echo_result.dart';
import 'package:focus_grid/features/game/domain/echo_sequence_generator.dart';
import 'package:focus_grid/features/game/presentation/echo_play_screen.dart';
import 'package:focus_grid/features/game/presentation/game_mode_presentation.dart';
import 'package:focus_grid/features/stats/domain/echo_record_outcome.dart';
import 'package:focus_grid/features/stats/domain/echo_stats_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../../stats/in_memory_echo_stats_repository.dart';

final class _FailingEchoStatsRepository implements EchoStatsRepository {
  @override
  Future<int?> getBestAccuracy({required int nLevel, required int rounds}) =>
      Future.error(StateError('storage error'));

  @override
  Future<EchoRecordOutcome> recordResult(EchoResult result) =>
      Future.error(StateError('storage error'));
}

final class _RecordingSoundPlayer implements SoundPlayer {
  final List<String> events = <String>[];

  @override
  void unlock() {}

  @override
  Future<void> playTap(SoundPack pack) async {
    events.add('tap:${pack.id}');
  }

  @override
  Future<void> playNewBest(SoundPack pack) async {
    events.add('newBest:${pack.id}');
  }

  @override
  Future<void> dispose() async {}
}

final class _RecordingHaptics implements HapticPerformer {
  final List<HapticCue> cues = <HapticCue>[];

  @override
  Future<void> perform(HapticCue cue) async {
    cues.add(cue);
  }

  @override
  void startSustainedVibration(Duration duration) {}

  @override
  void stopSustainedVibration() {}
}

void main() {
  Widget wrapScreen(Widget child) {
    return MaterialApp(theme: AppTheme.dark(), home: child);
  }

  testWidgets(
    'EchoPlayScreen runs ready -> warmup -> active steps -> result dialog and saves record',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        // N = 2, rounds = 20 -> 22 steps total:
        // Warmup: [0, 1]
        // Step 2: 0 == pos[0](0) -> MATCH  (tap -> hit)
        // Step 3: 1 == pos[1](1) -> MATCH  (no tap -> miss)
        // Step 4: 2 != pos[2](0) -> NON    (tap -> falseAlarm)
        // Step 5: 3 != pos[3](1) -> NON    (no tap -> correctRejection)
        // Step 6: 2 == pos[4](2) -> MATCH  (tap -> hit)
        // Steps 7..21: non-matches (no tap -> 15 correctRejections)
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
        final repo = InMemoryEchoStatsRepository();
        final sound = _RecordingSoundPlayer();
        final haptics = _RecordingHaptics();
        final feedback = GameFeedbackController(
          soundPlayer: sound,
          hapticPerformer: haptics,
          initialSettings: const FeedbackSettings(
            soundEnabled: true,
            hapticsEnabled: true,
            soundPack: SoundPack.liquidPlop,
          ),
        );
        addTearDown(feedback.dispose);

        await tester.pumpWidget(
          wrapScreen(
            EchoPlayScreen(
              initialSequence: sequence,
              echoStatsRepository: repo,
              feedbackController: feedback,
              wallClock: () => DateTime.utc(2026, 12, 23),
            ),
          ),
        );
        await tester.pump();

        // Ready state checks: ECHO pad is already full yellow (#F6C324) at 96px height.
        expect(find.text('START'), findsOneWidget);
        expect(find.text('Tap anywhere'), findsOneWidget);
        expect(find.text('2 BACK'), findsOneWidget);
        expect(find.text('00 / 20'), findsOneWidget);
        expect(find.text('—'), findsOneWidget);
        expect(find.byIcon(Icons.refresh_rounded), findsNothing);
        expect(find.text('ECHO'), findsOneWidget);
        expect(find.bySemanticsLabel('Start Echo round'), findsOneWidget);
        expect(
          tester.getSize(find.byKey(const Key('echo_match_button'))).height,
          96.0,
        );
        final readyPadSurface = tester.widget<AnimatedContainer>(
          find.byKey(const Key('echo_pad_surface')),
        );
        expect(
          (readyPadSurface.decoration! as BoxDecoration).color,
          GameModePresentation.echo.accentColor,
        );

        // Start after ready tap buffer
        await tester.pump(EchoPlayScreen.readyTapBuffer);
        await tester.tap(find.byKey(const Key('echo_ready_tap_overlay')));
        await tester.pump();

        // Step 0 (warmup): cell 0 lit in #F6C324, button shows WATCH · 1/2
        expect(find.text('WATCH · 1/2'), findsOneWidget);
        expect(find.bySemanticsLabel('Watch step 1 of 2'), findsOneWidget);
        expect(
          tester.getSize(find.byKey(const Key('echo_match_button'))).height,
          96.0,
        );
        expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
        // Tapping during warmup is ignored and does not trigger false alarm.
        await tester.tap(find.byKey(const Key('echo_match_button')));
        await tester.pump();
        expect(find.text('WATCH · 1/2'), findsOneWidget);
        final litCell0 = tester.widget<AnimatedContainer>(
          find.byKey(const Key('echo_cell_0')),
        );
        expect(
          (litCell0.decoration! as BoxDecoration).color,
          GameModePresentation.echo.accentColor,
        );

        // After 650 ms stimulusDuration, cell 0 dims back to card color (#1E1E1E)
        await tester.pump(EchoConfig.defaultStimulusDuration);
        final dimmedCell0 = tester.widget<AnimatedContainer>(
          find.byKey(const Key('echo_cell_0')),
        );
        expect(
          (dimmedCell0.decoration! as BoxDecoration).color,
          FocusGridPalette.dark.card,
        );

        // Finish warmup step 0 and warmup step 1
        await tester.pump(EchoConfig.defaultInterStimulusDuration);
        expect(find.text('WATCH · 2/2'), findsOneWidget);
        await tester.pump(config.stepDuration);

        // Step 2 (evaluated #1, match): ECHO pad & step timer bar are active
        expect(find.text('ECHO'), findsOneWidget);
        expect(find.bySemanticsLabel('Echo'), findsOneWidget);
        expect(find.byKey(const Key('echo_step_window_bar')), findsOneWidget);
        await tester.tap(find.byKey(const Key('echo_match_button')));
        await tester.pump();
        expect(find.text('✓  ECHO'), findsOneWidget);
        final hitSurface = tester.widget<AnimatedContainer>(
          find.byKey(const Key('echo_pad_surface')),
        );
        expect(
          (hitSurface.decoration! as BoxDecoration).color,
          const Color(0xFF34D399),
        );
        expect(sound.events, contains('tap:liquid_plop'));
        await tester.pump(config.stepDuration);
        expect(find.text('01 / 20'), findsOneWidget);
        // Hit state resets cleanly on next step.
        expect(find.text('ECHO'), findsOneWidget);

        // Step 3 (evaluated #2, match -> no tap -> miss)
        await tester.pump(config.stepDuration);
        expect(find.text('02 / 20'), findsOneWidget);
        expect(find.byKey(const Key('echo_missed_cue')), findsOneWidget);

        // Step 4 (evaluated #3, non-match -> tap -> falseAlarm)
        await tester.tap(find.byKey(const Key('echo_match_button')));
        await tester.pump();
        expect(find.text('✕  WRONG'), findsOneWidget);
        final wrongSurface = tester.widget<AnimatedContainer>(
          find.byKey(const Key('echo_pad_surface')),
        );
        expect(
          (wrongSurface.decoration! as BoxDecoration).color,
          FocusGridPalette.dark.error,
        );
        await tester.pump(config.stepDuration);
        expect(find.text('03 / 20'), findsOneWidget);
        // FalseAlarm state resets cleanly on next step.
        expect(find.text('ECHO'), findsOneWidget);

        // Step 5 (evaluated #4, non-match -> correctRejection)
        await tester.pump(config.stepDuration);

        // Step 6 (evaluated #5, match -> hit)
        await tester.tap(find.byKey(const Key('echo_match_button')));
        await tester.pump();
        await tester.pump(config.stepDuration);

        // Steps 7..21 (remaining 15 non-match steps)
        for (var i = 0; i < 15; i++) {
          await tester.pump(config.stepDuration);
        }
        await tester.pumpAndSettle();

        // Result dialog: 2 hits / (2 + 1 miss + 1 falseAlarm) = 50%
        expect(
          tester
              .widget<Text>(find.byKey(const Key('echo_result_accuracy')))
              .data,
          '50%',
        );
        expect(
          tester.widget<Text>(find.byKey(const Key('echo_hud_best'))).data,
          '50%',
        );
        expect(find.text('NEW BEST!'), findsOneWidget);
        expect(find.text('Hits: 2/3 · False taps: 1'), findsOneWidget);
        expect(find.text('Play again (2 back)'), findsOneWidget);
        expect(sound.events, contains('newBest:liquid_plop'));
        expect(await repo.getBestAccuracy(nLevel: 2, rounds: 20), 50);

        // Switching to 3 back from result modal resets to 00 / 20
        await tester.tap(find.text('3 back'));
        await tester.pumpAndSettle();
        expect(find.text('3 BACK'), findsOneWidget);
        expect(find.text('00 / 20'), findsOneWidget);
        expect(find.text('START'), findsOneWidget);

        // Clear readyBufferTimer before test teardown
        await tester.pump(EchoPlayScreen.readyTapBuffer);
      } finally {
        semantics.dispose();
      }
    },
  );

  testWidgets(
    'cancels all active timers cleanly when navigating back mid-run',
    (tester) async {
      final config = EchoConfig(nLevel: 2);
      final sequence = EchoSequence(
        config: config,
        positions: const [
          0,
          1,
          0,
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
          6,
          7,
          8,
          0,
          1,
          2,
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            EchoPlayScreen(initialSequence: sequence),
                      ),
                    );
                  },
                  child: const Text('Open Echo'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Echo'));
      await tester.pumpAndSettle();

      await tester.pump(EchoPlayScreen.readyTapBuffer);
      await tester.tap(find.byKey(const Key('echo_ready_tap_overlay')));
      await tester.pump();

      // Advance halfway through warmup step, then tap Back.
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Open Echo'), findsOneWidget);

      // Pumping well past stepDuration must not throw or leave pending timers.
      await tester.pump(const Duration(seconds: 5));
    },
  );

  testWidgets('restarting mid-run resets cleanly to ready state', (
    tester,
  ) async {
    final config = EchoConfig(nLevel: 2);
    final sequence = EchoSequence(
      config: config,
      positions: const [
        0,
        1,
        0,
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
        6,
        7,
        8,
        0,
        1,
        2,
      ],
    );

    await tester.pumpWidget(
      wrapScreen(EchoPlayScreen(initialSequence: sequence)),
    );
    await tester.pump(EchoPlayScreen.readyTapBuffer);
    await tester.tap(find.byKey(const Key('echo_ready_tap_overlay')));
    await tester.pump(config.stepDuration);

    // Tap Restart
    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pump();

    expect(find.text('START'), findsOneWidget);
    expect(find.text('00 / 20'), findsOneWidget);
    await tester.pump(EchoPlayScreen.readyTapBuffer);
  });

  testWidgets(
    'ignores tap before readyTapBuffer, supports Space key, ignores second Echo tap, and survives storage error',
    (tester) async {
      // N = 2, rounds = 20 -> 22 steps:
      // Warmup: [0, 1]
      // Step 2: 0 (match)
      // Steps 3..21: non-matches
      final config = EchoConfig(nLevel: 2);
      final sequence = EchoSequence(
        config: config,
        positions: const [
          0,
          1,
          0,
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
          6,
          7,
          8,
          0,
          1,
          2,
        ],
      );

      await tester.pumpWidget(
        wrapScreen(
          EchoPlayScreen(
            initialSequence: sequence,
            echoStatsRepository: _FailingEchoStatsRepository(),
          ),
        ),
      );
      await tester.pump();

      // Immediate tap before readyTapBuffer is ignored.
      await tester.tap(find.byKey(const Key('echo_ready_tap_overlay')));
      await tester.pump();
      expect(find.text('START'), findsOneWidget);

      // After buffer, Space starts the round.
      await tester.pump(EchoPlayScreen.readyTapBuffer);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(find.text('WATCH · 1/2'), findsOneWidget);

      // Advance past 2 warmup steps into step 2 (match).
      await tester.pump(config.stepDuration);
      await tester.pump(config.stepDuration);
      expect(find.text('ECHO'), findsOneWidget);

      // Space submits Echo; second tap in the same step is ignored.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      await tester.pump();
      expect(find.text('✓  ECHO'), findsOneWidget);
      await tester.tap(find.byKey(const Key('echo_match_button')));
      await tester.pump();

      // Complete all remaining steps.
      for (var i = 2; i < sequence.length; i++) {
        await tester.pump(config.stepDuration);
      }
      await tester.pumpAndSettle();

      // Result dialog still displays cleanly despite storage throwing.
      expect(
        tester.widget<Text>(find.byKey(const Key('echo_result_accuracy'))).data,
        '100%',
      );
      expect(find.text('Hits: 1/1 · False taps: 0'), findsOneWidget);
      expect(find.byKey(const Key('echo_new_best_badge')), findsNothing);
    },
  );

  testWidgets(
    'tapping ECHO pad on START screen starts the round without click-through and fits 375x667',
    (tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final config = EchoConfig(nLevel: 2);
      final sequence = EchoSequence(
        config: config,
        positions: const [
          0,
          1,
          0,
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
          6,
          7,
          8,
          0,
          1,
          2,
        ],
      );

      await tester.pumpWidget(
        wrapScreen(EchoPlayScreen(initialSequence: sequence)),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      final padBottom = tester
          .getBottomLeft(find.byKey(const Key('echo_match_button')))
          .dy;
      expect(padBottom, lessThanOrEqualTo(667 - 16));

      await tester.pump(EchoPlayScreen.readyTapBuffer);
      await tester.tap(find.byKey(const Key('echo_match_button')));
      await tester.pump();

      // Round starts cleanly into warmup step 1 with no false alarm or click-through.
      expect(find.text('START'), findsNothing);
      expect(find.text('WATCH · 1/2'), findsOneWidget);
      expect(find.text('✕  WRONG'), findsNothing);
    },
  );

  testWidgets(
    'registers ECHO hit immediately on pointer down even when finger slides off pad before lifting',
    (tester) async {
      final config = EchoConfig(nLevel: 2);
      final sequence = EchoSequence(
        config: config,
        positions: const [
          0,
          1,
          0,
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
          6,
          7,
          8,
          0,
          1,
          2,
        ],
      );

      await tester.pumpWidget(
        wrapScreen(EchoPlayScreen(initialSequence: sequence)),
      );
      await tester.pump(EchoPlayScreen.readyTapBuffer);
      await tester.tap(find.byKey(const Key('echo_match_button')));
      await tester.pump();

      // Advance past 2 warmup steps into step 2 (match).
      await tester.pump(config.stepDuration);
      await tester.pump(config.stepDuration);
      expect(find.text('ECHO'), findsOneWidget);

      // Start touch on pad, slide finger far outside, then lift.
      final padCenter = tester.getCenter(
        find.byKey(const Key('echo_match_button')),
      );
      final gesture = await tester.startGesture(padCenter);
      await tester.pump();
      expect(find.text('✓  ECHO'), findsOneWidget);

      await gesture.moveBy(const Offset(0, -160));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      expect(find.text('✓  ECHO'), findsOneWidget);
    },
  );
}
