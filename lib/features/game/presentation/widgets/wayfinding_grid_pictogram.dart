import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

/// Square 3×3 inset pictogram matching Terminal Wayfinding signage rules.
///
/// Renders 8 accent-colored cells and a static white top-right cell (`#FFFFFF`)
/// inside a rounded sign-black (`#0B0B0B`) container using lightweight
/// `Column`/`Row` primitives.
class WayfindingGridPictogram extends StatelessWidget {
  final double size;
  final Color? accentColor;

  const WayfindingGridPictogram({super.key, this.size = 58, this.accentColor});

  @override
  Widget build(BuildContext context) {
    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final scale = size / 58.0;
    final padding = (5.5 * scale).clamp(2.0, 7.0);
    final spacing = (3.0 * scale).clamp(1.2, 3.8);
    final outerRadius = (8.0 * scale).clamp(4.0, 10.0);
    final cellRadius = (1.5 * scale).clamp(0.75, 2.0);
    final cellColor = accentColor ?? palette.headerBg;

    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(padding),
        decoration: BoxDecoration(
          color: palette.headerAccent,
          borderRadius: BorderRadius.circular(outerRadius),
        ),
        child: TweenAnimationBuilder<Color?>(
          duration: animDuration,
          curve: Curves.easeOut,
          tween: ColorTween(begin: cellColor, end: cellColor),
          builder: (context, animatedAccent, _) {
            final resolvedAccent = animatedAccent ?? cellColor;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var row = 0; row < 3; row++) ...[
                  if (row > 0) SizedBox(height: spacing),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var col = 0; col < 3; col++) ...[
                          if (col > 0) SizedBox(width: spacing),
                          Expanded(
                            child: DecoratedBox(
                              key: Key('pictogram_cell_${row * 3 + col}'),
                              decoration: BoxDecoration(
                                color: row == 0 && col == 2
                                    ? palette.ink
                                    : resolvedAccent,
                                borderRadius: BorderRadius.circular(cellRadius),
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
