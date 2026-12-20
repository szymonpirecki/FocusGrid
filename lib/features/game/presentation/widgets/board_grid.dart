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
    final palette = FocusGridPalette.of(context);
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
          IgnorePointer(ignoring: isLocked, child: grid),
          // Subtle central fixation dot supporting peripheral-vision training.
          if (!isLocked)
            IgnorePointer(
              child: ExcludeSemantics(
                child: Center(
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: palette.accent.withAlpha(115),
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
  Widget build(BuildContext context) {
    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final backgroundColor = switch ((widget.isWrong, widget.isFound)) {
      (true, _) => palette.errorSoft,
      (false, true) => palette.cardFound,
      (false, false) => palette.card,
    };

    final textColor = switch ((widget.isWrong, widget.isFound)) {
      (true, _) => palette.error,
      (false, true) => palette.inkFaded,
      (false, false) => palette.ink,
    };

    final borderColor = switch ((widget.isWrong, widget.isFound)) {
      (true, _) => palette.error,
      (false, true) => palette.borderSubtle,
      (false, false) => palette.border,
    };

    final radius = widget.boardSide >= 6 ? 10.0 : 14.0;
    final borderRadius = BorderRadius.circular(radius);

    return Semantics(
      button: true,
      enabled: !widget.isLocked,
      label: widget.isFound
          ? 'Liczba ${widget.value}, znaleziona'
          : 'Liczba ${widget.value}',
      child: AnimatedScale(
        scale: _pressed && !reduceMotion ? 0.94 : 1.0,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: borderRadius,
            border: Border.all(
              color: borderColor,
              width: widget.isWrong ? 1.8 : 1,
            ),
            boxShadow: widget.isFound || _pressed
                ? const []
                : [
                    BoxShadow(
                      color: palette.shadow,
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            borderRadius: borderRadius,
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              onTap: widget.onTap,
              borderRadius: borderRadius,
              child: Center(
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
