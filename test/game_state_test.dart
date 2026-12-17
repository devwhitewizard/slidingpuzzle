import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:slidingpuzzle/models/game_enums.dart';
import 'package:slidingpuzzle/models/puzzle_model.dart';
import 'package:slidingpuzzle/services/puzzle_service.dart';
import 'package:slidingpuzzle/services/sound_service.dart';

PuzzleModel _makeModel({int seed = 1}) {
  return PuzzleModel(
    puzzleService: PuzzleService(random: Random(seed)),
    soundService: SoundService(createPlayers: false),
    size: 3,
  );
}

class _FixedShuffleService extends PuzzleService {
  _FixedShuffleService(this._board) : super(random: Random(0));
  final List<int> _board;

  @override
  List<int> shuffleWithMoveRange({
    int size = 3,
    required int minMoves,
    required int maxMoves,
  }) {
    return List<int>.from(_board);
  }
}

void main() {
  group('Game state transitions', () {
    test('starts in not started state', () {
      final model = _makeModel();
      expect(model.status, GameStatus.notStarted);
      expect(model.hasStarted, isFalse);
      expect(model.moves, 0);
      expect(model.elapsedSeconds, 0);
      model.dispose();
    });

    test('start, pause, resume, and restart work', () {
      final model = _makeModel();

      model.startNewGame(difficulty: PuzzleDifficulty.medium);
      expect(model.status, GameStatus.playing);
      expect(model.hasStarted, isTrue);
      expect(model.isPlaying, isTrue);
      expect(model.difficulty, PuzzleDifficulty.medium);

      final validIndex =
          PuzzleService.neighborsOfEmpty(model.board, size: 3).first;
      expect(model.moveTile(validIndex), isTrue);
      expect(model.moves, 1);

      model.pauseGame();
      expect(model.status, GameStatus.paused);
      expect(model.isPaused, isTrue);
      expect(model.isRunning, isFalse);
      final pausedMoves = model.moves;
      final pausedTime = model.elapsedSeconds;
      final pausedBoard = model.board;

      // While paused, moves are blocked and state is preserved.
      final anotherValid =
          PuzzleService.neighborsOfEmpty(model.board, size: 3).first;
      expect(model.moveTile(anotherValid), isFalse);
      expect(model.moves, pausedMoves);
      expect(model.elapsedSeconds, pausedTime);
      expect(model.board, pausedBoard);

      model.resumeGame();
      expect(model.status, GameStatus.playing);
      expect(model.isRunning, isTrue);
      expect(model.moves, pausedMoves);
      expect(model.board, pausedBoard);

      model.restart();
      expect(model.status, GameStatus.playing);
      expect(model.moves, 0);
      expect(model.elapsedSeconds, 0);
      expect(model.isSolved, isFalse);

      model.dispose();
    });

    test('completing a game stops timer and blocks further moves', () {
      // One move away from solved: empty at 8, tile 8 at 7.
      final model = PuzzleModel(
        puzzleService: _FixedShuffleService([1, 2, 3, 4, 5, 6, 7, 0, 8]),
        soundService: SoundService(createPlayers: false),
        size: 3,
      );

      model.startNewGame(difficulty: PuzzleDifficulty.easy);
      expect(model.status, GameStatus.playing);

      // Move tile 8 (index 8) into the empty space (index 7).
      expect(model.moveTile(8), isTrue);
      expect(model.status, GameStatus.completed);
      expect(model.isSolved, isTrue);
      expect(model.moves, 1);
      expect(model.isRunning, isFalse);

      // No moves after completion.
      expect(model.moveTile(7), isFalse);
      expect(model.moves, 1);

      model.dispose();
    });

    test('difficulty selection is stored for new games without resetting active game', () {
      final model = _makeModel();
      expect(model.difficulty, PuzzleDifficulty.easy);

      model.startNewGame(difficulty: PuzzleDifficulty.easy);
      final boardBefore = model.board;
      final movesBefore = model.moves;

      // Selecting difficulty alone should not reset an active game.
      model.setDifficulty(PuzzleDifficulty.hard);
      expect(model.difficulty, PuzzleDifficulty.hard);
      expect(model.status, GameStatus.playing);
      expect(model.board, boardBefore);
      expect(model.moves, movesBefore);

      model.dispose();
    });
  });

  group('Difficulty scrambling', () {
    test('all difficulty levels generate solvable, non-solved 3x3 boards', () {
      final service = PuzzleService(random: Random(42));

      for (final difficulty in PuzzleDifficulty.values) {
        for (var i = 0; i < 20; i++) {
          final range = difficulty.scrambleRange;
          final board = service.shuffleWithMoveRange(
            size: 3,
            minMoves: range.min,
            maxMoves: range.max,
          );
          expect(PuzzleService.isSolvable(board, size: 3), isTrue,
              reason: '${difficulty.label} should be solvable');
          expect(PuzzleService.isSolved(board, size: 3), isFalse,
              reason: '${difficulty.label} should not be already solved');
          expect(board.toSet(), {0, 1, 2, 3, 4, 5, 6, 7, 8});
        }
      }
    });

    test('easy scramble is shorter/easier than hard on average (move distance proxy)', () {
      // Proxy: count tiles out of place after shuffle. Hard should generally be more scrambled.
      double avgOutOfPlace(PuzzleDifficulty difficulty) {
        final service = PuzzleService(random: Random(99));
        var total = 0;
        const samples = 60;
        for (var i = 0; i < samples; i++) {
          final range = difficulty.scrambleRange;
          final board = service.shuffleWithMoveRange(
            size: 3,
            minMoves: range.min,
            maxMoves: range.max,
          );
          for (var j = 0; j < board.length; j++) {
            final solved = PuzzleService.solvedBoard(size: 3)[j];
            if (board[j] != solved) total++;
          }
        }
        return total / samples;
      }

      final easy = avgOutOfPlace(PuzzleDifficulty.easy);
      final hard = avgOutOfPlace(PuzzleDifficulty.hard);
      expect(hard, greaterThan(easy));
    });
  });
}
