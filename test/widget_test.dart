import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/main.dart';

void main() {
  testWidgets('HomeScreen allows selecting board size and starting a game', (
    tester,
  ) async {
    await tester.pumpWidget(const FocusGridApp());

    expect(find.text('FocusGrid'), findsOneWidget);
    expect(find.text('5×5'), findsOneWidget);

    await tester.tap(find.text('3×3'));
    await tester.pump();

    await tester.tap(find.text('Zagraj'));
    await tester.pumpAndSettle();

    expect(find.text('3×3'), findsOneWidget);
    expect(find.text('Szukasz'), findsOneWidget);
    expect(find.text('9'), findsOneWidget);
  });
}
