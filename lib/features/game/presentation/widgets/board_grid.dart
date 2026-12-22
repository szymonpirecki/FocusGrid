import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/board.dart';

/// Responsive square grid displaying all cells of a Schulte [Board]
/// in the high-contrast Terminal Wayfinding signage grammar.
///
/// When [board] is `null`, renders blank placeholder tiles of size [side]×[side]
/// so the upcoming board layout cannot be peeked before the player starts.
class BoardGrid extends StatelessWidget {
  final int side;
  final Board? board;
  final int? expectedNumber;
  final int? wrongNumber;
  final bool isLocked;
  final bool showFixationDot;
  final ValueChanged<int> onCellTap;

  const BoardGrid({
    super.key,
    required this.side,
    required this.board,
    required this.expectedNumber,
    required this.wrongNumber,
    required this.isLocked,
    required this.onCellTap,
    this.showFixationDot = true,
  });

  @override
  Widget build(BuildContext context) {
    final palette = FocusGridPalette.of(context);
    final effectiveSide = board?.side ?? side;
    final totalCells = effectiveSide * effectiveSide;
    final spacing = effectiveSide >= 6 ? 5.0 : 6.0;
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

        final value = activeBoard.values[index];
        final isFound = expectedNumber == null || value < expectedNumber!;
        final isWrong = wrongNumber == value;

        return _BoardCell(
          value: value,
          boardSide: effectiveSide,
          isFound: isFound,
          isWrong: isWrong,
          isLocked: isLocked,
          onTap: () => onCellTap(value),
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
    _ => 12.0,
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

class _BoardCell extends StatefulWidget {
  final int value;
  final int boardSide;
  final bool isFound;
  final bool isWrong;
  final bool isLocked;
  final VoidCallback onTap;

  const _BoardCell({
    required this.value,
    required this.boardSide,
    required this.isFound,
    required this.isWrong,
    required this.isLocked,
    required this.onTap,
  });

  @override
  State<_BoardCell> createState() => _BoardCellState();
}

class _BoardCellState extends State<_BoardCell> {
  bool _pressed = false;

  @override
  void didUpdateWidget(covariant _BoardCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((widget.isLocked || widget.isFound) && _pressed) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final backgroundColor = switch ((widget.isWrong, widget.isFound)) {
      (true, _) => palette.error,
      (false, true) => palette.cardFound,
      (false, false) => palette.card,
    };

    final textColor = switch ((widget.isWrong, widget.isFound)) {
      (true, _) => palette.ink,
      (false, true) => palette.inkFound,
      (false, false) => palette.ink,
    };

    final borderColor = switch ((widget.isWrong, widget.isFound)) {
      (true, _) => palette.error,
      (false, true) => palette.borderFound,
      (false, false) => palette.border,
    };

    final radius = _tileBorderRadius(widget.boardSide);
    final borderRadius = BorderRadius.circular(radius);

    final isInteractive = !widget.isLocked && !widget.isFound;

    return Semantics(
      button: true,
      enabled: isInteractive,
      label: widget.isFound
          ? 'Number ${widget.value}, found'
          : 'Number ${widget.value}',
      child: AnimatedScale(
        scale: _pressed && isInteractive && !reduceMotion ? 0.94 : 1.0,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 80),
        curve: Curves.easeOut,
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
              width: widget.isFound ? 1.5 : 2,
            ),
            boxShadow: widget.isWrong
                ? [
                    BoxShadow(
                      color: palette.errorGlow,
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: borderRadius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTapDown: isInteractive
                  ? (_) => setState(() => _pressed = true)
                  : null,
              onTapUp: isInteractive
                  ? (_) => setState(() => _pressed = false)
                  : null,
              onTapCancel: isInteractive
                  ? () => setState(() => _pressed = false)
                  : null,
              onTap: isInteractive ? widget.onTap : null,
              borderRadius: borderRadius,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Text(
                      '${widget.value}',
                      style: TextStyle(
                        fontSize: _fontSizeForSide(widget.boardSide),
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
      ),
    );
  }

  double _fontSizeForSide(int side) {
    return switch (side) {
      <= 3 => 38,
      4 => 32,
      5 => 26,
      _ => 22,
    };
  }
}
