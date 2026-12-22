import 'board.dart';
import 'game_result.dart';
import 'tap_result.dart';

typedef Clock = DateTime Function();
typedef ElapsedClock = Duration Function();

/// Manages the state and rules of a single Schulte table playthrough.
///
/// The timer starts immediately when the session is created (classic rules)
/// using a monotonic clock. Each wrong tap locks the board for
/// [lockoutDuration] while the timer continues running.
final class GameSession {
  static const Duration defaultLockoutDuration = Duration(seconds: 1);

  final Board board;
  final Duration lockoutDuration;
  final ElapsedClock _elapsedClock;
  final Clock _wallClock;

  int _expectedNumber = 1;
  Duration? _lockedUntilElapsed;
  Duration? _finishedElapsed;
  GameResult? _result;

  GameSession({
    required this.board,
    ElapsedClock? elapsedClock,
    Clock? wallClock,
    this.lockoutDuration = defaultLockoutDuration,
  }) : _elapsedClock = elapsedClock ?? _createMonotonicClock(),
       _wallClock = wallClock ?? DateTime.now {
    if (elapsedClock != null) {
      // Allow custom elapsed clocks to start at any baseline offset.
      _baselineOffset = elapsedClock();
    }
  }

  Duration _baselineOffset = Duration.zero;

  static ElapsedClock _createMonotonicClock() {
    final stopwatch = Stopwatch()..start();
    return () => stopwatch.elapsed;
  }

  Duration _currentElapsed() {
    final raw = _elapsedClock() - _baselineOffset;
    return raw.isNegative ? Duration.zero : raw;
  }

  /// The next number the player must tap, or `null` when the game is finished.
  int? get expectedNumber => isFinished ? null : _expectedNumber;

  bool get isFinished => _finishedElapsed != null;

  /// Remaining duration of the active wrong-tap lockout, or [Duration.zero]
  /// when the board is unlocked or finished.
  Duration get remainingLockout {
    if (isFinished || _lockedUntilElapsed == null) {
      return Duration.zero;
    }
    final remaining = _lockedUntilElapsed! - _currentElapsed();
    return remaining.isNegative ? Duration.zero : remaining;
  }

  bool get isLocked => remainingLockout > Duration.zero;

  Duration get elapsed => _finishedElapsed ?? _currentElapsed();

  GameResult? get result => _result;

  TapResult tap(int value) {
    if (isFinished || isLocked || value < _expectedNumber) {
      return TapResult.ignored;
    }

    if (value != _expectedNumber) {
      _lockedUntilElapsed = _currentElapsed() + lockoutDuration;
      return TapResult.miss;
    }

    if (_expectedNumber == board.size) {
      final finishedElapsed = _currentElapsed();
      _finishedElapsed = finishedElapsed;
      _lockedUntilElapsed = null;
      _result = GameResult(
        boardSide: board.side,
        elapsed: finishedElapsed,
        completedAt: _wallClock(),
      );
      return TapResult.finished;
    }

    _expectedNumber++;
    return TapResult.hit;
  }
}
