import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/feedback/game_feedback_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/web_modal_backdrop.dart';
import '../../stats/domain/echo_record_outcome.dart';
import '../../stats/domain/echo_stats_repository.dart';
import '../domain/echo_config.dart';
import '../domain/echo_result.dart';
import '../domain/echo_sequence_generator.dart';
import '../domain/echo_session.dart';
import '../domain/game_mode.dart';
import 'game_mode_presentation.dart';
import 'widgets/echo_result_dialog.dart';
import 'widgets/wayfinding_grid_pictogram.dart';

enum _EchoButtonFeedback { none, hit, falseAlarm }

/// Active gameplay screen for the **Echo** (Spatial N-Back) mini-game.
///
/// Runs a fixed 3×3 spatial flash sequence with a single ergonomic `ECHO`
/// action button below the board, cleanly isolated from the timed race
/// mechanics of [PlayScreen].
class EchoPlayScreen extends StatefulWidget {
  static const Duration readyTapBuffer = Duration(milliseconds: 150);
  static const Duration missedCueDuration = Duration(milliseconds: 280);
  static const Duration shakeDuration = Duration(milliseconds: 220);

  final int nLevel;
  final int rounds;
  final EchoSequence? initialSequence;
  final math.Random? random;
  final EchoWallClock wallClock;
  final Duration stimulusDuration;
  final Duration interStimulusDuration;
  final EchoStatsRepository? echoStatsRepository;
  final GameFeedbackController? feedbackController;

  const EchoPlayScreen({
    super.key,
    this.nLevel = EchoConfig.defaultLevel,
    this.rounds = EchoConfig.defaultRounds,
    this.initialSequence,
    this.random,
    this.wallClock = DateTime.now,
    this.stimulusDuration = EchoConfig.defaultStimulusDuration,
    this.interStimulusDuration = EchoConfig.defaultInterStimulusDuration,
    this.echoStatsRepository,
    this.feedbackController,
  });

  @override
  State<EchoPlayScreen> createState() => _EchoPlayScreenState();
}

