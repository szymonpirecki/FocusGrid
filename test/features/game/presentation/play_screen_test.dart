import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/board.dart';
import 'package:focus_grid/features/game/presentation/play_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('wrong tap blurs and locks the board for 1s before unlocking', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 12, 20, 18, 0, 0);
    final board = Board.fromValues(side: 2, values: [3, 1, 4, 2]);

    await tester.pumpWidget(
      MaterialApp(
        home: PlayScreen(boardSide: 2, initialBoard: board, clock: () => now),
      ),
    );

    ImageFiltered findBlurFilter() =>
        tester.widget<ImageFiltered>(find.byType(ImageFiltered));

    expect(findBlurFilter().enabled, isFalse);

    // Tap wrong number (2 instead of 1) -> board blurs and locks.
    await tester.tap(find.text('2'));
    await tester.pump();
    expect(findBlurFilter().enabled, isTrue);

    // Advance 1s -> board unlocks and blur disappears.
    now = now.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(findBlurFilter().enabled, isFalse);

    // Complete the board: 1 -> 2 -> 3 -> 4.
    now = now.add(const Duration(seconds: 3, milliseconds: 300));
    await tester.tap(find.text('1').last);
    await tester.pump();

    await tester.tap(find.text('2').last);
    await tester.pump();

    await tester.tap(find.text('3').last);
    await tester.pump();

    await tester.tap(find.text('4').last);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('00:04.3'), findsWidgets);
    expect(find.text('Plansza 2×2'), findsOneWidget);
    expect(find.text('Zagraj ponownie (2×2)'), findsOneWidget);
    expect(find.text('3×3'), findsOneWidget);
    expect(find.text('4×4'), findsOneWidget);
    expect(find.text('5×5'), findsOneWidget);

    // Tapping another board size starts a new game on that size immediately.
    await tester.tap(find.text('3×3'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('3×3'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
  });
}
