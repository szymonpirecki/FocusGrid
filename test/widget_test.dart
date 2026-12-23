import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/core/feedback/game_feedback_controller.dart';
import 'package:focus_grid/core/feedback/sound_effect.dart';
import 'package:focus_grid/core/theme/app_theme.dart';
import 'package:focus_grid/features/game/domain/game_mode.dart';
import 'package:focus_grid/features/game/domain/game_mode_repository.dart';
import 'package:focus_grid/features/game/domain/game_result.dart';
import 'package:focus_grid/features/game/presentation/echo_play_screen.dart';
import 'package:focus_grid/features/game/presentation/game_mode_presentation.dart';
import 'package:focus_grid/features/game/presentation/play_screen.dart';
import 'package:focus_grid/features/stats/domain/best_times_repository.dart';
import 'package:focus_grid/features/stats/domain/record_outcome.dart';
import 'package:focus_grid/main.dart';
import 'package:material_ui/material_ui.dart';

import 'features/stats/in_memory_best_times_repository.dart';
import 'features/stats/in_memory_echo_stats_repository.dart';

final class _FailingBestTimesRepository implements BestTimesRepository {
  @override
  Future<Duration?> getBestTime(
    int boardSide, {
    GameMode mode = GameMode.schulte,
  }) => Future.error(StateError('storage error'));

  @override
  Future<RecordOutcome> recordResult(GameResult result) =>
      Future.error(StateError('storage error'));
}

final class _InMemoryGameModeRepository implements GameModeRepository {
  GameMode _selectedMode;

  _InMemoryGameModeRepository([this._selectedMode = GameMode.schulte]);

  @override
  Future<GameMode> loadSelectedMode() async => _selectedMode;

  @override
  Future<void> saveSelectedMode(GameMode mode) async {
    _selectedMode = mode;
  }
}

final class _DelayedGameModeRepository implements GameModeRepository {
  final Completer<GameMode> loadCompleter = Completer<GameMode>();
  GameMode? lastSaved;

  @override
  Future<GameMode> loadSelectedMode() => loadCompleter.future;

  @override
  Future<void> saveSelectedMode(GameMode mode) async {
    lastSaved = mode;
  }
}

