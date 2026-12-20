import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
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

    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final nextSide = await showGeneralDialog<int>(
      context: context,
      barrierDismissible: false,
      barrierColor: palette.barrier,
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
      pageBuilder: (context, _, _) =>
          _GameResultDialog(result: result, recordOutcome: recordOutcome),
      transitionBuilder: (context, animation, _, child) {
        if (reduceMotion) return child;
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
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
    final palette = FocusGridPalette.of(context);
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
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              child: Column(
                children: [
                  _GameHud(
                    expectedNumber: expected,
                    elapsedListenable: _elapsedNotifier,
                  ),
                  const SizedBox(height: 22),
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
          Semantics(
            liveRegion: true,
            label: 'Błąd, plansza zablokowana na 1 sekundę',
            child: ColoredBox(color: palette.error.withAlpha(48)),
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
    final palette = FocusGridPalette.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
        boxShadow: [
          BoxShadow(
            color: palette.shadow,
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _HudItem(
                label: 'Szukasz',
                value: expectedNumber?.toString() ?? '✓',
                highlight: true,
              ),
            ),
            VerticalDivider(
              width: 24,
              thickness: 1,
              color: palette.borderSubtle,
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
    final palette = FocusGridPalette.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            letterSpacing: 1.0,
            fontWeight: FontWeight.w600,
            color: palette.inkMuted,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: highlight ? palette.accent : palette.ink,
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
    final palette = FocusGridPalette.of(context);
    final otherSides = Board.standardSides
        .where((side) => side != result.boardSide)
        .take(3)
        .toList();

    return Dialog(
      backgroundColor: palette.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: palette.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 30, 24, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                formatElapsed(result.elapsed),
                textAlign: TextAlign.center,
                style: theme.textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.0,
                  color: palette.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (recordOutcome != null) ...[
                const SizedBox(height: 12),
                _RecordStatusBanner(outcome: recordOutcome!),
              ],
              const SizedBox(height: 26),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(result.boardSide),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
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
                        onPressed: () =>
                            Navigator.of(context).pop(otherSides[i]),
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
        ),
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
    final palette = FocusGridPalette.of(context);

    if (outcome.isNewRecord) {
      final label = outcome.isFirstRecord
          ? 'Pierwszy rekord!'
          : 'Nowy rekord! (${formatDeltaSeconds(outcome.delta!)})';

      return Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: palette.goldSoft,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: palette.goldBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.emoji_events_rounded, size: 16, color: palette.gold),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: palette.ink,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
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
        color: palette.inkMuted,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
