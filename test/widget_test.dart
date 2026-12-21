import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/presentation/play_screen.dart';
import 'package:focus_grid/main.dart';
import 'package:material_ui/material_ui.dart';

import 'features/stats/in_memory_best_times_repository.dart';

void main() {
  testWidgets(
    'HomeScreen shows stored best time and opens PlayScreen in ready state',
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

      await tester.ensureVisible(find.text('Zagraj'));
      await tester.tap(find.text('Zagraj'));
      await tester.pumpAndSettle();

      // Enters ready state first without revealing board numbers or reset icon.
      expect(find.text('3×3'), findsOneWidget);
      expect(find.text('START'), findsOneWidget);
      expect(find.text('SZUKASZ:'), findsNothing);
      expect(find.byIcon(Icons.refresh_rounded), findsNothing);
      expect(find.text('9'), findsNothing);

      // After ready buffer, tapping reveals the board and reset button.
      await tester.pump(PlayScreen.readyTapBuffer);
      await tester.tap(find.byKey(const Key('ready_tap_overlay')));
      await tester.pump(PlayScreen.clickThroughGuard);

      expect(find.text('START'), findsNothing);
      expect(find.text('SZUKASZ:'), findsOneWidget);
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
    await tester.pumpWidget(FocusGridApp(bestTimesRepository: repo));
    await tester.pumpAndSettle();

    for (final label in ['3×3', '4×4', '5×5', '6×6']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    // Primary CTA stays fully visible above the bottom edge of a 667px screen.
    final ctaBottom = tester.getBottomLeft(find.text('Zagraj')).dy;
    expect(ctaBottom, lessThan(667));
  });
}
