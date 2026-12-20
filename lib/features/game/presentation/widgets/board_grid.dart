import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../domain/board.dart';

/// Responsive square grid displaying all cells of a Schulte [Board].
///
/// When [isLocked] is true, interactions are blocked, the board is blurred,
/// and a brief penalty indicator is displayed.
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
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final spacing = board.side >= 6 ? 6.0 : 8.0;

    final grid = GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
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
          colorScheme: colorScheme,
          onTap: () => onCellTap(value),
        );
      },
    );

    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            IgnorePointer(
              ignoring: isLocked,
              child: ImageFiltered(
                enabled: isLocked,
                imageFilter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                child: grid,
              ),
            ),
            // Subtle central fixation dot supporting peripheral-vision training.
            if (!isLocked)
              IgnorePointer(
                child: Center(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withAlpha(110),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            if (isLocked)
              ColoredBox(
                color: colorScheme.error.withAlpha(24),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer.withAlpha(235),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: colorScheme.error),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_clock_rounded,
                          size: 18,
                          color: colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Błąd',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colorScheme.onErrorContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _BoardCell extends StatelessWidget {
  final int value;
  final int boardSide;
  final bool isFound;
  final bool isWrong;
  final ColorScheme colorScheme;
  final VoidCallback onTap;

  const _BoardCell({
    required this.value,
    required this.boardSide,
    required this.isFound,
    required this.isWrong,
    required this.colorScheme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final backgroundColor = switch ((isWrong, isFound)) {
      (true, _) => colorScheme.errorContainer,
      (false, true) => colorScheme.surfaceContainerHighest.withAlpha(110),
      (false, false) => colorScheme.surfaceContainerHigh,
    };

    final textColor = switch ((isWrong, isFound)) {
      (true, _) => colorScheme.onErrorContainer,
      (false, true) => colorScheme.onSurface.withAlpha(80),
      (false, false) => colorScheme.onSurface,
    };

    final borderColor = switch ((isWrong, isFound)) {
      (true, _) => colorScheme.error,
      (false, true) => colorScheme.outlineVariant.withAlpha(70),
      (false, false) => colorScheme.outlineVariant,
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: isWrong ? 2 : 1),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Text(
                '$value',
                style: TextStyle(
                  fontSize: _fontSizeForSide(boardSide),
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
      <= 3 => 36,
      4 => 30,
      5 => 26,
      _ => 22,
    };
  }
}
