import 'board.dart';
import 'game_result.dart';
import 'tap_result.dart';

typedef Clock = DateTime Function();

/// Manages the state and rules of a single Schulte table playthrough.
///
/// The timer starts immediately when the session is created (classic rules).
final class GameSession {
  final Board board;
  final Clock _clock;
  final DateTime _startedAt;

  int _expectedNumber = 1;
  int _mistakes = 0;
  DateTime? _finishedAt;
  GameResult? _result;

  GameSession({required this.board, Clock clock = DateTime.now})
    : _clock = clock,
      _startedAt = clock();

  /// The next number the player must tap, or `null` when the game is finished.
  int? get expectedNumber => isFinished ? null : _expectedNumber;

  int get mistakes => _mistakes;

  bool get isFinished => _finishedAt != null;

  Duration get elapsed => (_finishedAt ?? _clock()).difference(_startedAt);

  GameResult? get result => _result;

  TapResult tap(int value) {
    if (isFinished) {
      return TapResult.ignored;
    }

    if (value != _expectedNumber) {
      _mistakes++;
      return TapResult.miss;
    }

    if (_expectedNumber == board.size) {
      final finishedAt = _clock();
      _finishedAt = finishedAt;
      _result = GameResult(
        boardSide: board.side,
        elapsed: finishedAt.difference(_startedAt),
        mistakes: _mistakes,
        completedAt: finishedAt,
      );
      return TapResult.finished;
    }

    _expectedNumber++;
    return TapResult.hit;
  }
}
