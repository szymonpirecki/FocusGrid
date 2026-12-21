import 'dart:async';
import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/duration_formatter.dart';
import '../../../core/utils/web_modal_backdrop.dart';
import '../../stats/domain/best_times_repository.dart';
import '../../stats/domain/record_outcome.dart';
import '../domain/board.dart';
import '../domain/game_result.dart';
import '../domain/game_session.dart';
import '../domain/tap_result.dart';
import 'widgets/board_grid.dart';

/// Active Schulte table gameplay screen with an intermediate "Tap to start"
/// ready state over a blurred placeholder board.
///
/// The timer stays hidden during gameplay and starts only when the player
/// reveals the board.
class PlayScreen extends StatefulWidget {
  static const Duration readyTapBuffer = Duration(milliseconds: 150);
  static const Duration clickThroughGuard = Duration(milliseconds: 110);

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
  final FocusNode _keyboardFocusNode = FocusNode();

  late int _currentBoardSide;
  Board? _pendingInitialBoard;
  GameSession? _session;
  Timer? _readyBufferTimer;
  Timer? _inputGuardTimer;
  Timer? _lockoutTimer;
  bool _canStartFromReady = false;
  bool _inputGuardActive = false;
  int _sessionGeneration = 0;
  int? _wrongNumber;

  @override
  void initState() {
    super.initState();
    _currentBoardSide = widget.initialBoard?.side ?? widget.boardSide;
    _pendingInitialBoard = widget.initialBoard;
    _enterReadyState();
  }

  @override
  void dispose() {
    _readyBufferTimer?.cancel();
    _inputGuardTimer?.cancel();
    _lockoutTimer?.cancel();
    _keyboardFocusNode.dispose();
    setWebModalOpen(false);
    super.dispose();
  }

  bool get _isReady => _session == null;

  void _enterReadyState({int? side}) {
    _sessionGeneration++;
    _readyBufferTimer?.cancel();
    _inputGuardTimer?.cancel();
    _lockoutTimer?.cancel();

    if (side != null) {
      _currentBoardSide = side;
      _pendingInitialBoard = null;
    }

    _session = null;
    _wrongNumber = null;
    _inputGuardActive = false;
    _canStartFromReady = false;

    // Brief buffer prevents an accidental double-tap on "Zagraj" / restart
    // from skipping the ready screen.
    _readyBufferTimer = Timer(PlayScreen.readyTapBuffer, () {
      if (!mounted) return;
      _canStartFromReady = true;
    });
  }

  void _tryStartFromReady() {
    if (!_isReady || !_canStartFromReady) return;

    final board = _pendingInitialBoard ?? Board(side: _currentBoardSide);
    _pendingInitialBoard = null;

    _inputGuardTimer?.cancel();
    setState(() {
      _session = GameSession(
        board: board,
        elapsedClock: widget.elapsedClock,
        wallClock: widget.wallClock,
      );
      _wrongNumber = null;
      _inputGuardActive = true;
    });

    unawaited(HapticFeedback.selectionClick());

    // Prevent click-through onto the cell directly underneath the start tap.
    _inputGuardTimer = Timer(PlayScreen.clickThroughGuard, () {
      if (!mounted) return;
      setState(() {
        _inputGuardActive = false;
      });
    });
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (!_isReady || event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.space ||
        event.logicalKey == LogicalKeyboardKey.enter) {
      _tryStartFromReady();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _handleCellTap(int value) {
    final session = _session;
    if (session == null || _inputGuardActive) return;

    final outcome = session.tap(value);

    switch (outcome) {
      case TapResult.hit:
        unawaited(HapticFeedback.lightImpact());
        setState(() {
          _wrongNumber = null;
        });
      case TapResult.miss:
        unawaited(HapticFeedback.heavyImpact());
        _triggerLockout(session, value);
      case TapResult.finished:
        _lockoutTimer?.cancel();
        unawaited(HapticFeedback.mediumImpact());
        setState(() {
          _wrongNumber = null;
        });
        final result = session.result;
        if (result != null) {
          unawaited(_finishAndShowResult(result, _sessionGeneration));
        }
      case TapResult.ignored:
        break;
    }
  }

  void _triggerLockout(GameSession session, int value) {
    _lockoutTimer?.cancel();
    setState(() {
      _wrongNumber = value;
    });
    _lockoutTimer = Timer(session.lockoutDuration, () {
      if (!mounted) return;
      setState(() {
        _wrongNumber = null;
      });
    });
  }

  Future<void> _finishAndShowResult(GameResult result, int generation) async {
    final recordOutcome = await widget.bestTimesRepository?.recordResult(
      result,
    );
    if (!mounted || generation != _sessionGeneration) return;

    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    setWebModalOpen(true);
    int? nextSide;
    try {
      nextSide = await showGeneralDialog<int>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.transparent,
        transitionDuration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 200),
        pageBuilder: (context, _, _) => Stack(
          fit: StackFit.expand,
          children: [
            BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: ColoredBox(color: palette.barrier),
            ),
            Center(
              child: _GameResultDialog(
                result: result,
                recordOutcome: recordOutcome,
              ),
            ),
          ],
        ),
        transitionBuilder: (context, animation, _, child) {
          if (reduceMotion) return child;
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(opacity: curved, child: child);
        },
      );
    } finally {
      setWebModalOpen(false);
    }

