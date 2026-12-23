import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/core/feedback/game_feedback_controller.dart';
import 'package:focus_grid/core/feedback/sound_effect.dart';
import 'package:focus_grid/core/theme/app_theme.dart';
import 'package:focus_grid/features/game/domain/board.dart';
import 'package:focus_grid/features/game/domain/game_mode.dart';
import 'package:focus_grid/features/game/domain/game_result.dart';
import 'package:focus_grid/features/game/domain/grid_tile_item.dart';
import 'package:focus_grid/features/game/presentation/game_mode_presentation.dart';
import 'package:focus_grid/features/game/presentation/play_screen.dart';
import 'package:focus_grid/features/game/presentation/widgets/board_grid.dart';
import 'package:focus_grid/features/stats/domain/best_times_repository.dart';
import 'package:focus_grid/features/stats/domain/record_outcome.dart';
import 'package:material_ui/material_ui.dart';

import '../../stats/in_memory_best_times_repository.dart';

final class _ThrowingBestTimesRepository implements BestTimesRepository {
  @override
  Future<Duration?> getBestTime(
    int boardSide, {
    GameMode mode = GameMode.schulte,
  }) => Future.error(StateError('storage unavailable'));

  @override
  Future<RecordOutcome> recordResult(GameResult result) =>
      Future.error(StateError('storage unavailable'));
}

final class _SpySoundPlayer implements SoundPlayer {
  final List<String> played = [];

  @override
  void unlock() {}

  @override
  Future<void> playTap(SoundPack pack) async {
    played.add('tap');
  }

  @override
  Future<void> playNewBest(SoundPack pack) async {
    played.add('newBest');
  }

  @override
  Future<void> dispose() async {}
}

final class _SpyHapticPerformer implements HapticPerformer {
  final List<HapticCue> performed = [];
  final List<Duration> sustainedStarted = [];
  int sustainedStopped = 0;

  @override
  Future<void> perform(HapticCue cue) async {
    performed.add(cue);
  }

  @override
  void startSustainedVibration(Duration duration) {
    sustainedStarted.add(duration);
  }

  @override
  void stopSustainedVibration() {
    sustainedStopped++;
  }
}

Finder _cellText(String text) {
  return find.descendant(of: find.byType(BoardGrid), matching: find.text(text));
}

Future<void> _startFromReady(WidgetTester tester) async {
  await tester.pump(PlayScreen.readyTapBuffer);
  await tester.tap(find.byKey(const Key('ready_tap_overlay')));
  await tester.pump();
  await tester.pump(PlayScreen.clickThroughGuard);
}

