import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/board.dart';
import 'package:focus_grid/features/game/presentation/play_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('wrong tap adds 0.5s penalty to elapsed time and result dialog', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 12, 20, 18, 0, 0);
    final board = Board.fromValues(side: 2, values: [3, 1, 4, 2]);

    await tester.pumpWidget(
      MaterialApp(
        home: PlayScreen(boardSide: 2, initialBoard: board, clock: () => now),
      ),
    );

    expect(find.text('Szukasz'), findsOneWidget);
    expect(find.text('00:00.0'), findsOneWidget);

    // Tap wrong number first (2 instead of 1) -> +0.5s penalty.
    await tester.tap(find.text('2'));
    await tester.pump();
    expect(find.text('Kara +0.5s'), findsOneWidget);
    expect(find.text('00:00.5'), findsOneWidget);

    // Advance past the 350ms highlight timer.
    await tester.pump(const Duration(milliseconds: 400));

    // Complete the board: 1 -> 2 -> 3 -> 4 after 4.3s real time (+0.5s = 4.8s).
    now = now.add(const Duration(seconds: 4, milliseconds: 300));
    await tester.tap(find.text('1').last);
    await tester.pump();

    await tester.tap(find.text('2').last);
    await tester.pump();

    await tester.tap(find.text('3').last);
    await tester.pump();

    await tester.tap(find.text('4').last);
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('00:04.8'), findsWidgets);
    expect(find.text('Plansza 2×2'), findsOneWidget);
    expect(find.text('Zagraj ponownie'), findsOneWidget);
  });
}