void main() {
  testWidgets(
    'HomeScreen shows stored best time and opens PlayScreen in ready state',
    (tester) async {
      final repo = InMemoryBestTimesRepository({
        5: const Duration(seconds: 8, milliseconds: 200),
      });

      final feedback = GameFeedbackController();
      addTearDown(feedback.dispose);

      await tester.pumpWidget(
        FocusGridApp(bestTimesRepository: repo, feedbackController: feedback),
      );
      await tester.pumpAndSettle();

      expect(find.text('FocusGrid'), findsOneWidget);
      expect(find.text('TAP COLOR'), findsOneWidget);
      expect(find.text('No record yet'), findsOneWidget);
      final emptyTrophyBox = tester.widget<AnimatedContainer>(
        find.byKey(const Key('best_time_trophy_box')),
      );
      expect(
        (emptyTrophyBox.decoration! as BoxDecoration).color,
        FocusGridPalette.dark.ground,
      );

      await tester.tap(find.text('5×5'));
      await tester.pumpAndSettle();
      expect(find.text('Best time: 00:08:20'), findsOneWidget);
      final filledTrophyBox = tester.widget<AnimatedContainer>(
        find.byKey(const Key('best_time_trophy_box')),
      );
      expect(
        (filledTrophyBox.decoration! as BoxDecoration).color,
        GameModePresentation.schulte.accentColor,
      );

      await tester.ensureVisible(find.text('Play'));
      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();

      // Enters ready state first without revealing board numbers or reset icon.
      expect(find.text('NEXT'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
        '1',
      );
      expect(find.text('BEST'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('hud_record_text'))).data,
        '00:08:20',
      );
      expect(find.text('START'), findsOneWidget);
      expect(find.byIcon(Icons.refresh_rounded), findsNothing);
      expect(find.text('25'), findsNothing);

      // After ready buffer, tapping reveals the board and reset button.
      await tester.pump(PlayScreen.readyTapBuffer);
      await tester.tap(find.byKey(const Key('ready_tap_overlay')));
      await tester.pump(PlayScreen.clickThroughGuard);

      expect(find.text('START'), findsNothing);
      expect(find.text('NEXT'), findsOneWidget);
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('target_number_value'))).data,
        '1',
      );
      expect(find.text('25'), findsOneWidget);
    },
  );

  testWidgets('HomeScreen fits cleanly on 375x667 phone without cutting CTA', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final repo = InMemoryBestTimesRepository();
    final feedback = GameFeedbackController();
    addTearDown(feedback.dispose);
    await tester.pumpWidget(
      FocusGridApp(
        bestTimesRepository: repo,
        feedbackController: feedback,
        modeSlotRandom: Random(7),
      ),
    );
    await tester.pumpAndSettle();

    for (final mode in GameMode.values) {
      await tester.tap(find.byKey(Key('game_mode_tile_${mode.storageId}')));
      await tester.pumpAndSettle();
      if (mode.isTimedRace) {
        expect(find.text('3×3'), findsNothing);
        for (final side in mode.supportedGridSizes) {
          await tester.tap(find.text('$side×$side'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      } else {
        for (final level in [2, 3, 4]) {
          await tester.tap(find.byKey(Key('echo_level_$level')));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }

      // Primary CTA stays fully visible above the bottom edge of a 667px screen.
      final ctaBottom = tester.getBottomLeft(find.text('Play')).dy;
      expect(ctaBottom, lessThan(667));
    }
  });

  testWidgets('HomeScreen degrades gracefully when storage throws', (
    tester,
  ) async {
    final feedback = GameFeedbackController();
    addTearDown(feedback.dispose);
    await tester.pumpWidget(
      FocusGridApp(
        bestTimesRepository: _FailingBestTimesRepository(),
        feedbackController: feedback,
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('No record yet'), findsOneWidget);
  });

  testWidgets('HomeScreen ignores rapid double-tap on Play', (tester) async {
    final repo = InMemoryBestTimesRepository();
    final feedback = GameFeedbackController();
    addTearDown(feedback.dispose);
    await tester.pumpWidget(
      FocusGridApp(bestTimesRepository: repo, feedbackController: feedback),
    );
    await tester.pumpAndSettle();

    final startButton = find.text('Play');
    await tester.tap(startButton);
    await tester.tap(startButton, warnIfMissed: false);
    await tester.pumpAndSettle();

    // Only a single PlayScreen should be pushed onto the navigation stack.
    expect(find.byType(PlayScreen), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(PlayScreen), findsNothing);
    expect(find.text('FocusGrid'), findsOneWidget);
  });

  testWidgets(
    'FocusGridApp enforces dark Plus Jakarta Sans theme even when platform is light',
    (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

      final feedback = GameFeedbackController();
      addTearDown(feedback.dispose);

      await tester.pumpWidget(
        FocusGridApp(
          bestTimesRepository: InMemoryBestTimesRepository(),
          feedbackController: feedback,
        ),
      );
      await tester.pumpAndSettle();

      final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(app.themeMode, ThemeMode.dark);

      final context = tester.element(find.text('FocusGrid'));
      expect(Theme.of(context).brightness, Brightness.dark);
      expect(
        Theme.of(context).textTheme.bodyMedium?.fontFamily,
        'Plus Jakarta Sans',
      );
      expect(FocusGridPalette.of(context).ground, const Color(0xFF111111));
    },
  );

  testWidgets(
    'Settings dialog toggles sound and haptics and syncs with PlayScreen mute button',
    (tester) async {
      final feedback = GameFeedbackController();
      addTearDown(feedback.dispose);

      await tester.pumpWidget(
        FocusGridApp(
          bestTimesRepository: InMemoryBestTimesRepository(),
          feedbackController: feedback,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('home_settings_button')));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(feedback.soundEnabled, isTrue);
      expect(feedback.hapticsEnabled, isTrue);
      expect(feedback.soundPack, SoundPack.liquidPlop);

      // Select another sound pack from the dropdown.
      await tester.tap(find.byKey(const Key('settings_sound_pack_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zen Stone').last);
      await tester.pumpAndSettle();
      expect(feedback.soundPack, SoundPack.zenStone);

      await tester.tap(find.byKey(const Key('settings_sound_switch')));
      await tester.tap(find.byKey(const Key('settings_haptics_switch')));
      await tester.pumpAndSettle();

      expect(feedback.soundEnabled, isFalse);
      expect(feedback.hapticsEnabled, isFalse);
      expect(
        tester
            .widget<DropdownButton<SoundPack>>(
              find.byKey(const Key('settings_sound_pack_dropdown')),
            )
            .onChanged,
        isNull,
      );

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Play'));
      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();

      // Quick mute button on PlayScreen reflects muted state and toggles it back on.
      expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
      await tester.tap(find.byKey(const Key('play_sound_toggle')));
      await tester.pump();
      expect(feedback.soundEnabled, isTrue);
      expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
    },
  );

  testWidgets('HomeScreen logo pictogram renders all 9 visible squares', (
    tester,
  ) async {
    final feedback = GameFeedbackController();
    addTearDown(feedback.dispose);

    await tester.pumpWidget(
      FocusGridApp(
        bestTimesRepository: InMemoryBestTimesRepository(),
        feedbackController: feedback,
      ),
    );
    await tester.pumpAndSettle();

    for (var i = 0; i < 9; i++) {
      final cellFinder = find.byKey(Key('pictogram_cell_$i'));
      expect(cellFinder, findsOneWidget);
      final size = tester.getSize(cellFinder);
      expect(size.width, greaterThan(8));
      expect(size.height, greaterThan(8));

      final box = tester.widget<DecoratedBox>(cellFinder);
      final decoration = box.decoration as BoxDecoration;
      expect(
        decoration.color,
        i == 2
            ? const Color(0xFFFFFFFF)
            : GameModePresentation.schulte.accentColor,
      );
    }
  });

  testWidgets(
    'HomeScreen resizes NxN mode grid with board size, switches game via tile tap without reshuffling, and persists mode',
    (tester) async {
      final repo = InMemoryBestTimesRepository(
        {4: const Duration(seconds: 7, milliseconds: 500)},
        {
          (GameMode.switchGrid, 4): const Duration(
            seconds: 11,
            milliseconds: 200,
          ),
        },
      );
      final modeRepo = _InMemoryGameModeRepository();
      final feedback = GameFeedbackController();
      addTearDown(feedback.dispose);

      await tester.pumpWidget(
        FocusGridApp(
          bestTimesRepository: repo,
          gameModeRepository: modeRepo,
          feedbackController: feedback,
          modeSlotRandom: Random(42),
        ),
      );
      await tester.pumpAndSettle();

      Color bannerColor() {
        final box = tester.widget<AnimatedContainer>(
          find.byKey(const Key('home_header_banner')),
        );
        return (box.decoration! as BoxDecoration).color!;
      }

      int modeGridCellCount() {
        final grid = tester.widget<GridView>(
          find.byKey(const Key('home_mode_grid')),
        );
        return (grid.childrenDelegate as SliverChildBuilderDelegate)
            .childCount!;
      }

      // Default 4x4 grid has 16 cells and Schulte exposes exactly 4x4, 5x5, 6x6.
      expect(modeGridCellCount(), 16);
      expect(find.text('4×4'), findsOneWidget);
      expect(find.text('5×5'), findsOneWidget);
      expect(find.text('6×6'), findsOneWidget);
      expect(find.text('3×3'), findsNothing);
      expect(find.text('8×8'), findsNothing);

      // Switching board size resizes the mini mode grid accordingly.
      await tester.tap(find.text('6×6'));
      await tester.pumpAndSettle();
      expect(modeGridCellCount(), 36);

      await tester.tap(find.text('4×4'));
      await tester.pumpAndSettle();
      expect(modeGridCellCount(), 16);

      expect(bannerColor(), GameModePresentation.schulte.accentColor);
      expect(find.text('Schulte Table · Visual Training'), findsOneWidget);
      expect(find.text('Min Up', findRichText: true), findsOneWidget);
      expect(find.text('Tap 1\u2060–\u206016 in order.'), findsOneWidget);
      expect(find.text('Best time: 00:07:50'), findsOneWidget);

      // Tap Switch tile -> position must stay fixed (no reshuffle on mode tap
      // when 4x4 is shared) and the hero title vertical position must not jump.
      final schulteTitleTop = tester
          .getTopLeft(find.byKey(const Key('home_mode_title')))
          .dy;
      final switchTileFinder = find.byKey(
        const Key('game_mode_tile_switch_grid'),
      );
      final switchCenterBefore = tester.getCenter(switchTileFinder);

      await tester.tap(switchTileFinder);
      await tester.pumpAndSettle();

      expect(tester.getCenter(switchTileFinder), switchCenterBefore);
      expect(
        tester.getTopLeft(find.byKey(const Key('home_mode_title'))).dy,
        schulteTitleTop,
      );
      expect(await modeRepo.loadSelectedMode(), GameMode.switchGrid);
      expect(bannerColor(), GameModePresentation.switchGrid.accentColor);
      expect(find.text('4×4'), findsOneWidget);
      expect(find.text('6×6'), findsOneWidget);
      expect(find.text('5×5'), findsNothing);
      expect(find.text('8×8'), findsNothing);

      // Logo pictogram updates its 8 colored squares while keeping top-right white.
      for (var i = 0; i < 9; i++) {
        final box = tester.widget<DecoratedBox>(
          find.byKey(Key('pictogram_cell_$i')),
        );
        final decoration = box.decoration as BoxDecoration;
        expect(
          decoration.color,
          i == 2
              ? const Color(0xFFFFFFFF)
              : GameModePresentation.switchGrid.accentColor,
        );
      }

      expect(find.text('Switch · Cognitive Flexibility'), findsOneWidget);
      expect(
        find.text('Min Up · Max Down', findRichText: true),
        findsOneWidget,
      );
      final titleWidget = tester.widget<Text>(
        find.byKey(const Key('home_mode_title')),
      );
      final titleSpan = titleWidget.textSpan! as TextSpan;
      final children = titleSpan.children!.cast<TextSpan>();
      expect(children[0].text, 'Min Up');
      expect(
        children[0].style?.color,
        GameModePresentation.switchGrid.accentColor,
      );
      expect(children[1].text, ' · Max Down');
      expect(titleWidget.style?.color, FocusGridPalette.dark.ink);
      expect(
        find.text(
          'Take turns: blue 1\u2060–\u20608, white\u00A08\u2060–\u20601.',
        ),
        findsOneWidget,
      );
      expect(find.text('Best time: 00:11:20'), findsOneWidget);

      // Selecting 6x6 resizes mini-grid to 36 cells and updates Switch description.
      await tester.tap(find.text('6×6'));
      await tester.pumpAndSettle();
      expect(modeGridCellCount(), 36);
      expect(
        find.text(
          'Take turns: blue 1\u2060–\u206018, white\u00A018\u2060–\u20601.',
        ),
        findsOneWidget,
      );

      // Switching from Switch 6x6 to Schulte preserves 6x6.
      await tester.tap(find.byKey(const Key('game_mode_tile_schulte')));
      await tester.pumpAndSettle();
      expect(find.text('Tap 1\u2060–\u206036 in order.'), findsOneWidget);

      // Switching from Schulte 5x5 to Switch falls back smoothly to 4x4.
      await tester.tap(find.text('5×5'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('game_mode_tile_switch_grid')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Take turns: blue 1\u2060–\u20608, white\u00A08\u2060–\u20601.',
        ),
        findsOneWidget,
      );

      // Launch PlayScreen on Switch 4x4.
      await tester.ensureVisible(find.text('Play'));
      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();

      expect(find.byType(PlayScreen), findsOneWidget);
      expect(
        tester.widget<PlayScreen>(find.byType(PlayScreen)).mode,
        GameMode.switchGrid,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('hud_record_text'))).data,
        '00:11:20',
      );
    },
  );

  testWidgets(
    'HomeScreen restores persisted Switch mode on launch and ignores stale async load after user tap',
    (tester) async {
      // 1. Persisted Switch mode is restored cleanly on startup.
      final savedModeRepo = _InMemoryGameModeRepository(GameMode.switchGrid);
      final feedback = GameFeedbackController();
      addTearDown(feedback.dispose);

      await tester.pumpWidget(
        FocusGridApp(
          bestTimesRepository: InMemoryBestTimesRepository(),
          gameModeRepository: savedModeRepo,
          feedbackController: feedback,
          modeSlotRandom: Random(11),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Switch · Cognitive Flexibility'), findsOneWidget);
      expect(
        find.text('Min Up · Max Down', findRichText: true),
        findsOneWidget,
      );
      final titleWidget = tester.widget<Text>(
        find.byKey(const Key('home_mode_title')),
      );
      final titleSpan = titleWidget.textSpan! as TextSpan;
      final children = titleSpan.children!.cast<TextSpan>();
      expect(children[0].text, 'Min Up');
      expect(
        children[0].style?.color,
        GameModePresentation.switchGrid.accentColor,
      );
      expect(children[1].text, ' · Max Down');
      expect(titleWidget.style?.color, FocusGridPalette.dark.ink);
      expect(
        find.text(
          'Take turns: blue 1\u2060–\u20608, white\u00A08\u2060–\u20601.',
        ),
        findsOneWidget,
      );

      // 2. If the user selects Switch before a delayed load resolves with Schulte,
      // the late load must NOT overwrite the user's explicit selection.
      final delayedRepo = _DelayedGameModeRepository();
      await tester.pumpWidget(
        FocusGridApp(
          key: const ValueKey('delayed_app'),
          bestTimesRepository: InMemoryBestTimesRepository(),
          gameModeRepository: delayedRepo,
          feedbackController: feedback,
          modeSlotRandom: Random(11),
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const Key('game_mode_tile_switch_grid')));
      await tester.pump();
      expect(delayedRepo.lastSaved, GameMode.switchGrid);

      delayedRepo.loadCompleter.complete(GameMode.schulte);
      await tester.pumpAndSettle();

      expect(find.text('Switch · Cognitive Flexibility'), findsOneWidget);
    },
  );

  testWidgets(
    'HomeScreen 6x6 mode grid accepts near-tile taps within 24dp radius and ignores distant empty taps',
    (tester) async {
      final modeRepo = _InMemoryGameModeRepository();
      final feedback = GameFeedbackController();
      addTearDown(feedback.dispose);

      await tester.pumpWidget(
        FocusGridApp(
          bestTimesRepository: InMemoryBestTimesRepository(),
          gameModeRepository: modeRepo,
          feedbackController: feedback,
          modeSlotRandom: Random(42),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('6×6'));
      await tester.pumpAndSettle();

      final gridRect = tester.getRect(find.byKey(const Key('home_mode_grid')));
      final modeCenters = <GameMode, Offset>{
        for (final mode in GameMode.values)
          mode: tester.getCenter(
            find.byKey(Key('game_mode_tile_${mode.storageId}')),
          ),
      };
      final switchCenter = modeCenters[GameMode.switchGrid]!;

      // Pick a grid corner that is well beyond 24dp from all game tiles.
      final corners = [
        gridRect.topLeft + const Offset(4, 4),
        gridRect.topRight + const Offset(-4, 4),
        gridRect.bottomLeft + const Offset(4, -4),
        gridRect.bottomRight + const Offset(-4, -4),
      ];
      final distantCorner = corners.firstWhere(
        (point) => modeCenters.values.every(
          (center) => (point - center).distance > 30,
        ),
      );

      await tester.tapAt(distantCorner);
      await tester.pumpAndSettle();
      expect(await modeRepo.loadSelectedMode(), GameMode.schulte);

      // Tap 16dp away from the Switch tile center (outside its ~18dp visual box,
      // but inside the 24dp touch radius) -> switches cleanly to Switch.
      final dx = switchCenter.dx + 16 < gridRect.right ? 16.0 : -16.0;
      await tester.tapAt(switchCenter + Offset(dx, 0));
      await tester.pumpAndSettle();
      expect(await modeRepo.loadSelectedMode(), GameMode.switchGrid);
    },
  );

  testWidgets(
    'HomeScreen switches to Ghost mode via mini-grid tile with plum theme, Memory Up copy, and separate record',
    (tester) async {
      final repo = InMemoryBestTimesRepository(
        {4: const Duration(seconds: 7, milliseconds: 500)},
        {(GameMode.ghost, 4): const Duration(seconds: 4, milliseconds: 200)},
      );
      final modeRepo = _InMemoryGameModeRepository();
      final feedback = GameFeedbackController();
      addTearDown(feedback.dispose);

      await tester.pumpWidget(
        FocusGridApp(
          bestTimesRepository: repo,
          gameModeRepository: modeRepo,
          feedbackController: feedback,
          modeSlotRandom: Random(42),
        ),
      );
      await tester.pumpAndSettle();

      final ghostTileFinder = find.byKey(const Key('game_mode_tile_ghost'));
      expect(ghostTileFinder, findsOneWidget);

      await tester.tap(ghostTileFinder);
      await tester.pumpAndSettle();

      final bannerBox = tester.widget<AnimatedContainer>(
        find.byKey(const Key('home_header_banner')),
      );
      expect(
        (bannerBox.decoration! as BoxDecoration).color,
        GameModePresentation.ghost.accentColor,
      );
      expect(find.text('Ghost · Working Memory'), findsOneWidget);
      expect(find.text('Memory Up', findRichText: true), findsOneWidget);
      expect(
        find.text('Tap 1\u2060–\u20607 in order. Numbers vanish after 1.'),
        findsOneWidget,
      );
      expect(find.text('Best time: 00:04:20'), findsOneWidget);
      expect(await modeRepo.loadSelectedMode(), GameMode.ghost);

      // Switching board size to 5x5 updates description to 1–9.
      await tester.tap(find.text('5×5'));
      await tester.pumpAndSettle();
      expect(
        find.text('Tap 1\u2060–\u20609 in order. Numbers vanish after 1.'),
        findsOneWidget,
      );
      expect(find.text('No record yet'), findsOneWidget);
    },
  );

  testWidgets(
    'HomeScreen switches to Echo mode, updates steps-back selector, shows per-level accuracy, and opens EchoPlayScreen',
    (tester) async {
      final repo = InMemoryBestTimesRepository();
      final echoRepo = InMemoryEchoStatsRepository({(2, 20): 88, (4, 20): 75});
      final modeRepo = _InMemoryGameModeRepository();
      final feedback = GameFeedbackController();
      addTearDown(feedback.dispose);

      // Verify compact mobile layout fits cleanly without overflow.
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        FocusGridApp(
          bestTimesRepository: repo,
          echoStatsRepository: echoRepo,
          gameModeRepository: modeRepo,
          feedbackController: feedback,
          modeSlotRandom: Random(42),
        ),
      );
      await tester.pumpAndSettle();

      final schulteTitleTop = tester
          .getTopLeft(find.byKey(const Key('home_mode_title')))
          .dy;
      final echoTileFinder = find.byKey(const Key('game_mode_tile_echo'));
      expect(echoTileFinder, findsOneWidget);

      await tester.tap(echoTileFinder);
      await tester.pumpAndSettle();

      expect(
        tester.getTopLeft(find.byKey(const Key('home_mode_title'))).dy,
        schulteTitleTop,
      );
      final bannerBox = tester.widget<AnimatedContainer>(
        find.byKey(const Key('home_header_banner')),
      );
      expect(
        (bannerBox.decoration! as BoxDecoration).color,
        GameModePresentation.echo.accentColor,
      );
      expect(find.text('Echo · Working Memory'), findsOneWidget);
      expect(find.text('Echo 2 Back', findRichText: true), findsOneWidget);
      expect(
        find.text('Tap Echo when the square repeats 2 steps back.'),
        findsOneWidget,
      );
      expect(find.text('STEPS BACK'), findsOneWidget);
      expect(find.text('ROUNDS'), findsNothing);
      expect(find.text('BOARD SIZE'), findsNothing);
      expect(find.byKey(const Key('echo_level_1')), findsNothing);
      expect(find.text('Best accuracy: 88%'), findsOneWidget);
      expect(await modeRepo.loadSelectedMode(), GameMode.echo);

      // Select 3 steps back -> no record yet
      await tester.tap(find.byKey(const Key('echo_level_3')));
      await tester.pumpAndSettle();
      expect(find.text('Echo 3 Back', findRichText: true), findsOneWidget);
      expect(
        find.text('Tap Echo when the square repeats 3 steps back.'),
        findsOneWidget,
      );
      expect(find.text('No record yet'), findsOneWidget);

      // Select 4 steps back -> 75% record
      await tester.tap(find.byKey(const Key('echo_level_4')));
      await tester.pumpAndSettle();
      expect(find.text('Best accuracy: 75%'), findsOneWidget);

      // Launching Play opens EchoPlayScreen with 4 BACK and fixed 20 rounds in ready state
      await tester.ensureVisible(find.text('Play'));
      await tester.tap(find.text('Play'));
      await tester.pumpAndSettle();

      expect(find.text('4 BACK'), findsOneWidget);
      expect(find.text('00 / 20'), findsOneWidget);
      expect(find.text('75%'), findsOneWidget);
      expect(find.text('START'), findsOneWidget);

      await tester.pump(EchoPlayScreen.readyTapBuffer);
    },
  );
}
