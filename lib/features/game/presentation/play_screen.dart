import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../core/utils/duration_formatter.dart';
import '../domain/board.dart';
import '../domain/game_result.dart';
import '../domain/game_session.dart';
import '../domain/tap_result.dart';
import 'widgets/board_grid.dart';

/// Active Schulte table gameplay screen.
class PlayScreen extends StatefulWidget {
  final int boardSide;
  final Board? initialBoard;
  final Clock clock;

  const PlayScreen({
    super.key,
    required this.boardSide,
    this.initialBoard,
    this.clock = DateTime.now,
  });

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> {
  late GameSession _session;
  Timer? _ticker;
  Timer? _wrongHighlightTimer;
  int? _wrongNumber;

  @override
  void initState() {
    super.initState();
    _startNewSession(board: widget.initialBoard);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _wrongHighlightTimer?.cancel();
    super.dispose();
  }

  void _startNewSession({Board? board}) {
    _ticker?.cancel();
    _wrongHighlightTimer?.cancel();

    _session = GameSession(
      board: board ?? Board(side: widget.boardSide),
      clock: widget.clock,
    );
    _wrongNumber = null;

    _ticker = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || _session.isFinished) {
        _ticker?.cancel();
        return;
      }
      setState(() {});
    });
  }

  void _handleCellTap(int value) {
    final outcome = _session.tap(value);

    switch (outcome) {
      case TapResult.hit:
        unawaited(HapticFeedback.lightImpact());
        setState(() {
          _wrongNumber = null;
        });
      case TapResult.miss:
        unawaited(HapticFeedback.heavyImpact());
        _flashWrongCell(value);
      case TapResult.finished:
        _ticker?.cancel();
        unawaited(HapticFeedback.mediumImpact());
        setState(() {
          _wrongNumber = null;
        });
        final result = _session.result;
        if (result != null) {
          unawaited(_showResultDialog(result));
        }
      case TapResult.ignored:
        break;
    }
  }

  void _flashWrongCell(int value) {
    _wrongHighlightTimer?.cancel();
    setState(() {
      _wrongNumber = value;
    });
    _wrongHighlightTimer = Timer(const Duration(milliseconds: 220), () {
      if (!mounted) return;
      setState(() {
        _wrongNumber = null;
      });
    });
  }

  Future<void> _showResultDialog(GameResult result) async {
    final playAgain = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _GameResultDialog(result: result),
    );

    if (!mounted) return;
    if (playAgain == true) {
      setState(() {
        _startNewSession();
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final expected = _session.expectedNumber;

    return Scaffold(
      appBar: AppBar(
        title: Text('${_session.board.side}×${_session.board.side}'),
        actions: [
          IconButton(
            tooltip: 'Nowa plansza',
            onPressed: () {
              setState(() {
                _startNewSession();
              });
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                children: [
                  _GameHud(
                    expectedNumber: expected,
                    elapsed: _session.elapsed,
                    mistakes: _session.mistakes,
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: Center(
                      child: BoardGrid(
                        board: _session.board,
                        expectedNumber: expected,
                        wrongNumber: _wrongNumber,
                        onCellTap: _handleCellTap,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GameHud extends StatelessWidget {
  final int? expectedNumber;
  final Duration elapsed;
  final int mistakes;

  const _GameHud({
    required this.expectedNumber,
    required this.elapsed,
    required this.mistakes,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: _HudItem(
              label: 'Szukasz',
              value: expectedNumber?.toString() ?? '✓',
              highlight: true,
            ),
          ),
          Expanded(
            child: _HudItem(label: 'Czas', value: formatElapsed(elapsed)),
          ),
          Expanded(
            child: _HudItem(
              label: 'Błędy',
              value: '$mistakes',
              isWarning: mistakes > 0,
            ),
          ),
        ],
      ),
    );
  }
}

class _HudItem extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  final bool isWarning;

  const _HudItem({
    required this.label,
    required this.value,
    this.highlight = false,
    this.isWarning = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final valueColor = highlight
        ? colorScheme.primary
        : isWarning
        ? colorScheme.error
        : colorScheme.onSurface;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: valueColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _GameResultDialog extends StatelessWidget {
  final GameResult result;

  const _GameResultDialog({required this.result});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            formatElapsed(result.elapsed),
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: colorScheme.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _ResultStatChip(
                  label: 'Plansza',
                  value: '${result.boardSide}×${result.boardSide}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ResultStatChip(
                  label: 'Błędy',
                  value: '${result.mistakes}',
                  isWarning: result.mistakes > 0,
                ),
              ),
            ],
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.spaceBetween,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Zmień rozmiar'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            'Zagraj ponownie',
            style: theme.textTheme.labelLarge?.copyWith(
              color: colorScheme.onPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _ResultStatChip extends StatelessWidget {
  final String label;
  final String value;
  final bool isWarning;

  const _ResultStatChip({
    required this.label,
    required this.value,
    this.isWarning = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: isWarning ? colorScheme.error : colorScheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