    if (!mounted || generation != _sessionGeneration) return;
    if (nextSide != null) {
      setState(() {
        _enterReadyState(side: nextSide);
      });
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = FocusGridPalette.of(context);
    final session = _session;
    final expected = session?.expectedNumber;
    final isLocked = session?.isLocked ?? false;
    final isReady = _isReady;

    final playArea = LayoutBuilder(
      builder: (context, constraints) {
        final startFontSize = (constraints.maxWidth * 0.12).clamp(40.0, 56.0);
        final blurSigma = isReady ? 13.0 : 10.0;

        final boardStack = Stack(
          alignment: Alignment.center,
          children: [
            IgnorePointer(
              ignoring: isReady || isLocked || _inputGuardActive,
              child: ImageFiltered(
                enabled: isReady || isLocked,
                imageFilter: ImageFilter.blur(
                  sigmaX: blurSigma,
                  sigmaY: blurSigma,
                ),
                child: BoardGrid(
                  side: _currentBoardSide,
                  board: session?.board,
                  expectedNumber: expected,
                  wrongNumber: _wrongNumber,
                  isLocked: isLocked || _inputGuardActive,
                  showFixationDot: !isReady,
                  onCellTap: _handleCellTap,
                ),
              ),
            ),
            if (isReady)
              IgnorePointer(
                child: ExcludeSemantics(
                  child: Text(
                    'START',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: startFontSize,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      letterSpacing: 2.0,
                      color: palette.ink,
                    ),
                  ),
                ),
              ),
          ],
        );

        final content = Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: boardStack),
                  const SizedBox(height: 26),
                  SizedBox(
                    height: 24,
                    child: isReady
                        ? IgnorePointer(
                            child: ExcludeSemantics(
                              child: Text(
                                'Dotknij w dowolnym miejscu',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w500,
                                  height: 1.2,
                                  color: palette.ink,
                                ),
                              ),
                            ),
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        );

        return Stack(
          fit: StackFit.expand,
          children: [
            content,
            if (isReady)
              Positioned.fill(
                child: Semantics(
                  button: true,
                  label:
                      'Start. Dotknij w dowolnym miejscu, aby rozpocząć grę.',
                  onTap: _tryStartFromReady,
                  child: GestureDetector(
                    key: const Key('ready_tap_overlay'),
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (_) => _tryStartFromReady(),
                  ),
                ),
              ),
            if (isLocked)
              Positioned.fill(
                child: Semantics(
                  liveRegion: true,
                  label: 'Błąd, plansza zablokowana na 1 sekundę',
                  child: ColoredBox(color: palette.error.withAlpha(56)),
                ),
              ),
          ],
        );
      },
    );

    return Scaffold(
      backgroundColor: palette.ground,
      body: Focus(
        focusNode: _keyboardFocusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PlayTopBar(
              boardSide: _currentBoardSide,
              expectedNumber: isReady ? null : expected,
              showReset: !isReady,
              onBackTap: () => Navigator.of(context).pop(),
              onResetTap: () {
                setState(() {
                  _enterReadyState();
                });
              },
            ),
            Expanded(child: SafeArea(top: false, child: playArea)),
          ],
        ),
      ),
    );
  }
}

