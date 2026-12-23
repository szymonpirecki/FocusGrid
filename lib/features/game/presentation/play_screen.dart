import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/feedback/game_feedback_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/duration_formatter.dart';
import '../../../core/utils/web_modal_backdrop.dart';
import '../../stats/domain/best_times_repository.dart';
import '../../stats/domain/record_outcome.dart';
import '../domain/board.dart';
import '../domain/game_mode.dart';
import '../domain/game_result.dart';
import '../domain/game_session.dart';
import '../domain/grid_tile_item.dart';
import '../domain/tap_result.dart';
import 'game_mode_presentation.dart';
import 'widgets/board_grid.dart';
import 'widgets/wayfinding_grid_pictogram.dart';

/// Active Schulte table gameplay screen with an intermediate "Tap to start"
/// ready state over a blurred placeholder board.
///
/// The timer stays hidden during gameplay and starts only when the player
/// reveals the board.
class PlayScreen extends StatefulWidget {
  static const Duration readyTapBuffer = Duration(milliseconds: 150);
  static const Duration clickThroughGuard = Duration(milliseconds: 110);
  static const Duration lockoutHapticInterval = Duration(milliseconds: 90);

  final int boardSide;
  final GameMode mode;
  final Board? initialBoard;
  final ElapsedClock? elapsedClock;
  final Clock wallClock;
  final BestTimesRepository? bestTimesRepository;
  final GameFeedbackController? feedbackController;

  const PlayScreen({
    super.key,
    required this.boardSide,
    this.mode = GameMode.schulte,
    this.initialBoard,
    this.elapsedClock,
    this.wallClock = DateTime.now,
    this.bestTimesRepository,
    this.feedbackController,
  });

