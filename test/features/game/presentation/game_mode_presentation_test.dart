import 'package:flutter_test/flutter_test.dart';
import 'package:focus_grid/core/theme/game_accent_palette.dart';
import 'package:focus_grid/features/game/domain/game_mode.dart';
import 'package:focus_grid/features/game/presentation/game_mode_presentation.dart';

void main() {
  group('GameModePresentation', () {
    test('covers every GameMode with expected accent colors and copy', () {
      final schulte = GameModePresentation.forMode(GameMode.schulte);
      final switchMode = GameModePresentation.forMode(GameMode.switchGrid);
      final ghost = GameModePresentation.forMode(GameMode.ghost);
      final echo = GameModePresentation.forMode(GameMode.echo);

      expect(GameModePresentation.all.length, GameMode.values.length);
      expect(schulte.accentColor.toARGB32(), 0xFFF48C37);
      expect(switchMode.accentColor.toARGB32(), 0xFF569CD6);
      expect(ghost.accentColor.toARGB32(), 0xFFC882F0);
      expect(echo.accentColor.toARGB32(), 0xFFF6C324);

      // Reserved Retro Bauhaus accents for upcoming mini-games.
      expect(GameAccentPalette.impulse.toARGB32(), 0xFFF26D63);
      expect(GameAccentPalette.pattern.toARGB32(), 0xFF7EC492);
      expect(GameAccentPalette.track.toARGB32(), 0xFFE6D5B8);

      expect(schulte.titleFor(3), 'Min Up');
      expect(schulte.titleFor(5), 'Min Up');
      expect(schulte.descriptionFor(4), 'Tap 1\u2060–\u206016 in order.');

      expect(switchMode.titleFor(3), 'Min Up · Max Down');
      expect(switchMode.titleFor(4), 'Min Up · Max Down');
      expect(switchMode.titleFor(5), 'Min Up · Max Down');
      expect(switchMode.titleFor(6), 'Min Up · Max Down');
      expect(
        switchMode.descriptionFor(3),
        'Take turns: blue 1\u2060–\u20605, white\u00A04\u2060–\u20601.',
      );
      expect(
        switchMode.descriptionFor(4),
        'Take turns: blue 1\u2060–\u20608, white\u00A08\u2060–\u20601.',
      );
      expect(
        switchMode.descriptionFor(5),
        'Take turns: blue 1\u2060–\u206013, white\u00A012\u2060–\u20601.',
      );
      expect(
        switchMode.descriptionFor(6),
        'Take turns: blue 1\u2060–\u206018, white\u00A018\u2060–\u20601.',
      );
      expect(
        switchMode.descriptionFor(8),
        'Take turns: blue 1\u2060–\u206032, white\u00A032\u2060–\u20601.',
      );

      expect(ghost.subtitle, 'Ghost · Working Memory');
      expect(ghost.accentedTitlePrefix, isNull);
      expect(ghost.titleFor(3), 'Memory Up');
      expect(ghost.titleFor(5), 'Memory Up');
      expect(
        ghost.descriptionFor(3),
        'Tap 1\u2060–\u20605 in order. Numbers vanish after 1.',
      );
      expect(
        ghost.descriptionFor(4),
        'Tap 1\u2060–\u20607 in order. Numbers vanish after 1.',
      );
      expect(
        ghost.descriptionFor(5),
        'Tap 1\u2060–\u20609 in order. Numbers vanish after 1.',
      );
      expect(
        ghost.descriptionFor(6),
        'Tap 1\u2060–\u206011 in order. Numbers vanish after 1.',
      );

      expect(echo.subtitle, 'Echo · Working Memory');
      expect(echo.accentedTitlePrefix, isNull);
      expect(echo.titleFor(2), 'Echo 2 Back');
      expect(echo.titleFor(3), 'Echo 3 Back');
      expect(echo.titleFor(4), 'Echo 4 Back');
      expect(
        echo.descriptionFor(1),
        'Tap Echo when the square repeats 1 step back.',
      );
      expect(
        echo.descriptionFor(2),
        'Tap Echo when the square repeats 2 steps back.',
      );
      expect(
        echo.descriptionFor(3),
        'Tap Echo when the square repeats 3 steps back.',
      );
      expect(
        echo.descriptionFor(4),
        'Tap Echo when the square repeats 4 steps back.',
      );
    });
  });
}