void main() {
  testWidgets(
    'starts in ready state, delays timer until reveal, locks on wrong tap, and switches size into ready state',
    (tester) async {
      var elapsed = Duration.zero;
      final board = Board.fromValues(side: 2, values: [3, 1, 4, 2]);

      await tester.pumpWidget(
        MaterialApp(
          home: PlayScreen(
            boardSide: 2,
            initialBoard: board,
            elapsedClock: () => elapsed,
          ),
        ),
      );

      // In ready state: placeholder board is blurred, HUD already shows NEXT [1],
      // and reset button is hidden.
      expect(find.text('FocusGrid'), findsOneWidget);
      expect(find.text('START'), findsOneWidget);
      expect(find.text('NEXT'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
        '1',
      );
      expect(find.text('BEST'), findsNothing);
      expect(find.byIcon(Icons.refresh_rounded), findsNothing);
      expect(_cellText('1'), findsNothing);

      // Immediate double-tap before 150ms buffer is ignored.
      await tester.tap(find.byKey(const Key('ready_tap_overlay')));
      await tester.pump();
      expect(find.text('START'), findsOneWidget);

      // Time spent waiting in ready state must NOT count toward game duration.
      elapsed += const Duration(seconds: 10);

      await _startFromReady(tester);
      expect(find.text('START'), findsNothing);
      expect(find.text('NEXT'), findsOneWidget);
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
        '1',
      );
      expect(_cellText('1'), findsOneWidget);

      ImageFiltered findBoardBlur() =>
          tester.widget<ImageFiltered>(find.byType(ImageFiltered));

      expect(findBoardBlur().enabled, isFalse);

      // Tap wrong number (2 instead of 1) -> board blurs while top bar stays sharp.
      await tester.tap(_cellText('2'));
      await tester.pump();
      expect(findBoardBlur().enabled, isTrue);
      expect(find.text('NEXT'), findsOneWidget);

      // Advance 1s -> lockout clears.
      elapsed += const Duration(seconds: 1);
      await tester.pump(const Duration(seconds: 1));
      expect(findBoardBlur().enabled, isFalse);

      // Complete 1 -> 2 -> 3 -> 4 in 4.0s total (10s ready wait excluded).
      elapsed += const Duration(seconds: 3);
      for (final n in ['1', '2', '3', '4']) {
        await tester.tap(_cellText(n));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('00:04:00'), findsOneWidget);
      expect(find.text('SPEED'), findsOneWidget);
      expect(find.text('1.00 s/click'), findsOneWidget);
      expect(find.text('Play again (2×2)'), findsOneWidget);
      expect(find.text('Main menu'), findsOneWidget);

      // Tapping another board size enters ready state for that size.
      await tester.tap(find.text('4×4'));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsNothing);
      expect(find.text('NEXT'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
        '1',
      );
      expect(find.text('START'), findsOneWidget);
      expect(_cellText('16'), findsNothing);

      await tester.pump(PlayScreen.readyTapBuffer);
    },
  );

  testWidgets('clickThroughGuard ignores cell taps immediately after reveal', (
    tester,
  ) async {
    const elapsed = Duration.zero;
    final board = Board.fromValues(side: 2, values: [1, 2, 3, 4]);

    await tester.pumpWidget(
      MaterialApp(
        home: PlayScreen(
          boardSide: 2,
          initialBoard: board,
          elapsedClock: () => elapsed,
        ),
      ),
    );

    await tester.pump(PlayScreen.readyTapBuffer);
    await tester.tap(find.byKey(const Key('ready_tap_overlay')));
    await tester.pump();

    // Immediately tapping cell 1 during the 110ms guard must be ignored.
    await tester.tap(_cellText('1'), warnIfMissed: false);
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
      '1',
    );

    // After the guard expires, tapping cell 1 registers normally.
    await tester.pump(PlayScreen.clickThroughGuard);
    await tester.tap(_cellText('1'));
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
      '2',
    );
  });

  testWidgets('Space key starts the round from ready state', (tester) async {
    const elapsed = Duration.zero;
    final board = Board.fromValues(side: 2, values: [1, 2, 3, 4]);

    await tester.pumpWidget(
      MaterialApp(
        home: PlayScreen(
          boardSide: 2,
          initialBoard: board,
          elapsedClock: () => elapsed,
        ),
      ),
    );

    await tester.pump(PlayScreen.readyTapBuffer);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    await tester.pump(PlayScreen.clickThroughGuard);

    expect(find.text('START'), findsNothing);
    expect(find.text('NEXT'), findsOneWidget);
  });

  testWidgets('refresh button returns to ready state', (tester) async {
    const elapsed = Duration.zero;
    final board = Board.fromValues(side: 2, values: [3, 1, 4, 2]);

    await tester.pumpWidget(
      MaterialApp(
        home: PlayScreen(
          boardSide: 2,
          initialBoard: board,
          elapsedClock: () => elapsed,
        ),
      ),
    );

    await _startFromReady(tester);
    await tester.tap(_cellText('1'));
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
      '2',
    );

    await tester.tap(find.byIcon(Icons.refresh_rounded));
    await tester.pump();

    expect(find.text('START'), findsOneWidget);
    expect(find.text('NEXT'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
      '1',
    );
    expect(find.byIcon(Icons.refresh_rounded), findsNothing);

    await tester.pump(PlayScreen.readyTapBuffer);
  });

  testWidgets(
    'shows new record badge, non-record delta, and tied-record text with average pace',
    (tester) async {
      var elapsed = Duration.zero;
      final repo = InMemoryBestTimesRepository({2: const Duration(seconds: 5)});

      await tester.pumpWidget(
        MaterialApp(
          home: PlayScreen(
            boardSide: 2,
            initialBoard: Board.fromValues(side: 2, values: [1, 2, 3, 4]),
            elapsedClock: () => elapsed,
            bestTimesRepository: repo,
          ),
        ),
      );

      await _startFromReady(tester);

      elapsed += const Duration(seconds: 4, milliseconds: 400);
      for (final n in ['1', '2', '3', '4']) {
        await tester.tap(_cellText(n));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(find.text('NEW BEST! (-0.60 s)'), findsOneWidget);
      expect(find.text('SPEED'), findsOneWidget);
      expect(find.text('1.10 s/click'), findsOneWidget);
      expect(
        await repo.getBestTime(2),
        const Duration(seconds: 4, milliseconds: 400),
      );

      // Play again and finish slower -> shows 2-column BEST (+0.40s) | SPEED bar.
      await tester.tap(find.text('Play again (2×2)'));
      await tester.pumpAndSettle();
      expect(find.text('START'), findsOneWidget);

      await _startFromReady(tester);
      elapsed += const Duration(seconds: 4, milliseconds: 800);
      for (final n in ['1', '2', '3', '4']) {
        await tester.tap(_cellText(n));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: find.byType(Dialog), matching: find.text('BEST')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('00:04:40'),
        ),
        findsOneWidget,
      );
      expect(find.text('+0.40s'), findsOneWidget);
      expect(find.text('SPEED'), findsOneWidget);
      expect(find.text('1.20 s/click'), findsOneWidget);

      // Play again and match the normalized record (4404ms -> 4.40s) -> +0.
      await tester.tap(find.text('Play again (2×2)'));
      await tester.pumpAndSettle();
      await _startFromReady(tester);
      elapsed += const Duration(seconds: 4, milliseconds: 404);
      for (final n in ['1', '2', '3', '4']) {
        await tester.tap(_cellText(n));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(find.text('+0'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('00:04:40'),
        ),
        findsNWidgets(2),
      );
    },
  );

  testWidgets(
    'ready screen fits 375x667 and starts when tapping outside grid',
    (tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(home: PlayScreen(boardSide: 4)),
      );

      expect(find.text('START'), findsOneWidget);
      expect(find.text('Tap anywhere'), findsOneWidget);

      final hintBottom = tester.getBottomLeft(find.text('Tap anywhere')).dy;
      final gridBottom = tester.getBottomLeft(find.byType(BoardGrid)).dy;
      expect(hintBottom, greaterThan(gridBottom));
      expect(hintBottom, lessThan(667));

      // Tap in the open area near the bottom (outside the grid).
      await tester.pump(PlayScreen.readyTapBuffer);
      await tester.tapAt(const Offset(40, 620));
      await tester.pump();
      await tester.pump(PlayScreen.clickThroughGuard);

      expect(find.text('START'), findsNothing);
      expect(find.text('Tap anywhere'), findsNothing);
      expect(find.text('NEXT'), findsOneWidget);
    },
  );

  testWidgets(
    'retries lockout unlock when Timer fires slightly ahead of monotonic clock',
    (tester) async {
      var elapsed = Duration.zero;
      final board = Board.fromValues(side: 2, values: [3, 1, 4, 2]);

      await tester.pumpWidget(
        MaterialApp(
          home: PlayScreen(
            boardSide: 2,
            initialBoard: board,
            elapsedClock: () => elapsed,
          ),
        ),
      );

      await _startFromReady(tester);

      ImageFiltered findBoardBlur() =>
          tester.widget<ImageFiltered>(find.byType(ImageFiltered));

      // Trigger lockout with wrong tap.
      await tester.tap(_cellText('2'));
      await tester.pump();
      expect(findBoardBlur().enabled, isTrue);

      // Simulate Timer firing 20ms ahead of the monotonic clock.
      elapsed += const Duration(milliseconds: 980);
      await tester.pump(const Duration(seconds: 1));
      expect(findBoardBlur().enabled, isTrue);

      // Once the monotonic clock catches up, the scheduled retry clears blur.
      elapsed += const Duration(milliseconds: 20);
      await tester.pump(const Duration(milliseconds: 20));
      expect(findBoardBlur().enabled, isFalse);
    },
  );

  testWidgets(
    'still shows result dialog when bestTimesRepository throws on save',
    (tester) async {
      var elapsed = Duration.zero;
      final board = Board.fromValues(side: 2, values: [1, 2, 3, 4]);

      await tester.pumpWidget(
        MaterialApp(
          home: PlayScreen(
            boardSide: 2,
            initialBoard: board,
            elapsedClock: () => elapsed,
            bestTimesRepository: _ThrowingBestTimesRepository(),
          ),
        ),
      );

      await _startFromReady(tester);

      elapsed += const Duration(seconds: 3, milliseconds: 200);
      for (final n in ['1', '2', '3', '4']) {
        await tester.tap(_cellText(n));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.text('00:03:20'), findsOneWidget);
      expect(find.text('NEW BEST!'), findsNothing);
    },
  );

  testWidgets(
    'HUD displays stored record in two lines and 0->100% progress bar without numeric counters',
    (tester) async {
      var elapsed = Duration.zero;
      final repo = InMemoryBestTimesRepository({
        2: const Duration(seconds: 5, milliseconds: 400),
      });
      final board = Board.fromValues(side: 2, values: [1, 2, 3, 4]);

      await tester.pumpWidget(
        MaterialApp(
          home: PlayScreen(
            boardSide: 2,
            initialBoard: board,
            elapsedClock: () => elapsed,
            bestTimesRepository: repo,
          ),
        ),
      );
      await tester.pump();

      double progressFill() => tester
          .widget<AnimatedFractionallySizedBox>(
            find.descendant(
              of: find.byKey(const Key('hud_progress_bar')),
              matching: find.byType(AnimatedFractionallySizedBox),
            ),
          )
          .widthFactor!;

      expect(find.text('FocusGrid'), findsOneWidget);
      expect(find.text('BEST'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('hud_record_text'))).data,
        '00:05:40',
      );
      expect(find.text('2×2 · 0/4'), findsNothing);
      expect(progressFill(), 0.0);

      await _startFromReady(tester);
      expect(find.text('NEXT'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
        '1',
      );

      await tester.tap(_cellText('1'));
      await tester.pump();
      expect(progressFill(), 0.25);

      await tester.tap(_cellText('2'));
      await tester.pump();
      expect(progressFill(), 0.5);

      elapsed += const Duration(seconds: 4);
      await tester.tap(_cellText('3'));
      await tester.pump();
      await tester.tap(_cellText('4'));
      await tester.pump();

      expect(progressFill(), 1.0);
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    '6x6 board and enlarged HUD card fit cleanly on 375x667 without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = InMemoryBestTimesRepository({
        6: const Duration(seconds: 42, milliseconds: 300),
      });

      await tester.pumpWidget(
        MaterialApp(home: PlayScreen(boardSide: 6, bestTimesRepository: repo)),
      );
      await tester.pump();
      await _startFromReady(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('BEST'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('hud_record_text'))).data,
        '00:42:30',
      );

      final gridRect = tester.getRect(find.byType(BoardGrid));
      expect(gridRect.top, greaterThan(0));
      expect(gridRect.bottom, lessThan(667));
      expect(gridRect.width, closeTo(gridRect.height, 1.0));
    },
  );

  testWidgets(
    'PlayScreen triggers Whisper Linear cues, skips extra finish sound on non-record, and plays newBest on record',
    (tester) async {
      var elapsed = Duration.zero;
      final spySound = _SpySoundPlayer();
      final feedback = GameFeedbackController(soundPlayer: spySound);
      addTearDown(feedback.dispose);

      // Existing 2s record so the first run (4s) is NOT a new best.
      final repo = InMemoryBestTimesRepository({2: const Duration(seconds: 2)});
      final board = Board.fromValues(side: 2, values: [1, 2, 3, 4]);

      await tester.pumpWidget(
        MaterialApp(
          home: PlayScreen(
            boardSide: 2,
            initialBoard: board,
            elapsedClock: () => elapsed,
            bestTimesRepository: repo,
            feedbackController: feedback,
          ),
        ),
      );

      await _startFromReady(tester);
      // Start does not play sound (sound only on correct tiles and new best).
      expect(spySound.played, isEmpty);

      // Wrong tap triggers vibration only (no error sound).
      await tester.tap(_cellText('2'));
      await tester.pump();
      expect(spySound.played, isEmpty);

      elapsed += const Duration(seconds: 1);
      await tester.pump(const Duration(seconds: 1));

      // Mute sound via top-bar toggle -> hit produces no sound.
      await tester.tap(find.byKey(const Key('play_sound_toggle')));
      await tester.pump();
      await tester.tap(_cellText('1'));
      await tester.pump();
      expect(spySound.played, isEmpty);

      // Unmute sound (plays preview tap) and finish slower than 2s record ->
      // only correct tile taps play, NO extra finish/newBest sound.
      await tester.tap(find.byKey(const Key('play_sound_toggle')));
      await tester.pump();
      elapsed += const Duration(seconds: 3);
      for (final n in ['2', '3', '4']) {
        await tester.tap(_cellText(n));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(spySound.played, [
        'tap', // preview on unmute
        'tap', // 2
        'tap', // 3
        'tap', // 4 (final tile, no extra finish sound)
      ]);

      // Beat the 2s record on the next round -> plays taps + newBest arpeggio!
      spySound.played.clear();
      await tester.tap(find.text('Play again (2×2)'));
      await tester.pumpAndSettle();
      await _startFromReady(tester);
      elapsed += const Duration(seconds: 1);
      for (final n in ['1', '2', '3', '4']) {
        await tester.tap(_cellText(n));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(spySound.played, [
        'tap', // 1
        'tap', // 2
        'tap', // 3
        'tap', // 4
        'newBest', // warm arpeggio on new best
      ]);
    },
  );

  testWidgets(
    'lockout fires periodic haptic pulses and stops cleanly on unlock, restart, and dispose',
    (tester) async {
      var elapsed = Duration.zero;
      final spyHaptics = _SpyHapticPerformer();
      final feedback = GameFeedbackController(hapticPerformer: spyHaptics);
      addTearDown(feedback.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: PlayScreen(
            boardSide: 2,
            initialBoard: Board.fromValues(side: 2, values: [3, 1, 4, 2]),
            elapsedClock: () => elapsed,
            feedbackController: feedback,
          ),
        ),
      );

      await _startFromReady(tester);
      spyHaptics.performed.clear();

      // Trigger lockout -> initial heavy impact + sustained start + periodic pulses.
      await tester.tap(_cellText('2'));
      await tester.pump();
      expect(spyHaptics.sustainedStarted, [const Duration(seconds: 1)]);
      expect(spyHaptics.performed, [HapticCue.heavy]);

      elapsed += const Duration(milliseconds: 270);
      await tester.pump(const Duration(milliseconds: 270));
      expect(spyHaptics.performed.length, greaterThanOrEqualTo(4));

      // Lockout expires -> sustained stop called and no further pulses fire.
      elapsed += const Duration(milliseconds: 730);
      await tester.pump(const Duration(milliseconds: 730));
      final stoppedAfterUnlock = spyHaptics.sustainedStopped;
      final pulsesAfterUnlock = spyHaptics.performed.length;
      expect(stoppedAfterUnlock, greaterThanOrEqualTo(1));

      await tester.pump(const Duration(milliseconds: 300));
      expect(spyHaptics.performed.length, pulsesAfterUnlock);

      // Trigger lockout again, then interrupt via restart -> stops immediately.
      await tester.tap(_cellText('2'));
      await tester.pump();
      final stopsBeforeRestart = spyHaptics.sustainedStopped;
      await tester.tap(find.byIcon(Icons.refresh_rounded));
      await tester.pump();
      expect(spyHaptics.sustainedStopped, greaterThan(stopsBeforeRestart));

      final pulsesAfterRestart = spyHaptics.performed.length;
      await tester.pump(const Duration(milliseconds: 300));
      expect(spyHaptics.performed.length, pulsesAfterRestart);

      // Disposing during active lockout cancels timer and stops sustained vibration.
      await _startFromReady(tester);
      await tester.tap(_cellText('2'));
      await tester.pump();
      final stopsBeforeDispose = spyHaptics.sustainedStopped;
      await tester.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      expect(spyHaptics.sustainedStopped, greaterThan(stopsBeforeDispose));
    },
  );

  testWidgets(
    'completes full 3x3 Switch round with static Min Up · Max Down HUD reminder, series validation, and separate record',
    (tester) async {
      var elapsed = Duration.zero;
      final spySound = _SpySoundPlayer();
      final feedback = GameFeedbackController(soundPlayer: spySound);
      addTearDown(feedback.dispose);

      // Existing Schulte record must NOT affect Switch mode.
      final repo = InMemoryBestTimesRepository({3: const Duration(seconds: 3)});
      final sequence = Board.generateSequence(
        side: 3,
        mode: GameMode.switchGrid,
      );
      final board = Board.fromTiles(
        side: 3,
        mode: GameMode.switchGrid,
        tiles: sequence.reversed.toList(),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: PlayScreen(
            boardSide: 3,
            mode: GameMode.switchGrid,
            initialBoard: board,
            elapsedClock: () => elapsed,
            bestTimesRepository: repo,
            feedbackController: feedback,
          ),
        ),
      );
      await tester.pump();

      // Switch has no record yet even though Schulte 3x3 has a 3s record.
      expect(find.text('BEST'), findsNothing);

      ImageFiltered findBoardBlur() =>
          tester.widget<ImageFiltered>(find.byType(ImageFiltered));

      final switchAccent = GameModePresentation.switchGrid.accentColor;

      // Ready state hides NEXT/target badge and shows static Min Up · Max Down reminder.
      expect(find.text('NEXT'), findsNothing);
      expect(find.byKey(const Key('target_number_badge')), findsNothing);
      expect(find.byKey(const Key('target_number_value')), findsNothing);
      expect(
        find.text('Min Up · Max Down', findRichText: true),
        findsOneWidget,
      );
      final reminderWidget = tester.widget<Text>(
        find.byKey(const Key('switch_hud_reminder')),
      );
      final reminderSpans = (reminderWidget.textSpan! as TextSpan).children!
          .cast<TextSpan>();
      expect(reminderSpans[0].text, 'Min Up');
      expect(reminderSpans[0].style?.color, switchAccent);
      expect(reminderSpans[1].text, ' · Max Down');
      expect(reminderWidget.style?.color, FocusGridPalette.dark.ink);

      await _startFromReady(tester);

      // During gameplay HUD still hides NEXT/badge and keeps the static reminder.
      expect(find.text('NEXT'), findsNothing);
      expect(find.byKey(const Key('target_number_badge')), findsNothing);
      expect(
        find.text('Min Up · Max Down', findRichText: true),
        findsOneWidget,
      );

      // Verify tile text colors: blue (#569CD6) for primary, white (#FFFFFF) for secondary.
      final primaryOneText = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('board_cell_0')),
          matching: find.byType(Text),
        ),
      );
      final whiteFourText = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('board_cell_1')),
          matching: find.byType(Text),
        ),
      );
      expect(primaryOneText.style?.color, switchAccent);
      expect(whiteFourText.style?.color, FocusGridPalette.dark.ink);

      // Step 0: 1(primary), Step 1: 4(white).
      await tester.tap(find.byKey(const Key('board_cell_0')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('board_cell_1')));
      await tester.pump();

      // Found Switch tiles preserve dimmed series tint and stay distinct from each other.
      final foundPrimaryText = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('board_cell_0')),
          matching: find.byType(Text),
        ),
      );
      final foundSecondaryText = tester.widget<Text>(
        find.descendant(
          of: find.byKey(const Key('board_cell_1')),
          matching: find.byType(Text),
        ),
      );
      expect(
        foundPrimaryText.style?.color,
        switchAccent.withValues(alpha: 0.48),
      );
      expect(
        foundSecondaryText.style?.color,
        FocusGridPalette.dark.ink.withValues(alpha: 0.25),
      );
      expect(
        foundPrimaryText.style?.color,
        isNot(equals(foundSecondaryText.style?.color)),
      );

      // Tapping white 2 (stepIndex 5) when target is primary 2 (stepIndex 2) -> miss!
      expect(sequence[5].value, 2);
      expect(sequence[5].series, TileSeries.secondary);
      await tester.tap(find.byKey(const Key('board_cell_5')));
      await tester.pump();
      expect(findBoardBlur().enabled, isTrue);

      elapsed += const Duration(seconds: 1);
      await tester.pump(const Duration(seconds: 1));
      expect(findBoardBlur().enabled, isFalse);

      // Finish remaining steps: 2(P), 3(W), 3(P), 2(W), 4(P), 1(W), 5(P).
      elapsed += const Duration(seconds: 8);
      for (var step = 2; step < sequence.length; step++) {
        await tester.tap(find.byKey(Key('board_cell_$step')));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      // Result dialog shows 00:09:00, NEW BEST!, 1.00 s/click.
      expect(find.byType(Dialog), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('00:09:00'),
        ),
        findsOneWidget,
      );
      expect(find.text('NEW BEST!'), findsOneWidget);
      expect(find.text('1.00 s/click'), findsOneWidget);

      // Verify Switch record stored separately from Schulte 3x3 record.
      expect(
        await repo.getBestTime(3, mode: GameMode.switchGrid),
        const Duration(seconds: 9),
      );
      expect(
        await repo.getBestTime(3, mode: GameMode.schulte),
        const Duration(seconds: 3),
      );

      // Sound cues: 9 hits + 1 newBest, silence on the earlier miss.
      expect(spySound.played, [...List.filled(9, 'tap'), 'newBest']);
    },
  );

  testWidgets(
    'Switch 6x6 PlayScreen with stored BEST record fits cleanly on 375x667 without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = InMemoryBestTimesRepository(null, {
        (GameMode.switchGrid, 6): const Duration(
          seconds: 42,
          milliseconds: 300,
        ),
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: PlayScreen(
            boardSide: 6,
            mode: GameMode.switchGrid,
            bestTimesRepository: repo,
          ),
        ),
      );
      await tester.pump();
      await _startFromReady(tester);

      expect(tester.takeException(), isNull);
      expect(
        find.text('Min Up · Max Down', findRichText: true),
        findsOneWidget,
      );
      expect(find.text('BEST'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('hud_record_text'))).data,
        '00:42:30',
      );
    },
  );

  testWidgets(
    'registers tile hit immediately on pointer down even when finger slides off before lifting, and ignores non-primary mouse buttons',
    (tester) async {
      const elapsed = Duration.zero;
      final board = Board.fromValues(side: 2, values: [1, 2, 3, 4]);

      await tester.pumpWidget(
        MaterialApp(
          home: PlayScreen(
            boardSide: 2,
            initialBoard: board,
            elapsedClock: () => elapsed,
          ),
        ),
      );

      await _startFromReady(tester);

      // Touch tile 1, slide far outside, and while still holding finger 1,
      // tap tile 2 with a second finger (multi-touch two-thumb play).
      final firstFinger = await tester.startGesture(
        tester.getCenter(_cellText('1')),
        pointer: 1,
      );
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
        '2',
      );

      await firstFinger.moveBy(const Offset(200, 200));
      final secondFinger = await tester.startGesture(
        tester.getCenter(_cellText('2')),
        pointer: 2,
      );
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
        '3',
      );

      await firstFinger.up();
      await secondFinger.up();
      await tester.pump();

      // Secondary mouse click on tile 3 must be ignored.
      final rightClick = await tester.startGesture(
        tester.getCenter(_cellText('3')),
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await rightClick.up();
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
        '3',
      );

      // Primary mouse click on tile 3 registers immediately.
      final leftClick = await tester.startGesture(
        tester.getCenter(_cellText('3')),
        kind: PointerDeviceKind.mouse,
        buttons: kPrimaryButton,
      );
      await leftClick.up();
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
        '4',
      );
    },
  );

  testWidgets(
    'completes full 3x3 Ghost round: vanishes 2–5 after tapping 1, ignores empty cells, reveals without blur on miss, and computes speed by K',
    (tester) async {
      var elapsed = Duration.zero;
      final repo = InMemoryBestTimesRepository({3: const Duration(seconds: 3)});
      final sequence = Board.generateSequence(side: 3, mode: GameMode.ghost);
      final board = Board.fromCells(
        side: 3,
        mode: GameMode.ghost,
        cells: [
          sequence[0],
          null,
          sequence[1],
          null,
          sequence[2],
          null,
          sequence[3],
          null,
          sequence[4],
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: PlayScreen(
            boardSide: 3,
            mode: GameMode.ghost,
            initialBoard: board,
            elapsedClock: () => elapsed,
            bestTimesRepository: repo,
          ),
        ),
      );
      await tester.pump();

      // Ghost has no record yet even though Schulte 3x3 has a 3s record.
      expect(find.text('BEST'), findsNothing);
      expect(find.text('NEXT'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
        '1',
      );

      final ghostAccent = GameModePresentation.ghost.accentColor;
      final badgeBox = tester.widget<DecoratedBox>(
        find.byKey(const Key('target_number_badge')),
      );
      expect((badgeBox.decoration as BoxDecoration).color, ghostAccent);

      await _startFromReady(tester);

      // Before tapping 1: all 5 numbers are visible and 4 empty cells exist.
      for (var n = 1; n <= 5; n++) {
        expect(_cellText('$n'), findsOneWidget);
      }
      expect(find.byKey(const Key('board_empty_cell_1')), findsOneWidget);
      expect(find.byKey(const Key('board_empty_cell_3')), findsOneWidget);
      expect(find.byKey(const Key('board_empty_cell_5')), findsOneWidget);
      expect(find.byKey(const Key('board_empty_cell_7')), findsOneWidget);

      double progressFill() {
        final bar = tester.widget<AnimatedFractionallySizedBox>(
          find.descendant(
            of: find.byKey(const Key('hud_progress_bar')),
            matching: find.byType(AnimatedFractionallySizedBox),
          ),
        );
        return bar.widthFactor!;
      }

      // Tap 1 -> numbers 2..5 vanish immediately, progress becomes 1/5 = 0.2.
      await tester.tap(find.byKey(const Key('board_cell_0')));
      await tester.pump();

      expect(progressFill(), closeTo(0.2, 0.001));
      expect(
        tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
        '2',
      );
      expect(_cellText('1'), findsOneWidget);
      for (var n = 2; n <= 5; n++) {
        expect(_cellText('$n'), findsNothing);
      }

      // Tapping an empty cell is ignored and does not trigger lockout or reveal.
      await tester.tap(find.byKey(const Key('board_empty_cell_1')));
      await tester.pump();
      for (var n = 2; n <= 5; n++) {
        expect(_cellText('$n'), findsNothing);
      }

      // Wrong tap on hidden tile 4 -> 1s lockout WITHOUT blur, reveals 2..5 for 0.5s.
      await tester.tap(find.byKey(const Key('board_cell_3')));
      await tester.pump();

      final blurDuringLockout = tester.widget<ImageFiltered>(
        find.byType(ImageFiltered),
      );
      expect(blurDuringLockout.enabled, isFalse);
      for (var n = 2; n <= 5; n++) {
        expect(_cellText('$n'), findsOneWidget);
      }

      // After 0.5s reveal expires, unfound numbers 2..5 hide again while lockout continues.
      elapsed += const Duration(milliseconds: 500);
      await tester.pump(const Duration(milliseconds: 500));
      for (var n = 2; n <= 5; n++) {
        expect(_cellText('$n'), findsNothing);
      }

      // Tapping tile 2 during remaining 0.5s of lockout is ignored.
      await tester.tap(
        find.byKey(const Key('board_cell_1')),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
        '2',
      );

      // After the remaining 0.5s (1s total), lockout clears and taps register again.
      elapsed += const Duration(milliseconds: 500);
      await tester.pump(const Duration(milliseconds: 500));

      // Complete 2, 3, 4, 5 at total elapsed = 5.00s -> speed = 1.00 s/click (5s / 5).
      await tester.tap(find.byKey(const Key('board_cell_1')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('board_cell_2')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('board_cell_3')));
      await tester.pump();
      elapsed += const Duration(seconds: 4);
      await tester.tap(find.byKey(const Key('board_cell_4')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(Dialog),
          matching: find.text('00:05:00'),
        ),
        findsOneWidget,
      );
      expect(find.text('NEW BEST!'), findsOneWidget);
      expect(find.text('1.00 s/click'), findsOneWidget);
      expect(
        await repo.getBestTime(3, mode: GameMode.ghost),
        const Duration(seconds: 5),
      );
      expect(
        await repo.getBestTime(3, mode: GameMode.schulte),
        const Duration(seconds: 3),
      );
    },
  );

  testWidgets(
    'result modal shows only the remaining 2 supported sizes for Switch 4x4 (6x6 and 8x8)',
    (tester) async {
      var elapsed = Duration.zero;
      final board = Board.fromTiles(
        side: 4,
        mode: GameMode.switchGrid,
        tiles: Board.generateSequence(side: 4, mode: GameMode.switchGrid),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: PlayScreen(
            boardSide: 4,
            mode: GameMode.switchGrid,
            initialBoard: board,
            elapsedClock: () => elapsed,
          ),
        ),
      );

      await tester.pump(PlayScreen.readyTapBuffer);
      await tester.tap(find.byKey(const Key('ready_tap_overlay')));
      await tester.pump(PlayScreen.clickThroughGuard);

      elapsed += const Duration(seconds: 8);
      for (var i = 0; i < board.targetCount; i++) {
        await tester.tap(find.byKey(Key('board_cell_$i')));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(find.text('Play again (4×4)'), findsOneWidget);
      expect(find.text('6×6'), findsOneWidget);
      expect(find.text('8×8'), findsOneWidget);
      expect(find.text('3×3'), findsNothing);
      expect(find.text('5×5'), findsNothing);
    },
  );

  testWidgets(
    'Switch 8x8 PlayScreen renders 64 tiles cleanly on 375x667 without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final board = Board.fromTiles(
        side: 8,
        mode: GameMode.switchGrid,
        tiles: Board.generateSequence(side: 8, mode: GameMode.switchGrid),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark(),
          home: PlayScreen(
            boardSide: 8,
            mode: GameMode.switchGrid,
            initialBoard: board,
            bestTimesRepository: InMemoryBestTimesRepository(const {}, {
              (GameMode.switchGrid, 8): const Duration(seconds: 54),
            }),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.pump(PlayScreen.readyTapBuffer);
      await tester.tap(find.byKey(const Key('ready_tap_overlay')));
      await tester.pump(PlayScreen.clickThroughGuard);

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('board_cell_0')), findsOneWidget);
      expect(find.byKey(const Key('board_cell_63')), findsOneWidget);
      // Blue 1 and white 1 both exist; blue 32 and white 32 both exist.
      expect(find.text('32'), findsNWidgets(2));
      expect(find.text('1'), findsNWidgets(2));
    },
  );
}
