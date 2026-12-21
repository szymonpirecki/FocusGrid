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

/// Active Schulte table gameplay screen in the Terminal Wayfinding layout:
/// black top decision band with monumental target number & stopwatch,
/// yellow field with 2px-bordered grid, and thumb-zone bottom control strip.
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
  Duration? _currentBestTime;
  int _bestLoadGeneration = 0;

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

  Future<void> _loadBestTime(int side) async {
    final repo = widget.bestTimesRepository;
    if (repo == null) return;
    final generation = ++_bestLoadGeneration;
    final best = await repo.getBestTime(side);
    if (!mounted || generation != _bestLoadGeneration) return;
    setState(() {
      _currentBestTime = best;
    });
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
    unawaited(_loadBestTime(_currentBoardSide));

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
    if (recordOutcome != null) {
      setState(() {
        _currentBestTime = recordOutcome.bestTime;
      });
    }

    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final nextSide = await showGeneralDialog<int>(
      context: context,
      barrierDismissible: false,
      barrierColor: palette.barrier,
      transitionDuration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 200),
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
      backgroundColor: palette.ground,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _WayfindingHeaderBand(
            boardSide: _session.board.side,
            expectedNumber: expected,
            elapsedListenable: _elapsedNotifier,
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                    child: Column(
                      children: [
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
                        const SizedBox(height: 14),
                        _BottomControlStrip(
                          bestTime: _currentBestTime,
                          onMenuTap: () => Navigator.of(context).pop(),
                          onResetTap: () {
                            setState(() {
                              _startNewSession();
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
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
            child: ColoredBox(color: palette.error.withAlpha(56)),
          ),
      ],
    );
  }
}

class _WayfindingHeaderBand extends StatelessWidget {
  final int boardSide;
  final int? expectedNumber;
  final ValueListenable<Duration> elapsedListenable;

  const _WayfindingHeaderBand({
    required this.boardSide,
    required this.expectedNumber,
    required this.elapsedListenable,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final targetDisplay = expectedNumber == null
        ? '✓'
        : expectedNumber!.toString().padLeft(2, '0');

    return ColoredBox(
      color: palette.headerBg,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: palette.headerAccent,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'SZUKASZ · $boardSide×$boardSide',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: palette.headerBg,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.9,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          targetDisplay,
                          style: theme.textTheme.displayMedium?.copyWith(
                            color: palette.headerInk,
                            fontWeight: FontWeight.w900,
                            height: 1.0,
                            letterSpacing: -1.0,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'CZAS',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: palette.headerMuted,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ValueListenableBuilder<Duration>(
                        valueListenable: elapsedListenable,
                        builder: (context, elapsed, _) {
                          return Text(
                            formatElapsed(elapsed),
                            style: theme.textTheme.headlineMedium?.copyWith(
                              color: palette.headerAccent,
                              fontWeight: FontWeight.w900,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomControlStrip extends StatelessWidget {
  final Duration? bestTime;
  final VoidCallback onMenuTap;
  final VoidCallback onResetTap;

  const _BottomControlStrip({
    required this.bestTime,
    required this.onMenuTap,
    required this.onResetTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);

    return Container(
      padding: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: palette.border, width: 2)),
      ),
      child: Row(
        children: [
          TextButton.icon(
            onPressed: onMenuTap,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              foregroundColor: palette.ink,
            ),
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: Text(
              'MENU',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
                color: palette.ink,
              ),
            ),
          ),
          Expanded(
            child: Text(
              bestTime != null ? 'PB ${formatElapsed(bestTime!)}' : 'FOCUSGRID',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: palette.inkMuted,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          TextButton.icon(
            onPressed: onResetTap,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              foregroundColor: palette.ink,
            ),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(
              'NOWA',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w900,
                letterSpacing: 0.6,
                color: palette.ink,
              ),
            ),
          ),
        ],
      ),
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
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: palette.border, width: 2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Black departure-board result header.
            ColoredBox(
              color: palette.headerBg,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 22),
                child: Column(
                  children: [
                    Text(
                      formatElapsed(result.elapsed),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.0,
                        color: palette.headerAccent,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (recordOutcome != null) ...[
                      const SizedBox(height: 10),
                      _RecordStatusBanner(outcome: recordOutcome!),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: () =>
                        Navigator.of(context).pop(result.boardSide),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    icon: const Icon(Icons.replay_rounded),
                    label: Text(
                      'Zagraj ponownie (${result.boardSide}×${result.boardSide})',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(height: 10),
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
                            child: Text(
                              '${otherSides[i]}×${otherSides[i]}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text(
                      'Menu główne',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ],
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: palette.headerAccent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.emoji_events_rounded,
                size: 16,
                color: palette.headerBg,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: palette.headerBg,
                    fontWeight: FontWeight.w900,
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
        color: palette.headerMuted,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
