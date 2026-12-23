import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/board.dart';
import '../../domain/game_mode.dart';
import '../../domain/grid_tile_item.dart';
import '../game_mode_presentation.dart';

/// Responsive square grid displaying all cells of a FocusGrid [Board]
/// in the high-contrast Terminal Wayfinding signage grammar.
///
/// When [board] is `null`, renders blank placeholder tiles of size [side]×[side]
/// so the upcoming board layout cannot be peeked before the player starts.
class BoardGrid extends StatelessWidget {
  final int side;
  final Board? board;
  final int? expectedStepIndex;
  final int? wrongStepIndex;
  final bool isLocked;
  final bool hideUnfoundNumbers;
  final bool showFixationDot;
  final ValueChanged<GridTileItem> onCellTap;

  const BoardGrid({
    super.key,
    required this.side,
    required this.board,
    required this.expectedStepIndex,
    required this.wrongStepIndex,
    required this.isLocked,
    required this.onCellTap,
    this.hideUnfoundNumbers = false,
    this.showFixationDot = true,
  });

  @override
  Widget build(BuildContext context) {
    final palette = FocusGridPalette.of(context);
    final effectiveSide = board?.side ?? side;
    final totalCells = effectiveSide * effectiveSide;
    final spacing = switch (effectiveSide) {
      >= 7 => 3.0,
      6 => 5.0,
      _ => 6.0,
    };
    final isEvenBoard = effectiveSide.isEven;

    final grid = GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: totalCells,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: effectiveSide,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
      ),
      itemBuilder: (context, index) {
        final activeBoard = board;
        if (activeBoard == null) {
          return _PlaceholderCell(boardSide: effectiveSide);
        }

        final tile = activeBoard.cells[index];
        if (tile == null) {
          return _EmptyCell(
            key: Key('board_empty_cell_$index'),
            boardSide: effectiveSide,
          );
        }

        final isFound =
            expectedStepIndex == null || tile.stepIndex < expectedStepIndex!;
        final isWrong = wrongStepIndex == tile.stepIndex;
        final isHidden = hideUnfoundNumbers && !isFound;

        return _BoardCell(
          key: Key('board_cell_${tile.stepIndex}'),
          tile: tile,
          mode: activeBoard.mode,
          boardSide: effectiveSide,
          isFound: isFound,
          isWrong: isWrong,
          isHidden: isHidden,
          isLocked: isLocked,
          onTap: () => onCellTap(tile),
        );
      },
    );

    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(ignoring: isLocked || board == null, child: grid),
          // Solid opaque fixation dot at the exact 4-cell intersection on even
          // boards (4x4, 6x6). Odd boards keep the center numeral unobstructed.
          if (showFixationDot && !isLocked && isEvenBoard && board != null)
            IgnorePointer(
              child: ExcludeSemantics(
                child: Center(
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: palette.ink,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

double _tileBorderRadius(int boardSide) {
  return switch (boardSide) {
    <= 4 => 16.0,
    5 => 14.0,
    6 => 12.0,
    _ => 8.0,
  };
}

class _PlaceholderCell extends StatelessWidget {
  final int boardSide;

  const _PlaceholderCell({required this.boardSide});

  @override
  Widget build(BuildContext context) {
    final palette = FocusGridPalette.of(context);
    final radius = _tileBorderRadius(boardSide);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: palette.border, width: 2),
      ),
    );
  }
}

class _EmptyCell extends StatelessWidget {
  final int boardSide;

  const _EmptyCell({super.key, required this.boardSide});

  @override
  Widget build(BuildContext context) {
    final palette = FocusGridPalette.of(context);
    final radius = _tileBorderRadius(boardSide);

    return ExcludeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: palette.cardEmpty,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

class _BoardCell extends StatelessWidget {
  final GridTileItem tile;
  final GameMode mode;
  final int boardSide;
  final bool isFound;
  final bool isWrong;
  final bool isHidden;
  final bool isLocked;
  final VoidCallback onTap;

  const _BoardCell({
    super.key,
    required this.tile,
    required this.mode,
    required this.boardSide,
    required this.isFound,
    required this.isWrong,
    required this.isHidden,
    required this.isLocked,
    required this.onTap,
  });

  void _handlePointerDown(PointerDownEvent event) {
    if (isLocked || isFound) return;
    if (event.kind == PointerDeviceKind.mouse &&
        event.buttons != kPrimaryButton) {
      return;
    }
    onTap();
  }

  @override
  Widget build(BuildContext context) {
    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final modeAccent = GameModePresentation.forMode(mode).accentColor;
    final isSwitchMode = mode == GameMode.switchGrid;
    final isPrimarySwitchTile =
        isSwitchMode && tile.series == TileSeries.primary;

    final backgroundColor = switch ((isWrong, isFound)) {
      (true, _) => palette.error,
      (false, true) => palette.cardFound,
      (false, false) => palette.card,
    };

    final textColor = switch ((isWrong, isFound)) {
      (true, _) => palette.ink,
      (false, true) =>
        isPrimarySwitchTile
            ? modeAccent.withValues(alpha: 0.48)
            : isSwitchMode
            ? palette.ink.withValues(alpha: 0.25)
            : palette.inkFound,
      (false, false) => isPrimarySwitchTile ? modeAccent : palette.ink,
    };

    final borderColor = switch ((isWrong, isFound, isHidden)) {
      (true, _, _) => palette.error,
      (false, true, _) =>
        isPrimarySwitchTile
            ? modeAccent.withValues(alpha: 0.26)
            : palette.borderFound,
      (false, false, true) => modeAccent.withValues(alpha: 0.40),
      (false, false, false) =>
        isPrimarySwitchTile
            ? modeAccent.withValues(alpha: 0.42)
            : palette.border,
    };

    final radius = _tileBorderRadius(boardSide);
    final borderRadius = BorderRadius.circular(radius);

    final isInteractive = !isLocked && !isFound;

    final baseLabel = isSwitchMode
        ? '${tile.series == TileSeries.primary ? 'Blue' : 'White'} number ${tile.value}'
        : 'Number ${tile.value}';
    final semanticLabel = isHidden
        ? 'Hidden tile'
        : isFound
        ? '$baseLabel, found'
        : baseLabel;

    return Semantics(
      button: true,
      enabled: isInteractive,
      onTap: isInteractive ? onTap : null,
      label: semanticLabel,
      child: MouseRegion(
        cursor: isInteractive
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: isInteractive ? _handlePointerDown : null,
          child: AnimatedContainer(
            duration: reduceMotion
                ? Duration.zero
                : const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: borderRadius,
              border: Border.all(
                color: borderColor,
                width: isFound || boardSide >= 7 ? 1.5 : 2,
              ),
              boxShadow: isWrong
                  ? [
                      BoxShadow(
                        color: palette.errorGlow,
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ]
                  : null,
            ),
            child: isHidden
                ? null
                : Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: EdgeInsets.all(boardSide >= 7 ? 2 : 4),
                        child: Text(
                          '${tile.value}',
                          style: TextStyle(
                            fontSize: _fontSizeForSide(boardSide),
                            height: 1.05,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  double _fontSizeForSide(int side) {
    return switch (side) {
      <= 3 => 38,
      4 => 32,
      5 => 26,
      6 => 22,
      _ => 16,
    };
  }
}
