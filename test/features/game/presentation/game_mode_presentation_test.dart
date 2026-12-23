import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/game_mode.dart';
import 'package:focus_grid/features/game/presentation/game_mode_presentation.dart';

void main() {
  group('GameModePresentation', () {
    test('covers every GameMode with expected accent colors and copy', () {
      final schulte = GameModePresentation.forMode(GameMode.schulte);
      final switchMode = GameModePresentation.forMode(GameMode.switchGrid);

      expect(GameModePresentation.all.length, GameMode.values.length);
      expect(schulte.accentColor.toARGB32(), 0xFFF5C400);
      expect(switchMode.accentColor.toARGB32(), 0xFF60A3FB);

      expect(schulte.titleForSide(3), 'Find 1\u2060–\u20609');
      expect(schulte.titleForSide(5), 'Find 1\u2060–\u206025');
      expect(
        schulte.descriptionForSide(4),
        'Tap 1\u2060–\u206016 in order. Trains reading speed and focus.',
      );

      expect(switchMode.titleForSide(3), 'Min Up · Max Down');
      expect(switchMode.titleForSide(4), 'Min Up · Max Down');
      expect(switchMode.titleForSide(5), 'Min Up · Max Down');
      expect(switchMode.titleForSide(6), 'Min Up · Max Down');
      expect(
        switchMode.descriptionForSide(3),
        'Switch blue 1\u2060–\u20605↑ and white 4\u2060–\u20601↓. '
        'Trains task switching.',
      );
      expect(
        switchMode.descriptionForSide(4),
        'Switch blue 1\u2060–\u20608↑ and white 8\u2060–\u20601↓. '
        'Trains task switching.',
      );
      expect(
        switchMode.descriptionForSide(5),
        'Switch blue 1\u2060–\u206013↑ and white 12\u2060–\u20601↓. '
        'Trains task switching.',
      );
      expect(
        switchMode.descriptionForSide(6),
        'Switch blue 1\u2060–\u206018↑ and white 18\u2060–\u20601↓. '
        'Trains task switching.',
      );
    });
  });
}
