import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/features/game/domain/game_mode.dart';
import 'package:focus_grid/features/game/presentation/game_mode_presentation.dart';

void main() {
  group('GameModePresentation', () {
    test('covers every GameMode with expected accent colors and copy', () {
      final schulte = GameModePresentation.forMode(GameMode.schulte);
      final switchMode = GameModePresentation.forMode(GameMode.switchGrid);
      final ghost = GameModePresentation.forMode(GameMode.ghost);

      expect(GameModePresentation.all.length, GameMode.values.length);
      expect(schulte.accentColor.toARGB32(), 0xFFF5C400);
      expect(switchMode.accentColor.toARGB32(), 0xFF60A3FB);
      expect(ghost.accentColor.toARGB32(), 0xFFC882F0);

      expect(schulte.titleForSide(3), 'Min Up');
      expect(schulte.titleForSide(5), 'Min Up');
      expect(schulte.descriptionForSide(4), 'Tap 1\u2060–\u206016 in order.');

      expect(switchMode.titleForSide(3), 'Min Up · Max Down');
      expect(switchMode.titleForSide(4), 'Min Up · Max Down');
      expect(switchMode.titleForSide(5), 'Min Up · Max Down');
      expect(switchMode.titleForSide(6), 'Min Up · Max Down');
      expect(
        switchMode.descriptionForSide(3),
        'Take turns: blue 1\u2060–\u20605, white\u00A04\u2060–\u20601.',
      );
      expect(
        switchMode.descriptionForSide(4),
        'Take turns: blue 1\u2060–\u20608, white\u00A08\u2060–\u20601.',
      );
      expect(
        switchMode.descriptionForSide(5),
        'Take turns: blue 1\u2060–\u206013, white\u00A012\u2060–\u20601.',
      );
      expect(
        switchMode.descriptionForSide(6),
        'Take turns: blue 1\u2060–\u206018, white\u00A018\u2060–\u20601.',
      );

      expect(ghost.subtitle, 'Ghost · Working Memory');
      expect(ghost.accentedTitlePrefix, isNull);
      expect(ghost.titleForSide(3), 'Memory Up');
      expect(ghost.titleForSide(5), 'Memory Up');
      expect(
        ghost.descriptionForSide(3),
        'Tap 1\u2060–\u20605 in order. Numbers vanish after 1.',
      );
      expect(
        ghost.descriptionForSide(4),
        'Tap 1\u2060–\u20607 in order. Numbers vanish after 1.',
      );
      expect(
        ghost.descriptionForSide(5),
        'Tap 1\u2060–\u20609 in order. Numbers vanish after 1.',
      );
      expect(
        ghost.descriptionForSide(6),
        'Tap 1\u2060–\u206011 in order. Numbers vanish after 1.',
      );
    });
  });
}