  @override
  State<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends State<PlayScreen> {
  final FocusNode _keyboardFocusNode = FocusNode();

  late int _currentBoardSide;
  late GameMode _currentMode;
  Board? _pendingInitialBoard;
  GameSession? _session;
  Timer? _readyBufferTimer;
  Timer? _inputGuardTimer;
  Timer? _lockoutTimer;
  Timer? _revealTimer;
  Timer? _lockoutHapticTimer;
  bool _canStartFromReady = false;
  bool _inputGuardActive = false;
  int _sessionGeneration = 0;
  int _bestTimeLoadGeneration = 0;
  Duration? _bestTime;
  int? _wrongStepIndex;

  @override
  void initState() {
    super.initState();
    _currentBoardSide = widget.initialBoard?.side ?? widget.boardSide;
    _currentMode = widget.initialBoard?.mode ?? widget.mode;
    _pendingInitialBoard = widget.initialBoard;
    _enterReadyState();
  }

  @override
  void dispose() {
    _readyBufferTimer?.cancel();
    _inputGuardTimer?.cancel();
    _lockoutTimer?.cancel();
    _revealTimer?.cancel();
    _lockoutHapticTimer?.cancel();
    widget.feedbackController?.onLockoutVibrationStop();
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
    _revealTimer?.cancel();
    _lockoutHapticTimer?.cancel();
    widget.feedbackController?.onLockoutVibrationStop();

    if (side != null) {
      if (side != _currentBoardSide) {
        _bestTime = null;
      }
      _currentBoardSide = side;
      _pendingInitialBoard = null;
    }

    _session = null;
    _wrongStepIndex = null;
    _inputGuardActive = false;
    _canStartFromReady = false;

    unawaited(_loadBestTime(_currentBoardSide));

    // Brief buffer prevents an accidental double-tap on "Zagraj" / restart
    // from skipping the ready screen.
    _readyBufferTimer = Timer(PlayScreen.readyTapBuffer, () {
      if (!mounted) return;
      _canStartFromReady = true;
    });
  }

  Future<void> _loadBestTime(int side) async {
    final repository = widget.bestTimesRepository;
    if (repository == null) return;

    final generation = ++_bestTimeLoadGeneration;
    Duration? best;
    try {
      best = await repository.getBestTime(side, mode: _currentMode);
    } on Object {
      best = null;
    }
    if (!mounted ||
        generation != _bestTimeLoadGeneration ||
        side != _currentBoardSide) {
      return;
    }
    if (_bestTime != best) {
      setState(() {
        _bestTime = best;
      });
    }
  }

  void _tryStartFromReady() {
    if (!_isReady || !_canStartFromReady) return;

    final board =
        _pendingInitialBoard ??
        Board(side: _currentBoardSide, mode: _currentMode);
    _pendingInitialBoard = null;

    _inputGuardTimer?.cancel();
    setState(() {
      _session = GameSession(
        board: board,
        elapsedClock: widget.elapsedClock,
        wallClock: widget.wallClock,
      );
      _wrongStepIndex = null;
      _inputGuardActive = true;
    });

    final feedback = widget.feedbackController;
    if (feedback != null) {
      feedback.onRoundStart();
    } else {
      unawaited(HapticFeedback.selectionClick());
    }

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

  void _handleCellTap(GridTileItem tile) {
    final session = _session;
    if (session == null || _inputGuardActive) return;

    final outcome = session.tapTile(tile);

    final feedback = widget.feedbackController;

    switch (outcome) {
      case TapResult.hit:
        if (feedback != null) {
          feedback.onHit();
        } else {
          unawaited(HapticFeedback.lightImpact());
        }
        setState(() {
          _wrongStepIndex = null;
        });
      case TapResult.miss:
        if (feedback != null) {
          feedback.onMiss();
        } else {
          unawaited(HapticFeedback.heavyImpact());
        }
        _triggerLockout(session, tile.stepIndex);
      case TapResult.finished:
        _lockoutTimer?.cancel();
        _revealTimer?.cancel();
        _lockoutHapticTimer?.cancel();
        widget.feedbackController?.onLockoutVibrationStop();
        if (feedback != null) {
          feedback.onFinalTileTap();
        } else {
          unawaited(HapticFeedback.mediumImpact());
        }
        setState(() {
          _wrongStepIndex = null;
        });
        final result = session.result;
        if (result != null) {
          unawaited(_finishAndShowResult(result, _sessionGeneration));
        }
      case TapResult.ignored:
        break;
    }
  }

  void _triggerLockout(GameSession session, int stepIndex) {
    _lockoutTimer?.cancel();
    _revealTimer?.cancel();
    _lockoutHapticTimer?.cancel();
    setState(() {
      _wrongStepIndex = stepIndex;
    });
    widget.feedbackController?.onLockoutVibrationStart(session.lockoutDuration);
    if (!kIsWeb) {
      _lockoutHapticTimer = Timer.periodic(PlayScreen.lockoutHapticInterval, (
        timer,
      ) {
        if (!mounted || _session != session || !session.isLocked) {
          timer.cancel();
          return;
        }
        final feedback = widget.feedbackController;
        if (feedback != null) {
          feedback.onLockoutPulse();
        } else {
          unawaited(HapticFeedback.heavyImpact());
        }
      });
    }
    if (session.remainingReveal > Duration.zero) {
      _scheduleRevealClear(session, session.remainingReveal);
    }
    _scheduleLockoutClear(session, session.remainingLockout);
  }

  void _scheduleRevealClear(GameSession session, Duration delay) {
    _revealTimer?.cancel();
    _revealTimer = Timer(delay, () {
      if (!mounted || _session != session) return;
      final remaining = session.remainingReveal;
      if (remaining > Duration.zero) {
        _scheduleRevealClear(session, remaining);
        return;
      }
      setState(() {});
    });
  }

  void _scheduleLockoutClear(GameSession session, Duration delay) {
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer(delay, () {
      if (!mounted || _session != session) return;
      final remaining = session.remainingLockout;
      if (remaining > Duration.zero) {
        // Timer can fire slightly ahead of the monotonic clock; retry until
        // the lockout has truly elapsed so the blur never gets stuck.
        _scheduleLockoutClear(session, remaining);
        return;
      }
      _lockoutHapticTimer?.cancel();
      widget.feedbackController?.onLockoutVibrationStop();
      setState(() {
        _wrongStepIndex = null;
      });
    });
  }

  Future<void> _finishAndShowResult(GameResult result, int generation) async {
    RecordOutcome? recordOutcome;
    try {
      recordOutcome = await widget.bestTimesRepository?.recordResult(result);
    } on Object {
      // Storage errors (e.g. private browsing / quota exceeded) must not block
      // showing the player's result dialog.
      recordOutcome = null;
    }
    if (!mounted || generation != _sessionGeneration) return;
    if (recordOutcome?.isNewRecord ?? false) {
      widget.feedbackController?.onNewBest();
    }
    if (recordOutcome != null && _bestTime != recordOutcome.bestTime) {
      setState(() {
        _bestTime = recordOutcome!.bestTime;
      });
    }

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
    final expectedTile = session?.expectedTile;
    final expectedStepIndex = session?.expectedStepIndex;
    final isLocked = session?.isLocked ?? false;
    final isReady = _isReady;
    final totalTargets =
        session?.board.targetCount ??
        _currentMode.targetCountForSide(_currentBoardSide);
    final foundCount = session?.foundCount ?? 0;
    final blurOnLockout = _currentMode != GameMode.ghost;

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
                enabled: isReady || (isLocked && blurOnLockout),
                imageFilter: ImageFilter.blur(
                  sigmaX: blurSigma,
                  sigmaY: blurSigma,
                ),
                child: BoardGrid(
                  side: _currentBoardSide,
                  board: session?.board,
                  expectedStepIndex: expectedStepIndex,
                  wrongStepIndex: _wrongStepIndex,
                  isLocked: isLocked || _inputGuardActive,
                  hideUnfoundNumbers:
                      session?.shouldHideUnfoundNumbers ?? false,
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
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                      letterSpacing: 1.6,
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: boardStack),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 24,
                    child: isReady
                        ? IgnorePointer(
                            child: ExcludeSemantics(
                              child: Text(
                                'Tap anywhere',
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
                  label: 'Start. Tap anywhere to begin.',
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
                  label: 'Wrong tile. Board locked for 1 second.',
                  child: ColoredBox(
                    color: blurOnLockout
                        ? palette.lockoutTint
                        : Colors.transparent,
                  ),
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
              mode: _currentMode,
              expectedTile: isReady ? null : expectedTile,
              foundCount: foundCount,
              totalCells: totalTargets,
              bestTime: _bestTime,
              isReady: isReady,
              showReset: !isReady,
              feedbackController: widget.feedbackController,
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

/// Open top navigation bar paired with a rounded dark-graphite HUD card.
///
/// Positioned below the top safe area on the `#111111` ground and outside the
/// board blur layer so both navigation and live HUD stay crisp and interactive
/// during the 1-second wrong-tap lockout.
class _PlayTopBar extends StatelessWidget {
  final GameMode mode;
  final GridTileItem? expectedTile;
  final int foundCount;
  final int totalCells;
  final Duration? bestTime;
  final bool isReady;
  final bool showReset;
  final GameFeedbackController? feedbackController;
  final VoidCallback onBackTap;
  final VoidCallback onResetTap;

  const _PlayTopBar({
    required this.mode,
    required this.expectedTile,
    required this.foundCount,
    required this.totalCells,
    required this.bestTime,
    required this.isReady,
    required this.showReset,
    required this.feedbackController,
    required this.onBackTap,
    required this.onResetTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final modePresentation = GameModePresentation.forMode(mode);
    final modeAccent = modePresentation.accentColor;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final progress = totalCells == 0
        ? 0.0
        : (foundCount / totalCells).clamp(0.0, 1.0);
    final formattedRecord = bestTime == null ? null : formatElapsed(bestTime!);
    final targetLabel = isReady
        ? '1'
        : expectedTile != null
        ? '${expectedTile!.value}'
        : '✓';
    final targetSemantics = isReady
        ? 'Next number: 1'
        : expectedTile != null
        ? 'Next number: ${expectedTile!.value}'
        : 'Board complete';
    const cardRadius = BorderRadius.all(Radius.circular(20));

    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Open navigation row directly on the #111111 ground.
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
                child: SizedBox(
                  height: 44,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: IconButton(
                          tooltip: 'Back',
                          onPressed: onBackTap,
                          color: palette.ink,
                          iconSize: 22,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 44,
                            height: 44,
                          ),
                          icon: const Icon(Icons.arrow_back_rounded),
                        ),
                      ),
                      ExcludeSemantics(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            WayfindingGridPictogram(
                              size: 22,
                              accentColor: modeAccent,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'FocusGrid',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontSize: 16,
                                height: 1.0,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                color: palette.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (feedbackController != null)
                              ListenableBuilder(
                                listenable: feedbackController!,
                                builder: (context, _) {
                                  final soundOn =
                                      feedbackController!.soundEnabled;
                                  return IconButton(
                                    key: const Key('play_sound_toggle'),
                                    tooltip: soundOn
                                        ? 'Mute sound'
                                        : 'Unmute sound',
                                    onPressed: () => unawaited(
                                      feedbackController!.toggleSound(),
                                    ),
                                    color: soundOn
                                        ? palette.ink
                                        : palette.inkMuted,
                                    iconSize: 21,
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints.tightFor(
                                      width: 44,
                                      height: 44,
                                    ),
                                    icon: Icon(
                                      soundOn
                                          ? Icons.volume_up_rounded
                                          : Icons.volume_off_rounded,
                                    ),
                                  );
                                },
                              ),
                            if (showReset)
                              IconButton(
                                tooltip: 'Restart',
                                onPressed: onResetTap,
                                color: palette.ink,
                                iconSize: 21,
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints.tightFor(
                                  width: 44,
                                  height: 44,
                                ),
                                icon: const Icon(Icons.refresh_rounded),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Dark rounded HUD card width-aligned with the board grid.
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    borderRadius: cardRadius,
                    border: Border.all(color: palette.border, width: 1.2),
                  ),
                  child: ClipRRect(
                    borderRadius: cardRadius,
                    child: ColoredBox(
                      color: palette.card,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 16,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                if (mode == GameMode.switchGrid)
                                  Expanded(
                                    child: SizedBox(
                                      height: 48,
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: Text.rich(
                                            modePresentation.titleSpan(0),
                                            key: const Key(
                                              'switch_hud_reminder',
                                            ),
                                            maxLines: 1,
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                                  fontSize: 17,
                                                  height: 1.1,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: -0.2,
                                                  color: palette.ink,
                                                ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  Semantics(
                                    label: targetSemantics,
                                    excludeSemantics: true,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'NEXT',
                                          style: theme.textTheme.labelMedium
                                              ?.copyWith(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 1.3,
                                                color: palette.inkMuted,
                                              ),
                                        ),
                                        const SizedBox(width: 14),
                                        SizedBox.square(
                                          dimension: 48,
                                          child: DecoratedBox(
                                            key: const Key(
                                              'target_number_badge',
                                            ),
                                            decoration: BoxDecoration(
                                              color: modeAccent,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Padding(
                                              padding: const EdgeInsets.all(4),
                                              child: Center(
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Text(
                                                    targetLabel,
                                                    key: const Key(
                                                      'target_number_value',
                                                    ),
                                                    textAlign: TextAlign.center,
                                                    style: theme
                                                        .textTheme
                                                        .headlineSmall
                                                        ?.copyWith(
                                                          fontSize: 24,
                                                          height: 1.0,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          color:
                                                              palette.badgeInk,
                                                          fontFeatures: const [
                                                            FontFeature.tabularFigures(),
                                                          ],
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (formattedRecord != null) ...[
                                  const SizedBox(width: 12),
                                  if (mode == GameMode.switchGrid)
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'BEST',
                                          maxLines: 1,
                                          style: theme.textTheme.labelSmall
                                              ?.copyWith(
                                                fontSize: 11,
                                                height: 1.15,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 1.1,
                                                color: palette.inkMuted,
                                              ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          formattedRecord,
                                          key: const Key('hud_record_text'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                                fontSize: 19,
                                                height: 1.15,
                                                fontWeight: FontWeight.w700,
                                                color: palette.ink,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                        ),
                                      ],
                                    )
                                  else
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            'BEST',
                                            maxLines: 1,
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  fontSize: 11,
                                                  height: 1.15,
                                                  fontWeight: FontWeight.w700,
                                                  letterSpacing: 1.1,
                                                  color: palette.inkMuted,
                                                ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            formattedRecord,
                                            key: const Key('hud_record_text'),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                                  fontSize: 19,
                                                  height: 1.15,
                                                  fontWeight: FontWeight.w700,
                                                  color: palette.ink,
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ],
                            ),
                          ),
                          // Bottom edge 4px accent progress bar (0% -> 100%).
                          SizedBox(
                            key: const Key('hud_progress_bar'),
                            height: 4,
                            width: double.infinity,
                            child: ColoredBox(
                              color: palette.border.withAlpha(140),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: AnimatedFractionallySizedBox(
                                  duration: reduceMotion
                                      ? Duration.zero
                                      : const Duration(milliseconds: 140),
                                  curve: Curves.easeOut,
                                  widthFactor: progress,
                                  heightFactor: 1.0,
                                  child: ColoredBox(color: modeAccent),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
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
    final modeAccent = GameModePresentation.forMode(result.mode).accentColor;
    final otherSides = result.mode.supportedGridSizes
        .where((side) => side != result.boardSide)
        .toList(growable: false);
    final normalizedResult = normalizeToCentiseconds(result.elapsed);
    final avgPace = formatAveragePace(
      normalizedResult,
      result.mode.targetCountForSide(result.boardSide),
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
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.6,
                  color: palette.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 20),
              _ResultStatsSection(
                elapsed: normalizedResult,
                avgPace: avgPace,
                outcome: recordOutcome,
                accentColor: modeAccent,
              ),
              const SizedBox(height: 20),
              _PlayAgainButton(
                boardSide: result.boardSide,
                accentColor: modeAccent,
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
                            fontWeight: FontWeight.w700,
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
                  'Main menu',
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

/// Primary restart CTA on the result modal.
class _PlayAgainButton extends StatelessWidget {
  final int boardSide;
  final Color accentColor;
  final VoidCallback onPressed;

  const _PlayAgainButton({
    required this.boardSide,
    required this.accentColor,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final borderRadius = BorderRadius.circular(8);

    return Semantics(
      button: true,
      excludeSemantics: true,
      label: 'Play again ($boardSide×$boardSide)',
      child: Material(
        color: accentColor,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          borderRadius: borderRadius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Center(
              child: Text(
                'Play again ($boardSide×$boardSide)',
                style: theme.textTheme.titleSmall?.copyWith(
                  height: 1.1,
                  color: palette.onAccent,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultStatsSection extends StatelessWidget {
  final Duration elapsed;
  final String avgPace;
  final RecordOutcome? outcome;
  final Color accentColor;

  const _ResultStatsSection({
    required this.elapsed,
    required this.avgPace,
    required this.outcome,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final speedValue = '$avgPace/click';

    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      fontSize: 10.5,
      height: 1.15,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.1,
      color: palette.inkMuted,
    );
    final valueStyle = theme.textTheme.titleSmall?.copyWith(
      fontSize: 15.5,
      height: 1.2,
      fontWeight: FontWeight.w700,
      color: palette.ink,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final record = outcome;

    // Case 1: New record — clean NEW BEST badge + dedicated SPEED strip.
    if (record != null && record.isNewRecord) {
      final previousBest = record.previousBest;
      final displayDelta = previousBest == null
          ? null
          : elapsed - normalizeToCentiseconds(previousBest);
      final badgeLabel = displayDelta == null || displayDelta == Duration.zero
          ? 'NEW BEST!'
          : 'NEW BEST! (${formatDeltaSeconds(displayDelta)})';

      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                badgeLabel,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: palette.badgeInk,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: BoxDecoration(
              color: palette.ground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: palette.border, width: 1),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('SPEED', style: labelStyle),
                Text(speedValue, style: valueStyle),
              ],
            ),
          ),
        ],
      );
    }

    // Case 2: No repository / storage fallback — single SPEED strip.
    if (record == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: palette.ground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: palette.border, width: 1),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('SPEED', style: labelStyle),
            Text(speedValue, style: valueStyle),
          ],
        ),
      );
    }

    // Case 3: Not a new record — 2-column BEST (+delta) | SPEED bar.
    final normalizedBest = normalizeToCentiseconds(record.bestTime);
    final delta = elapsed - normalizedBest;
    final compactDelta = delta <= Duration.zero
        ? '+0'
        : formatCompactDelta(delta);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: palette.ground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border, width: 1),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('BEST', style: labelStyle),
                  const SizedBox(height: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(formatElapsed(normalizedBest), style: valueStyle),
                        const SizedBox(width: 5),
                        Text(
                          compactDelta,
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: palette.inkMuted,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 1,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              color: palette.border,
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('SPEED', style: labelStyle),
                  const SizedBox(height: 5),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(speedValue, style: valueStyle),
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
