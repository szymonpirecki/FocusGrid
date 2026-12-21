import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/stats/data/in_memory_best_times_repository.dart';
import 'package:focus_grid/main.dart';

void main() {
  testWidgets(
    'HomeScreen shows stored best time for selected size and starts a game',
    (tester) async {
      final repo = InMemoryBestTimesRepository({
        3: const Duration(seconds: 8, milliseconds: 200),
      });

      await tester.pumpWidget(FocusGridApp(bestTimesRepository: repo));
      await tester.pumpAndSettle();

      expect(find.text('FocusGrid'), findsOneWidget);
      expect(find.text('Brak rekordu dla 5×5'), findsOneWidget);

      await tester.tap(find.text('3×3'));
      await tester.pumpAndSettle();
      expect(find.text('Najlepszy czas 3×3: 00:08.2'), findsOneWidget);

      await tester.tap(find.text('Zagraj'));
      await tester.pumpAndSettle();

      expect(find.text('SZUKASZ · 3×3'), findsOneWidget);
      expect(find.text('01'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);
    },
  );
}