class _EchoPlayScreenState extends State<EchoPlayScreen>
    with TickerProviderStateMixin {
  static const Color _hitFlashColor = Color(0xFF34D399);
  static const Color _hitEdgeColor = Color(0xFF22996D);
  static const Color _defaultEdgeColor = Color(0xFFC4960E);
  static const Color _errorEdgeColor = Color(0xFFB8221A);

  final FocusNode _keyboardFocusNode = FocusNode();
  late final AnimationController _shakeController;
  late final AnimationController _stepWindowController;

  late int _currentNLevel;
  late int _currentRounds;
  EchoSequence? _pendingInitialSequence;
  EchoSession? _session;

  Timer? _readyBufferTimer;
  Timer? _stimulusOffTimer;
  Timer? _stepTimer;
  Timer? _missedCueTimer;

  bool _canStartFromReady = false;
  bool _isStimulusLit = false;
  _EchoButtonFeedback _buttonFeedback = _EchoButtonFeedback.none;
  bool _showMissedCue = false;

  int _sessionGeneration = 0;
  int _bestLoadGeneration = 0;
  int? _bestAccuracy;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: EchoPlayScreen.shakeDuration,
    );
    _stepWindowController = AnimationController(
      vsync: this,
      duration: widget.stimulusDuration + widget.interStimulusDuration,
    );
    _currentNLevel = widget.initialSequence?.config.nLevel ?? widget.nLevel;
    _currentRounds = widget.initialSequence?.config.rounds ?? widget.rounds;
    _pendingInitialSequence = widget.initialSequence;
    _enterReadyState(notify: false);
  }

  @override
  void dispose() {
    _cancelAllTimers();
    _shakeController.dispose();
    _stepWindowController.dispose();
    _keyboardFocusNode.dispose();
    setWebModalOpen(false);
    super.dispose();
  }

  bool get _isReady => _session == null;

  void _cancelAllTimers() {
    _readyBufferTimer?.cancel();
    _readyBufferTimer = null;
    _stimulusOffTimer?.cancel();
    _stimulusOffTimer = null;
    _stepTimer?.cancel();
    _stepTimer = null;
    _missedCueTimer?.cancel();
    _missedCueTimer = null;
  }

  void _enterReadyState({int? nLevel, bool notify = true}) {
    _sessionGeneration++;
    _cancelAllTimers();
    _shakeController.stop();
    _shakeController.reset();
    _stepWindowController.stop();
    _stepWindowController.reset();

    void applyState() {
      if (nLevel != null) {
        if (nLevel != _currentNLevel) {
          _bestAccuracy = null;
        }
        _currentNLevel = nLevel;
        _pendingInitialSequence = null;
      }

      _session = null;
      _isStimulusLit = false;
      _buttonFeedback = _EchoButtonFeedback.none;
      _showMissedCue = false;
      _canStartFromReady = false;
    }

    if (notify && mounted) {
      setState(applyState);
    } else {
      applyState();
    }

    unawaited(_loadBestAccuracy(_currentNLevel, _currentRounds));

    _readyBufferTimer = Timer(EchoPlayScreen.readyTapBuffer, () {
      if (!mounted) return;
      _canStartFromReady = true;
    });
  }

  Future<void> _loadBestAccuracy(int nLevel, int rounds) async {
    final repository = widget.echoStatsRepository;
    if (repository == null) return;

    final generation = ++_bestLoadGeneration;
    int? best;
    try {
      best = await repository.getBestAccuracy(nLevel: nLevel, rounds: rounds);
    } on Object {
      best = null;
    }
    if (!mounted ||
        generation != _bestLoadGeneration ||
        nLevel != _currentNLevel ||
        rounds != _currentRounds) {
      return;
    }
    if (_bestAccuracy != best) {
      setState(() {
        _bestAccuracy = best;
      });
    }
  }

  void _tryStartFromReady() {
    if (!_isReady || !_canStartFromReady) return;

    final sequence =
        _pendingInitialSequence ??
        EchoSequenceGenerator.generate(
          config: EchoConfig(
            nLevel: _currentNLevel,
            rounds: _currentRounds,
            stimulusDuration: widget.stimulusDuration,
            interStimulusDuration: widget.interStimulusDuration,
          ),
          random: widget.random,
        );
    _pendingInitialSequence = null;

    final session = EchoSession(
      sequence: sequence,
      wallClock: widget.wallClock,
    );

    final feedback = widget.feedbackController;
    if (feedback != null) {
      feedback.onRoundStart();
    } else {
      unawaited(HapticFeedback.selectionClick());
    }

    setState(() {
      _session = session;
      _buttonFeedback = _EchoButtonFeedback.none;
      _showMissedCue = false;
    });

    _beginCurrentStep(session, _sessionGeneration);
  }

  void _beginCurrentStep(EchoSession session, int generation) {
    if (!mounted || generation != _sessionGeneration || session.isFinished) {
      return;
    }

    _stimulusOffTimer?.cancel();
    _stepTimer?.cancel();
    _shakeController.stop();
    _shakeController.reset();

    if (session.isWarmupStep) {
      _stepWindowController.stop();
      _stepWindowController.reset();
    } else {
      _stepWindowController.duration = session.config.stepDuration;
      unawaited(_stepWindowController.forward(from: 0));
    }

    setState(() {
      _isStimulusLit = true;
      _buttonFeedback = _EchoButtonFeedback.none;
    });

    _stimulusOffTimer = Timer(session.config.stimulusDuration, () {
      if (!mounted || generation != _sessionGeneration || _session != session) {
        return;
      }
      setState(() {
        _isStimulusLit = false;
      });
    });

    _stepTimer = Timer(session.config.stepDuration, () {
      _onStepComplete(session, generation);
    });
  }

  void _onStepComplete(EchoSession session, int generation) {
    if (!mounted || generation != _sessionGeneration || _session != session) {
      return;
    }

    _stimulusOffTimer?.cancel();
    _stepTimer?.cancel();

    final stepOutcome = session.advanceStep();
    if (stepOutcome == EchoStepOutcome.miss) {
      final feedback = widget.feedbackController;
      if (feedback != null) {
        feedback.onMiss();
      } else {
        unawaited(HapticFeedback.mediumImpact());
      }
      if (!session.isFinished) {
        _triggerMissedCue(generation);
      }
    }

    if (session.isFinished) {
      _missedCueTimer?.cancel();
      _stepWindowController.stop();
      _stepWindowController.reset();
      setState(() {
        _isStimulusLit = false;
        _buttonFeedback = _EchoButtonFeedback.none;
        _showMissedCue = false;
      });
      final result = session.result;
      if (result != null) {
        unawaited(_finishAndShowResult(result, generation));
      }
      return;
    }

    _beginCurrentStep(session, generation);
  }

  void _triggerMissedCue(int generation) {
    _missedCueTimer?.cancel();
    setState(() {
      _showMissedCue = true;
    });
    _missedCueTimer = Timer(EchoPlayScreen.missedCueDuration, () {
      if (!mounted || generation != _sessionGeneration) return;
      setState(() {
        _showMissedCue = false;
      });
    });
  }

  void _handleMatchTap() {
    final session = _session;
    if (session == null || !session.canSubmitMatch) return;

    final outcome = session.submitMatch();
    final feedback = widget.feedbackController;

    switch (outcome) {
      case EchoTapOutcome.hit:
        _stepWindowController.stop();
        if (feedback != null) {
          feedback.onHit();
        } else {
          unawaited(HapticFeedback.lightImpact());
        }
        setState(() {
          _buttonFeedback = _EchoButtonFeedback.hit;
        });
      case EchoTapOutcome.falseAlarm:
        _stepWindowController.stop();
        if (feedback != null) {
          feedback.onMiss();
        } else {
          unawaited(HapticFeedback.mediumImpact());
        }
        if (!MediaQuery.disableAnimationsOf(context)) {
          unawaited(_shakeController.forward(from: 0));
        }
        setState(() {
          _buttonFeedback = _EchoButtonFeedback.falseAlarm;
        });
      case EchoTapOutcome.ignored:
        break;
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.space ||
        event.logicalKey == LogicalKeyboardKey.enter) {
      if (_isReady) {
        _tryStartFromReady();
        return KeyEventResult.handled;
      }
      if (_session?.canSubmitMatch ?? false) {
        _handleMatchTap();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  Future<void> _finishAndShowResult(EchoResult result, int generation) async {
    EchoRecordOutcome? recordOutcome;
    try {
      recordOutcome = await widget.echoStatsRepository?.recordResult(result);
    } on Object {
      recordOutcome = null;
    }
    if (!mounted || generation != _sessionGeneration) return;

    if (recordOutcome?.isNewRecord ?? false) {
      widget.feedbackController?.onNewBest();
    }
    if (recordOutcome != null && _bestAccuracy != recordOutcome.bestAccuracy) {
      setState(() {
        _bestAccuracy = recordOutcome!.bestAccuracy;
      });
    }

    final palette = FocusGridPalette.of(context);
    final accentColor = GameModePresentation.echo.accentColor;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    setWebModalOpen(true);
    int? nextNLevel;
    try {
      nextNLevel = await showGeneralDialog<int>(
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
              child: EchoResultDialog(
                result: result,
                recordOutcome: recordOutcome,
                accentColor: accentColor,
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
    if (nextNLevel != null) {
      _enterReadyState(nLevel: nextNLevel);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = FocusGridPalette.of(context);
    final accentColor = GameModePresentation.forMode(GameMode.echo).accentColor;
    final session = _session;
    final isReady = _isReady;
    final evaluatedDone = session?.evaluatedStepsCompleted ?? 0;
    final activeCell = (!isReady && _isStimulusLit)
        ? session?.currentPosition
        : null;
    final isWarmup = session?.isWarmupStep ?? false;
    final warmupStepNumber = isWarmup
        ? (session?.currentStepIndex ?? 0) + 1
        : 0;
    final canSubmitMatch = session?.canSubmitMatch ?? false;

    final playArea = LayoutBuilder(
      builder: (context, constraints) {
        final startFontSize = (constraints.maxWidth * 0.12).clamp(40.0, 56.0);

        final boardStack = IgnorePointer(
          ignoring: isReady,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ImageFiltered(
                enabled: isReady,
                imageFilter: ImageFilter.blur(sigmaX: 13.0, sigmaY: 13.0),
                child: _EchoBoardGrid(
                  activeCell: activeCell,
                  accentColor: accentColor,
                  showMissedBorder: _showMissedCue,
                ),
              ),
              if (isReady)
                ExcludeSemantics(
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
            ],
          ),
        );

        final content = Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Flexible(child: Center(child: boardStack)),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 22,
                    child: Center(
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
                          : _showMissedCue
                          ? Text(
                              'MISSED',
                              key: const Key('echo_missed_cue'),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                                color: palette.error,
                              ),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AnimatedBuilder(
                    animation: _shakeController,
                    builder: (context, child) {
                      final dx =
                          math.sin(_shakeController.value * math.pi * 4) *
                          8.0 *
                          (1.0 - _shakeController.value);
                      return Transform.translate(
                        offset: Offset(dx, 0),
                        child: child,
                      );
                    },
                    child: _EchoActionPad(
                      isReady: isReady,
                      isWarmup: isWarmup,
                      warmupStepNumber: warmupStepNumber,
                      nLevel: _currentNLevel,
                      canTap: canSubmitMatch,
                      feedback: _buttonFeedback,
                      showMissedBorder: _showMissedCue,
                      stepWindowAnimation: _stepWindowController,
                      accentColor: accentColor,
                      defaultEdgeColor: _defaultEdgeColor,
                      hitColor: _hitFlashColor,
                      hitEdgeColor: _hitEdgeColor,
                      errorEdgeColor: _errorEdgeColor,
                      onStartFromReady: _tryStartFromReady,
                      onEchoTap: _handleMatchTap,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        return Stack(
          fit: StackFit.expand,
          children: [
            if (isReady)
              Positioned.fill(
                child: Semantics(
                  button: true,
                  label: 'Start. Tap anywhere to begin.',
                  onTap: _tryStartFromReady,
                  child: GestureDetector(
                    key: const Key('echo_ready_tap_overlay'),
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (_) => _tryStartFromReady(),
                  ),
                ),
              ),
            content,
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
            _EchoTopBar(
              nLevel: _currentNLevel,
              evaluatedDone: evaluatedDone,
              totalRounds: _currentRounds,
              bestAccuracy: _bestAccuracy,
              accentColor: accentColor,
              showReset: !isReady,
              feedbackController: widget.feedbackController,
              onBackTap: () => Navigator.of(context).pop(),
              onResetTap: _enterReadyState,
            ),
            Expanded(child: SafeArea(top: false, child: playArea)),
          ],
        ),
      ),
    );
  }
}

class _EchoTopBar extends StatelessWidget {
  final int nLevel;
  final int evaluatedDone;
  final int totalRounds;
  final int? bestAccuracy;
  final Color accentColor;
  final bool showReset;
  final GameFeedbackController? feedbackController;
  final VoidCallback onBackTap;
  final VoidCallback onResetTap;

  const _EchoTopBar({
    required this.nLevel,
    required this.evaluatedDone,
    required this.totalRounds,
    required this.bestAccuracy,
    required this.accentColor,
    required this.showReset,
    required this.feedbackController,
    required this.onBackTap,
    required this.onResetTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final progress = totalRounds == 0
        ? 0.0
        : (evaluatedDone / totalRounds).clamp(0.0, 1.0);
    final paddedDone = evaluatedDone.toString().padLeft(2, '0');
    final paddedTotal = totalRounds.toString().padLeft(2, '0');
    final bestLabel = bestAccuracy == null ? '—' : '$bestAccuracy%';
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
                              accentColor: accentColor,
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
                                    key: const Key('echo_sound_toggle'),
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
                              vertical: 14,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '$nLevel BACK',
                                        key: const Key('echo_hud_level'),
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              fontSize: 11.5,
                                              height: 1.15,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 1.2,
                                              color: accentColor,
                                            ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '$paddedDone / $paddedTotal',
                                        key: const Key('echo_hud_progress'),
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontSize: 20,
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
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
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
                                      bestLabel,
                                      key: const Key('echo_hud_best'),
                                      maxLines: 1,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontSize: 19,
                                            height: 1.15,
                                            fontWeight: FontWeight.w700,
                                            color: bestAccuracy == null
                                                ? palette.inkMuted
                                                : palette.ink,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          SizedBox(
                            key: const Key('echo_hud_progress_bar'),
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
                                  child: ColoredBox(color: accentColor),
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

class _EchoBoardGrid extends StatelessWidget {
  final int? activeCell;
  final Color accentColor;
  final bool showMissedBorder;

  const _EchoBoardGrid({
    required this.activeCell,
    required this.accentColor,
    required this.showMissedBorder,
  });

  @override
  Widget build(BuildContext context) {
    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 110);

    return AspectRatio(
      aspectRatio: 1,
      child: AnimatedContainer(
        duration: animDuration,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: showMissedBorder ? palette.error : Colors.transparent,
            width: 2,
          ),
        ),
        child: GridView.builder(
          key: const Key('echo_board_grid'),
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          itemCount: EchoConfig.cellCount,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: EchoConfig.gridSide,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemBuilder: (context, index) {
            final isLit = activeCell == index;
            return ExcludeSemantics(
              child: AnimatedContainer(
                key: Key('echo_cell_$index'),
                duration: animDuration,
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: isLit ? accentColor : palette.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isLit ? accentColor : palette.border,
                    width: 2,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EchoActionPad extends StatelessWidget {
  static const double _padHeight = 96.0;
  static const double _cornerRadius = 22.0;
  static const double _edgeDepth = 5.0;
  static const double _pressedOffset = 4.0;

  final bool isReady;
  final bool isWarmup;
  final int warmupStepNumber;
  final int nLevel;
  final bool canTap;
  final _EchoButtonFeedback feedback;
  final bool showMissedBorder;
  final Animation<double> stepWindowAnimation;
  final Color accentColor;
  final Color defaultEdgeColor;
  final Color hitColor;
  final Color hitEdgeColor;
  final Color errorEdgeColor;
  final VoidCallback onStartFromReady;
  final VoidCallback onEchoTap;

  const _EchoActionPad({
    required this.isReady,
    required this.isWarmup,
    required this.warmupStepNumber,
    required this.nLevel,
    required this.canTap,
    required this.feedback,
    required this.showMissedBorder,
    required this.stepWindowAnimation,
    required this.accentColor,
    required this.defaultEdgeColor,
    required this.hitColor,
    required this.hitEdgeColor,
    required this.errorEdgeColor,
    required this.onStartFromReady,
    required this.onEchoTap,
  });

  void _handlePointerDown(PointerDownEvent event, VoidCallback action) {
    if (event.kind == PointerDeviceKind.mouse &&
        event.buttons != kPrimaryButton) {
      return;
    }
    action();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = FocusGridPalette.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final animDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 90);
    final radius = BorderRadius.circular(_cornerRadius);

    final bool isInteractive = isReady || canTap;
    final VoidCallback? activeAction = isReady
        ? onStartFromReady
        : (canTap ? onEchoTap : null);
    final bool isPressed =
        !isReady &&
        !isWarmup &&
        (feedback == _EchoButtonFeedback.hit ||
            feedback == _EchoButtonFeedback.falseAlarm);
    final bool showTimerBar =
        !isReady && !isWarmup && feedback == _EchoButtonFeedback.none;

    final String semanticLabel = switch ((isReady, isWarmup, feedback)) {
      (true, _, _) => 'Start Echo round',
      (false, true, _) => 'Watch step $warmupStepNumber of $nLevel',
      (false, false, _EchoButtonFeedback.hit) => 'Correct echo',
      (false, false, _EchoButtonFeedback.falseAlarm) => 'Wrong echo',
      _ => 'Echo',
    };

    if (isWarmup && !isReady) {
      return Semantics(
        container: true,
        button: true,
        enabled: false,
        excludeSemantics: true,
        label: semanticLabel,
        child: SizedBox(
          height: _padHeight,
          child: DecoratedBox(
            key: const Key('echo_match_button'),
            decoration: BoxDecoration(
              color: palette.card,
              borderRadius: radius,
              border: Border.all(color: palette.border, width: 1.5),
            ),
            child: Center(
              child: Text(
                'WATCH · $warmupStepNumber/$nLevel',
                maxLines: 1,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 18,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.3,
                  color: palette.inkMuted,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final (
      Color surfaceColor,
      Color edgeColor,
      Color textColor,
      String label,
    ) = switch ((isReady, feedback)) {
      (true, _) => (accentColor, defaultEdgeColor, palette.onAccent, 'ECHO'),
      (false, _EchoButtonFeedback.hit) => (
        hitColor,
        hitEdgeColor,
        palette.onAccent,
        '✓  ECHO',
      ),
      (false, _EchoButtonFeedback.falseAlarm) => (
        palette.error,
        errorEdgeColor,
        palette.ink,
        '✕  WRONG',
      ),
      (false, _EchoButtonFeedback.none) => (
        accentColor,
        defaultEdgeColor,
        palette.onAccent,
        'ECHO',
      ),
    };

    final double topOffset = isPressed ? _pressedOffset : 0.0;
    final double bottomEdgeInset = isPressed
        ? (_edgeDepth - _pressedOffset)
        : _edgeDepth;

    return Semantics(
      container: true,
      button: true,
      enabled: isInteractive,
      excludeSemantics: true,
      onTap: activeAction,
      label: semanticLabel,
      child: MouseRegion(
        cursor: isInteractive
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: activeAction != null
              ? (event) => _handlePointerDown(event, activeAction)
              : null,
          child: SizedBox(
            key: const Key('echo_match_button'),
            height: _padHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                // 3D bottom ledge that compresses from 5 px to 1 px when pressed.
                AnimatedPositioned(
                  duration: animDuration,
                  curve: Curves.easeOut,
                  left: 0,
                  right: 0,
                  top: _edgeDepth,
                  bottom: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: edgeColor,
                      borderRadius: radius,
                    ),
                  ),
                ),
                // Main tactile pad face.
                AnimatedPositioned(
                  duration: animDuration,
                  curve: Curves.easeOut,
                  left: 0,
                  right: 0,
                  top: topOffset,
                  bottom: bottomEdgeInset,
                  child: ClipRRect(
                    borderRadius: radius,
                    child: AnimatedContainer(
                      key: const Key('echo_pad_surface'),
                      duration: animDuration,
                      curve: Curves.easeOut,
                      decoration: BoxDecoration(
                        color: surfaceColor,
                        borderRadius: radius,
                        border: showMissedBorder
                            ? Border.all(color: palette.error, width: 2)
                            : null,
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (showTimerBar)
                            Align(
                              alignment: Alignment.topLeft,
                              child: SizedBox(
                                key: const Key('echo_step_window_bar'),
                                height: 3,
                                width: double.infinity,
                                child: AnimatedBuilder(
                                  animation: stepWindowAnimation,
                                  builder: (context, _) {
                                    final remaining =
                                        (1.0 - stepWindowAnimation.value).clamp(
                                          0.0,
                                          1.0,
                                        );
                                    return FractionallySizedBox(
                                      alignment: Alignment.centerLeft,
                                      widthFactor: remaining,
                                      heightFactor: 1.0,
                                      child: const ColoredBox(
                                        color: Color(0x550B0B0B),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          Center(
                            child: Text(
                              label,
                              maxLines: 1,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontSize: 23,
                                height: 1.1,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.5,
                                color: textColor,
                              ),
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
        ),
      ),
    );
  }
}
