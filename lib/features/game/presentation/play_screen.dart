import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/duration_formatter.dart';
import '../../stats/domain/best_times_repository.dart';
import '../../stats/domain/record_outcome.dart';
import '../domain/board.dart';
import '../domain/game_result.dart';
import '../domain/game_session.dart';
import '../domain/tap_result.dart';
import 'widgets/board_grid.dart';

/// Active Schulte table gameplay screen.
class PlayScreen extends StatefulWidget {
  final int boardSide;
  final Board? initialBoard;
  final ElapsedClock? elapsedClock;
  final Clock wallClock;
  final BestTimesRepository? bestTimesRepository;

  const PlayScreen({
    super.key,
    required this.boardSide,
    this.initialBoard,
    this.elapsedClock,
    this.wallClock = DateTime.now,
    this.bestTimesRepository,
  });

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> {
  late int _currentBoardSide;
  late GameSession _session;
  final ValueNotifier<Duration> _elapsedNotifier = ValueNotifier<Duration>(
    Duration.zero,
  );
  Timer? _ticker;
  Timer? _lockoutTimer;
  int? _wrongNumber;

  @override
  void initState() {
    super.initState();
    _currentBoardSide = widget.initialBoard?.side ?? widget.boardSide;
    _startNewSession(board: widget.initialBoard);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _lockoutTimer?.cancel();
    _elapsedNotifier.dispose();
    super.dispose();
  }

  void _startNewSession({Board? board, int? side}) {
    _ticker?.cancel();
    _lockoutTimer?.cancel();

    if (side != null) {
      _currentBoardSide = side;
    }

    _session = GameSession(
      board: board ?? Board(side: _currentBoardSide),
      elapsedClock: widget.elapsedClock,
      wallClock: widget.wallClock,
    );
    _wrongNumber = null;
    _elapsedNotifier.value = _session.elapsed;

    _ticker = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || _session.isFinished) {
        _ticker?.cancel();
        return;
      }
      _elapsedNotifier.value = _session.elapsed;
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
        _triggerLockout(value);
      case TapResult.finished:
        _ticker?.cancel();
        _lockoutTimer?.cancel();
        _elapsedNotifier.value = _session.elapsed;
        unawaited(HapticFeedback.mediumImpact());
        setState(() {
          _wrongNumber = null;
        });
        final result = _session.result;
        if (result != null) {
          unawaited(_finishAndShowResult(result));
        }
      case TapResult.ignored:
        break;
    }
  }

  void _triggerLockout(int value) {
    _lockoutTimer?.cancel();
    setState(() {
      _wrongNumber = value;
    });
    _lockoutTimer = Timer(_session.lockoutDuration, () {
      if (!mounted) return;
      setState(() {
        _wrongNumber = null;
      });
    });
  }

  Future<void> _finishAndShowResult(GameResult result) async {
    final recordOutcome = await widget.bestTimesRepository?.recordResult(
      result,
    );
    if (!mounted) return;

    final nextSide = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (context) =>
          _GameResultDialog(result: result, recordOutcome: recordOutcome),
    );

    if (!mounted) return;
    if (nextSide != null) {
      setState(() {
        _startNewSession(side: nextSide);
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final expected = _session.expectedNumber;
    final isLocked = _session.isLocked;

    final screen = Scaffold(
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
                    elapsedListenable: _elapsedNotifier,
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: Center(
                      child: BoardGrid(
                        board: _session.board,
                        expectedNumber: expected,
                        wrongNumber: _wrongNumber,
                        isLocked: isLocked,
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

    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          ignoring: isLocked,
          child: ImageFiltered(
            enabled: isLocked,
            imageFilter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: screen,
          ),
        ),
        if (isLocked)
          ColoredBox(
            color: colorScheme.error.withAlpha(36),
            child: Center(
              child: Text(
                'Błąd',
                style: theme.textTheme.displayLarge?.copyWith(
                  color: colorScheme.error,
                  fontWeight: FontWeight.w900,
                  decoration: TextDecoration.none,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _GameHud extends StatelessWidget {
  final int? expectedNumber;
  final ValueListenable<Duration> elapsedListenable;

  const _GameHud({
    required this.expectedNumber,
    required this.elapsedListenable,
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
            child: ValueListenableBuilder<Duration>(
              valueListenable: elapsedListenable,
              builder: (context, elapsed, _) {
                return _HudItem(label: 'Czas', value: formatElapsed(elapsed));
              },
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

  const _HudItem({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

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
            color: highlight ? colorScheme.primary : colorScheme.onSurface,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _GameResultDialog extends StatelessWidget {
  final GameResult result;
  final RecordOutcome? recordOutcome;

  const _GameResultDialog({required this.result, required this.recordOutcome});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final otherSides = Board.standardSides
        .where((side) => side != result.boardSide)
        .take(3)
        .toList();

    return AlertDialog(
      contentPadding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            formatElapsed(result.elapsed),
            textAlign: TextAlign.center,
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w800,
              color: colorScheme.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (recordOutcome != null) ...[
            const SizedBox(height: 10),
            _RecordStatusBanner(outcome: recordOutcome!),
          ],
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).pop(result.boardSide),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            icon: const Icon(Icons.replay_rounded),
            label: Text(
              'Zagraj ponownie (${result.boardSide}×${result.boardSide})',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < otherSides.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(otherSides[i]),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text('${otherSides[i]}×${otherSides[i]}'),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Menu główne'),
          ),
        ],
      ),
    );
  }
}

class _RecordStatusBanner extends StatelessWidget {
  final RecordOutcome outcome;

  const _RecordStatusBanner({required this.outcome});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (outcome.isNewRecord) {
      final label = outcome.isFirstRecord
          ? 'Pierwszy rekord!'
          : 'Nowy rekord! (${formatDeltaSeconds(outcome.delta!)})';

      return Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.emoji_events_rounded,
                size: 16,
                color: colorScheme.onPrimaryContainer,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final delta = outcome.delta ?? Duration.zero;
    final text = delta == Duration.zero
        ? 'Wyrównany rekord (${formatElapsed(outcome.bestTime)})'
        : '${formatDeltaSeconds(delta)} do rekordu (${formatElapsed(outcome.bestTime)})';

    return Text(
      text,
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: colorScheme.onSurfaceVariant,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
