import 'board.dart';
import 'game_result.dart';
import 'tap_result.dart';

typedef Clock = DateTime Function();

/// Manages the state and rules of a single Schulte table playthrough.
///
/// The timer starts immediately when the session is created (classic rules),
/// and each wrong tap adds [mistakePenalty] to [elapsed].
final class GameSession {
  static const Duration defaultMistakePenalty = Duration(milliseconds: 500);

  final Board board;
  final Duration mistakePenalty;
  final Clock _clock;
  final DateTime _startedAt;

  int _expectedNumber = 1;
  Duration _penalty = Duration.zero;
  DateTime? _finishedAt;
  GameResult? _result;

  GameSession({
    required this.board,
    Clock clock = DateTime.now,
    this.mistakePenalty = defaultMistakePenalty,
  }) : _clock = clock,
       _startedAt = clock();

  /// The next number the player must tap, or `null` when the game is finished.
  int? get expectedNumber => isFinished ? null : _expectedNumber;

  bool get isFinished => _finishedAt != null;

  /// Total elapsed time including any mistake time penalties.
  Duration get elapsed =>
      (_finishedAt ?? _clock()).difference(_startedAt) + _penalty;

  GameResult? get result => _result;

  TapResult tap(int value) {
    if (isFinished) {
      return TapResult.ignored;
    }

    if (value != _expectedNumber) {
      _penalty += mistakePenalty;
      return TapResult.miss;
    }

    if (_expectedNumber == board.size) {
      final finishedAt = _clock();
      _finishedAt = finishedAt;
      _result = GameResult(
        boardSide: board.side,
        elapsed: finishedAt.difference(_startedAt) + _penalty,
        completedAt: finishedAt,
      );
      return TapResult.finished;
    }

    _expectedNumber++;
    return TapResult.hit;
  }
}
