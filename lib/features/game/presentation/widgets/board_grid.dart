import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/board.dart';

/// Responsive square grid displaying all cells of a Schulte [Board].
class BoardGrid extends StatelessWidget {
  final Board board;
  final int? expectedNumber;
  final int? wrongNumber;
  final bool isLocked;
  final ValueChanged<int> onCellTap;

  const BoardGrid({
    super.key,
    required this.board,
    required this.expectedNumber,
    required this.wrongNumber,
    required this.isLocked,
    required this.onCellTap,
  });

  @override
  Widget build(BuildContext context) {
    final spacing = board.side >= 6 ? 7.0 : 10.0;

    final grid = GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(2),
      itemCount: board.size,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: board.side,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
      ),
      itemBuilder: (context, index) {
        final value = board.values[index];
        final isFound = expectedNumber == null || value < expectedNumber!;
        final isWrong = wrongNumber == value;

        return _BoardCell(
          value: value,
          boardSide: board.side,
          isFound: isFound,
          isWrong: isWrong,
          onTap: () => onCellTap(value),
        );
      },
    );

    return AspectRatio(
      aspectRatio: 1,
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(ignoring: isLocked, child: grid),
          // Subtle central fixation dot supporting peripheral-vision training.
          if (!isLocked)
            IgnorePointer(
              child: Center(
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: PaperZenColors.accent.withAlpha(115),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BoardCell extends StatefulWidget {
  final int value;
  final int boardSide;
  final bool isFound;
  final bool isWrong;
  final VoidCallback onTap;

  const _BoardCell({
    required this.value,
    required this.boardSide,
    required this.isFound,
    required this.isWrong,
    required this.onTap,
  });

  @override
  State<_BoardCell> createState() => _BoardCellState();
}

class _BoardCellState extends State<_BoardCell> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = switch ((widget.isWrong, widget.isFound)) {
      (true, _) => const Color(0xFFFCE8E6),
      (false, true) => PaperZenColors.cardFound,
      (false, false) => PaperZenColors.card,
    };

    final textColor = switch ((widget.isWrong, widget.isFound)) {
      (true, _) => PaperZenColors.error,
      (false, true) => PaperZenColors.inkFaded,
      (false, false) => PaperZenColors.ink,
    };

    final borderColor = switch ((widget.isWrong, widget.isFound)) {
      (true, _) => PaperZenColors.error,
      (false, true) => PaperZenColors.borderSubtle,
      (false, false) => PaperZenColors.border,
    };

    final radius = widget.boardSide >= 6 ? 10.0 : 14.0;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: borderColor,
              width: widget.isWrong ? 1.8 : 1,
            ),
            boxShadow: widget.isFound || _pressed
                ? const []
                : const [
                    BoxShadow(
                      color: PaperZenColors.shadow,
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Text(
                '${widget.value}',
                style: TextStyle(
                  fontSize: _fontSizeForSide(widget.boardSide),
                  fontWeight: FontWeight.w700,
                  color: textColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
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
      5 => 27,
      _ => 22,
    };
  }
}
