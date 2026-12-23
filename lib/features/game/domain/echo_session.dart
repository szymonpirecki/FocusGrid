import 'dart:math';

import 'echo_config.dart';
import 'echo_result.dart';
import 'echo_sequence_generator.dart';

typedef EchoWallClock = DateTime Function();

/// Pure state machine managing a single Echo (Spatial N-Back) round.
///
/// Decoupled from Flutter timers: the presentation layer drives step timing by
/// calling [submitMatch] on player input and [advanceStep] when each step cycle
/// ends.
final class EchoSession {
  final EchoSequence sequence;
  final EchoWallClock _wallClock;

  int _currentStepIndex = 0;
  bool _tappedInCurrentStep = false;
  bool _isFinished = false;
  int _hits = 0;
  int _misses = 0;
  int _falseAlarms = 0;
  int _correctRejections = 0;
  EchoResult? _result;

  EchoSession({required this.sequence, EchoWallClock? wallClock})
    : _wallClock = wallClock ?? DateTime.now;

  factory EchoSession.create({
    EchoConfig? config,
    Random? random,
    EchoWallClock? wallClock,
  }) {
    final effectiveConfig = config ?? EchoConfig();
    final sequence = EchoSequenceGenerator.generate(
      config: effectiveConfig,
      random: random,
    );
    return EchoSession(sequence: sequence, wallClock: wallClock);
  }

  EchoConfig get config => sequence.config;

  bool get isFinished => _isFinished;

  /// 0-based index of the active step (`0 .. sequence.length - 1`), or `null`
  /// once the round has finished.
  int? get currentStepIndex => _isFinished ? null : _currentStepIndex;

  /// Active 3×3 cell index (`0..8`) for the current step, or `null` when finished.
  int? get currentPosition =>
      _isFinished ? null : sequence.positions[_currentStepIndex];

  /// Whether the session is still in the initial `N` warmup stimuli where
  /// matching is not yet possible.
  bool get isWarmupStep => !_isFinished && _currentStepIndex < config.nLevel;

  /// Whether the player can currently submit a Match action for this step.
  bool get canSubmitMatch =>
      !_isFinished && !isWarmupStep && !_tappedInCurrentStep;

  bool get hasSubmittedInCurrentStep => _tappedInCurrentStep;

  /// Number of evaluated trials completed so far (`0 .. config.rounds`).
  int get evaluatedStepsCompleted =>
      _hits + _misses + _falseAlarms + _correctRejections;

  int get hits => _hits;
  int get misses => _misses;
  int get falseAlarms => _falseAlarms;
  int get correctRejections => _correctRejections;

  EchoResult? get result => _result;

  /// Records a player Match tap for the active step.
  ///
  /// At most one tap is accepted per evaluated step; taps during warmup steps,
  /// duplicate taps in the same step, or taps after completion return
  /// [EchoTapOutcome.ignored] without penalty.
  EchoTapOutcome submitMatch() {
    if (!canSubmitMatch) {
      return EchoTapOutcome.ignored;
    }

    _tappedInCurrentStep = true;
    return sequence.isMatchAt(_currentStepIndex)
        ? EchoTapOutcome.hit
        : EchoTapOutcome.falseAlarm;
  }

  /// Finalizes the current step and advances to the next one (or completes the
  /// round after the final step).
  ///
  /// Returns the [EchoStepOutcome] for an evaluated step, or `null` for warmup
  /// steps and calls made after the session has already finished.
  EchoStepOutcome? advanceStep() {
    if (_isFinished) {
      return null;
    }

    EchoStepOutcome? outcome;
    if (!isWarmupStep) {
      final isMatch = sequence.isMatchAt(_currentStepIndex);
      if (_tappedInCurrentStep) {
        if (isMatch) {
          _hits++;
          outcome = EchoStepOutcome.hit;
        } else {
          _falseAlarms++;
          outcome = EchoStepOutcome.falseAlarm;
        }
      } else if (isMatch) {
        _misses++;
        outcome = EchoStepOutcome.miss;
      } else {
        _correctRejections++;
        outcome = EchoStepOutcome.correctRejection;
      }
    }

    _currentStepIndex++;
    _tappedInCurrentStep = false;

    if (_currentStepIndex >= sequence.length) {
      _isFinished = true;
      _result = EchoResult(
        nLevel: config.nLevel,
        rounds: config.rounds,
        hits: _hits,
        misses: _misses,
        falseAlarms: _falseAlarms,
        correctRejections: _correctRejections,
        completedAt: _wallClock(),
      );
    }

    return outcome;
  }
}
