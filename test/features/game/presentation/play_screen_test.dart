import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/board.dart';
import 'package:focus_grid/features/game/presentation/play_screen.dart';
import 'package:focus_grid/features/game/presentation/widgets/board_grid.dart';
import 'package:focus_grid/features/stats/data/in_memory_best_times_repository.dart';
import 'package:material_ui/material_ui.dart';

Finder _cellText(String text) {
  return find.descendant(of: find.byType(BoardGrid), matching: find.text(text));
}

void main() {
  testWidgets('wrong tap blurs and locks the board for 1s before unlocking', (
    tester,
  ) async {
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

    ImageFiltered findBlurFilter() =>
        tester.widget<ImageFiltered>(find.byType(ImageFiltered));

    expect(findBlurFilter().enabled, isFalse);

    // Tap wrong number (2 instead of 1) -> board blurs, locks, and shows penalty badge.
    await tester.tap(_cellText('2'));
    await tester.pump();
    expect(findBlurFilter().enabled, isTrue);
    expect(find.text('Błąd'), findsOneWidget);

    // Tapping the correct number during lockout is ignored by UI and domain.
    await tester.tap(_cellText('1'), warnIfMissed: false);
    await tester.pump();
    expect(findBlurFilter().enabled, isTrue);

    // Advance 1s -> board unlocks and blur disappears.
    elapsed += const Duration(seconds: 1);
    await tester.pump(const Duration(seconds: 1));
    expect(findBlurFilter().enabled, isFalse);
    expect(find.text('Błąd'), findsNothing);

    // Complete the board: 1 -> 2 -> 3 -> 4.
    elapsed += const Duration(seconds: 3, milliseconds: 300);
    await tester.tap(_cellText('1'));
    await tester.pump();

    await tester.tap(_cellText('2'));
    await tester.pump();

    await tester.tap(_cellText('3'));
    await tester.pump();

    await tester.tap(_cellText('4'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('00:04.3'), findsWidgets);
    expect(find.text('Zagraj ponownie (2×2)'), findsOneWidget);
    expect(find.text('Menu główne'), findsOneWidget);
    expect(find.text('3×3'), findsOneWidget);
    expect(find.text('4×4'), findsOneWidget);
    expect(find.text('5×5'), findsOneWidget);

    // Tapping another board size starts a new game on that size immediately.
    await tester.tap(find.text('3×3'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('3×3'), findsOneWidget);
    expect(_cellText('9'), findsOneWidget);
  });

  testWidgets('refresh button starts a fresh session and resets progress', (
    tester,
  ) async {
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

    await tester.tap(_cellText('1'));
    await tester.pump();
    expect(find.text('2'), findsWidgets);

    elapsed += const Duration(seconds: 5);
    await tester.tap(find.byIcon(Icons.refresh));
    await tester.pump();

    expect(find.text('00:00.0'), findsOneWidget);
  });

  testWidgets('shows new record delta in result dialog when beating PB', (
    tester,
  ) async {
    var elapsed = Duration.zero;
    final board = Board.fromValues(side: 2, values: [1, 2, 3, 4]);
    final repo = InMemoryBestTimesRepository({2: const Duration(seconds: 5)});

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

    elapsed += const Duration(seconds: 4, milliseconds: 400);
    for (final n in ['1', '2', '3', '4']) {
      await tester.tap(_cellText(n));
      await tester.pump();
    }
    await tester.pumpAndSettle();

    expect(find.text('Nowy rekord! (-0.6 s)'), findsOneWidget);
    expect(
      await repo.getBestTime(2),
      const Duration(seconds: 4, milliseconds: 400),
    );
  });
}