/// Native-feeling black top bar stretching under the status bar.
/// Stays crisp and legible even during a wrong-tap lockout.
class _PlayTopBar extends StatelessWidget {
  final int boardSide;
  final int? expectedNumber;
  final bool showReset;
  final VoidCallback onBackTap;
  final VoidCallback onResetTap;

  const _PlayTopBar({
    required this.boardSide,
    required this.expectedNumber,
    required this.showReset,
    required this.onBackTap,
    required this.onResetTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);

    return ColoredBox(
      color: palette.headerBg,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Menu główne',
                  onPressed: onBackTap,
                  color: palette.headerInk,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$boardSide×$boardSide',
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: palette.headerInk,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (expectedNumber != null) ...[
                        const SizedBox(width: 10),
                        Semantics(
                          label: 'Szukasz: $expectedNumber',
                          excludeSemantics: true,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: palette.headerAccent,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'SZUKASZ:',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: palette.headerBg,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                SizedBox(
                                  width: 24,
                                  child: Text(
                                    '$expectedNumber',
                                    key: const Key('target_number_value'),
                                    textAlign: TextAlign.right,
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: palette.headerBg,
                                          fontWeight: FontWeight.w800,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (showReset)
                  IconButton(
                    tooltip: 'Nowa plansza',
                    onPressed: onResetTap,
                    color: palette.headerInk,
                    icon: const Icon(Icons.refresh_rounded),
                  )
                else
                  const SizedBox(width: 48),
              ],
            ),
          ),
        ),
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
    final normalizedResult = normalizeToDeciseconds(result.elapsed);
    final avgPace = formatAveragePace(
      normalizedResult,
      result.boardSide * result.boardSide,
    );

    return Dialog(
      backgroundColor: palette.card,
      surfaceTintColor: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: palette.border, width: 2),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                formatElapsed(normalizedResult),
                textAlign: TextAlign.center,
                style: theme.textTheme.displayMedium?.copyWith(
                  height: 1.08,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.6,
                  color: palette.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 12),
              if (recordOutcome != null) ...[
                _RecordStatusBanner(
                  elapsed: normalizedResult,
                  outcome: recordOutcome!,
                ),
                const SizedBox(height: 8),
              ],
              Text(
                'Średnio: $avgPace / liczbę',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: palette.inkMuted,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 24),
              _PlayAgainButton(
                boardSide: result.boardSide,
                onPressed: () => Navigator.of(context).pop(result.boardSide),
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
                        child: Text(
                          '${otherSides[i]}×${otherSides[i]}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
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
      ),
    );
  }
}

/// Primary restart CTA matching HomeScreen's black button + yellow square icon.
class _PlayAgainButton extends StatelessWidget {
  final int boardSide;
  final VoidCallback onPressed;

  const _PlayAgainButton({required this.boardSide, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final borderRadius = BorderRadius.circular(8);

    return Semantics(
      button: true,
      label: 'Zagraj ponownie ($boardSide×$boardSide)',
      child: Material(
        color: palette.accent,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          borderRadius: borderRadius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: palette.ground,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.refresh_rounded,
                    size: 19,
                    color: palette.ink,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Zagraj ponownie ($boardSide×$boardSide)',
                    style: theme.textTheme.titleSmall?.copyWith(
                      height: 1.1,
                      color: palette.onAccent,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordStatusBanner extends StatelessWidget {
  final Duration elapsed;
  final RecordOutcome outcome;

  const _RecordStatusBanner({required this.elapsed, required this.outcome});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);

    if (outcome.isNewRecord) {
      final previousBest = outcome.previousBest;
      final displayDelta = previousBest == null
          ? null
          : elapsed - normalizeToDeciseconds(previousBest);
      final label = displayDelta == null || displayDelta == Duration.zero
          ? '★ NOWY REKORD!'
          : '★ NOWY REKORD! (${formatDeltaSeconds(displayDelta)})';

      return Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: palette.ground,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: palette.border, width: 2),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelLarge?.copyWith(
              color: palette.ink,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      );
    }

    final normalizedBest = normalizeToDeciseconds(outcome.bestTime);
    final delta = elapsed - normalizedBest;
    final text = delta <= Duration.zero
        ? 'Wyrównany rekord (${formatElapsed(normalizedBest)})'
        : '${formatDeltaSeconds(delta)} do rekordu (${formatElapsed(normalizedBest)})';

    return Text(
      text,
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: palette.ink,
        fontWeight: FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
