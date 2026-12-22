import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/core/feedback/game_feedback_controller.dart';
import 'package:focus_grid/core/feedback/sound_effect.dart';
import 'package:focus_grid/core/theme/app_theme.dart';
import 'package:focus_grid/features/game/domain/game_result.dart';
import 'package:focus_grid/features/game/presentation/play_screen.dart';
import 'package:focus_grid/features/stats/domain/best_times_repository.dart';
import 'package:focus_grid/features/stats/domain/record_outcome.dart';
import 'package:focus_grid/main.dart';
import 'package:material_ui/material_ui.dart';

import 'features/stats/in_memory_best_times_repository.dart';

final class _FailingBestTimesRepository implements BestTimesRepository {
  @override
  Future<Duration?> getBestTime(int boardSide) =>
      Future.error(StateError('storage error'));

  @override
  Future<RecordOutcome> recordResult(GameResult result) =>
      Future.error(StateError('storage error'));
}

void main() {
  testWidgets(
    'HomeScreen shows stored best time and opens PlayScreen in ready state',
    (tester) async {
      final repo = InMemoryBestTimesRepository({
        3: const Duration(seconds: 8, milliseconds: 200),
      });

      final feedback = GameFeedbackController();
      addTearDown(feedback.dispose);

      await tester.pumpWidget(
        FocusGridApp(bestTimesRepository: repo, feedbackController: feedback),
      );
      await tester.pumpAndSettle();

      expect(find.text('FocusGrid'), findsOneWidget);
      expect(find.text('Best time: No record yet'), findsOneWidget);

      await tester.tap(find.text('3×3'));
      await tester.pumpAndSettle();
      expect(find.text('Best time: 00:08:20'), findsOneWidget);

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
      expect(find.text('9'), findsNothing);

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
      expect(find.text('9'), findsOneWidget);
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
      FocusGridApp(bestTimesRepository: repo, feedbackController: feedback),
    );
    await tester.pumpAndSettle();

    for (final label in ['3×3', '4×4', '5×5', '6×6']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    // Primary CTA stays fully visible above the bottom edge of a 667px screen.
    final ctaBottom = tester.getBottomLeft(find.text('Play')).dy;
    expect(ctaBottom, lessThan(667));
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
    expect(find.text('Best time: No record yet'), findsOneWidget);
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
        i == 2 ? const Color(0xFFFFFFFF) : const Color(0xFFF5C400),
      );
    }
  });
}
