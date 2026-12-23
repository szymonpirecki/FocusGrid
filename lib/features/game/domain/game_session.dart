import 'board.dart';
import 'game_mode.dart';
import 'game_result.dart';
import 'grid_tile_item.dart';
import 'tap_result.dart';

typedef Clock = DateTime Function();
typedef ElapsedClock = Duration Function();

/// Manages the state and rules of a single FocusGrid playthrough.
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

  int _expectedStepIndex = 0;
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

  /// 0-based index of the next expected step, or `null` when finished.
  int? get expectedStepIndex => isFinished ? null : _expectedStepIndex;

  /// The next tile the player must tap, or `null` when the game is finished.
  GridTileItem? get expectedTile =>
      isFinished ? null : board.sequence[_expectedStepIndex];

  /// Numeric value of the next expected tile, or `null` when finished.
  int? get expectedNumber => expectedTile?.value;

  /// Number of tiles already found in this session (`0 .. board.size`).
  int get foundCount => isFinished ? board.size : _expectedStepIndex;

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

  /// Handles tapping a specific [tile], validating by its unique [stepIndex]
  /// (and full tile identity) rather than display value alone.
  TapResult tapTile(GridTileItem tile) {
    if (isFinished || isLocked) {
      return TapResult.ignored;
    }

    if (tile.stepIndex >= 0 &&
        tile.stepIndex < _expectedStepIndex &&
        board.sequence[tile.stepIndex] == tile) {
      return TapResult.ignored;
    }

    final expected = board.sequence[_expectedStepIndex];
    if (tile != expected) {
      _lockedUntilElapsed = _currentElapsed() + lockoutDuration;
      return TapResult.miss;
    }

    if (_expectedStepIndex == board.size - 1) {
      final finishedElapsed = _currentElapsed();
      _finishedElapsed = finishedElapsed;
      _lockedUntilElapsed = null;
      _result = GameResult(
        boardSide: board.side,
        mode: board.mode,
        elapsed: finishedElapsed,
        completedAt: _wallClock(),
      );
      return TapResult.finished;
    }

    _expectedStepIndex++;
    return TapResult.hit;
  }

  /// Convenience tap handler for classic Schulte boards where values uniquely
  /// map to steps (`1 .. N²`).
  ///
  /// Throws [StateError] if called on a non-[GameMode.schulte] board; use
  /// [tapTile] instead.
  TapResult tap(int value) {
    if (board.mode != GameMode.schulte) {
      throw StateError(
        'GameSession.tap(int) is only supported for GameMode.schulte; '
        'use tapTile(GridTileItem) for ${board.mode}.',
      );
    }
    return tapTile(
      GridTileItem(
        stepIndex: value - 1,
        value: value,
        series: TileSeries.primary,
      ),
    );
  }
}
