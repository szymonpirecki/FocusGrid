import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/board.dart';
import 'package:focus_grid/features/game/presentation/play_screen.dart';
import 'package:focus_grid/features/game/presentation/widgets/board_grid.dart';
import 'package:material_ui/material_ui.dart';

import '../../stats/in_memory_best_times_repository.dart';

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

      // In ready state: placeholder board is blurred, real numbers and reset are hidden.
      expect(find.text('START'), findsOneWidget);
      expect(find.text('2×2'), findsOneWidget);
      expect(find.text('SZUKASZ:'), findsNothing);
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
      expect(find.text('SZUKASZ:'), findsOneWidget);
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
      expect(find.text('SZUKASZ:'), findsOneWidget);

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
      expect(find.text('00:04.0'), findsOneWidget);
      expect(find.text('Średnio: 1.00 s / liczbę'), findsOneWidget);
      expect(find.text('Zagraj ponownie (2×2)'), findsOneWidget);
      expect(find.text('Menu główne'), findsOneWidget);

      // Tapping another board size enters ready state for that size.
      await tester.tap(find.text('3×3'));
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsNothing);
      expect(find.text('3×3'), findsOneWidget);
      expect(find.text('START'), findsOneWidget);
      expect(_cellText('9'), findsNothing);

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
    expect(find.text('SZUKASZ:'), findsOneWidget);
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
    expect(find.text('SZUKASZ:'), findsNothing);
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

      expect(find.text('★ NOWY REKORD! (-0.6 s)'), findsOneWidget);
      expect(find.text('Średnio: 1.10 s / liczbę'), findsOneWidget);
      expect(
        await repo.getBestTime(2),
        const Duration(seconds: 4, milliseconds: 400),
      );

      // Play again and finish slower -> shows delta to record.
      await tester.tap(find.text('Zagraj ponownie (2×2)'));
      await tester.pumpAndSettle();
      expect(find.text('START'), findsOneWidget);

      await _startFromReady(tester);
      elapsed += const Duration(seconds: 4, milliseconds: 800);
      for (final n in ['1', '2', '3', '4']) {
        await tester.tap(_cellText(n));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(find.text('+0.4 s do rekordu (00:04.4)'), findsOneWidget);
      expect(find.text('Średnio: 1.20 s / liczbę'), findsOneWidget);

      // Play again and match the normalized record (4420ms -> 4.4s) -> tied record.
      await tester.tap(find.text('Zagraj ponownie (2×2)'));
      await tester.pumpAndSettle();
      await _startFromReady(tester);
      elapsed += const Duration(seconds: 4, milliseconds: 420);
      for (final n in ['1', '2', '3', '4']) {
        await tester.tap(_cellText(n));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(find.text('Wyrównany rekord (00:04.4)'), findsOneWidget);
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
      expect(find.text('Dotknij w dowolnym miejscu'), findsOneWidget);

      final hintBottom = tester
          .getBottomLeft(find.text('Dotknij w dowolnym miejscu'))
          .dy;
      final gridBottom = tester.getBottomLeft(find.byType(BoardGrid)).dy;
      expect(hintBottom, greaterThan(gridBottom));
      expect(hintBottom, lessThan(667));

      // Tap in the open yellow area near the bottom (outside the grid).
      await tester.pump(PlayScreen.readyTapBuffer);
      await tester.tapAt(const Offset(40, 620));
      await tester.pump();
      await tester.pump(PlayScreen.clickThroughGuard);

      expect(find.text('START'), findsNothing);
      expect(find.text('Dotknij w dowolnym miejscu'), findsNothing);
      expect(find.text('SZUKASZ:'), findsOneWidget);
    },
  );
}
