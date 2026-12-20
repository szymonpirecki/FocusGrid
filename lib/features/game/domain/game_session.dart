import 'board.dart';
import 'game_result.dart';
import 'tap_result.dart';

typedef Clock = DateTime Function();

/// Manages the state and rules of a single Schulte table playthrough.
///
/// The timer starts immediately when the session is created (classic rules).
/// Each wrong tap locks the board for [lockoutDuration] while the timer
/// continues running.
final class GameSession {
  static const Duration defaultLockoutDuration = Duration(milliseconds: 500);

  final Board board;
  final Duration lockoutDuration;
  final Clock _clock;
  final DateTime _startedAt;

  int _expectedNumber = 1;
  DateTime? _lockedUntil;
  DateTime? _finishedAt;
  GameResult? _result;

  GameSession({
    required this.board,
    Clock clock = DateTime.now,
    this.lockoutDuration = defaultLockoutDuration,
  }) : _clock = clock,
       _startedAt = clock();

  /// The next number the player must tap, or `null` when the game is finished.
  int? get expectedNumber => isFinished ? null : _expectedNumber;

  bool get isFinished => _finishedAt != null;

  bool get isLocked =>
      !isFinished && _lockedUntil != null && _clock().isBefore(_lockedUntil!);

  Duration get elapsed => (_finishedAt ?? _clock()).difference(_startedAt);

  GameResult? get result => _result;

  TapResult tap(int value) {
    if (isFinished || isLocked) {
      return TapResult.ignored;
    }

    if (value != _expectedNumber) {
      _lockedUntil = _clock().add(lockoutDuration);
      return TapResult.miss;
    }

    if (_expectedNumber == board.size) {
      final finishedAt = _clock();
      _finishedAt = finishedAt;
      _lockedUntil = null;
      _result = GameResult(
        boardSide: board.side,
        elapsed: finishedAt.difference(_startedAt),
        completedAt: finishedAt,
      );
      return TapResult.finished;
    }

    _expectedNumber++;
    return TapResult.hit;
  }
}
