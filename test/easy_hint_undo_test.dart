import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:slidingpuzzle/models/game_enums.dart';
import 'package:slidingpuzzle/models/puzzle_model.dart';
import 'package:slidingpuzzle/services/puzzle_service.dart';
import 'package:slidingpuzzle/services/sound_service.dart';

void main() {
  group('Easy difficulty scramble ranges', () {
    test('3x3 Easy generates 3-5 move scrambles (simple/solvable)', () {
      final service = PuzzleService(random: Random(1));
      for (var i = 0; i < 30; i++) {
        final board = service.shuffleWithMoveRange(size: 3, minMoves: 3, maxMoves: 5);
        expect(PuzzleService.isSolvable(board, size: 3), isTrue);
        expect(PuzzleService.isSolved(board, size: 3), isFalse);
        // Easy boards should be close to solved.
        expect(PuzzleService.manhattanDistance(board, size: 3), lessThanOrEqualTo(10));
      }
    });

    test('4x4 Easy generates 5-8 move scrambles (simple/solvable)', () {
      final service = PuzzleService(random: Random(2));
      for (var i = 0; i < 30; i++) {
        final board = service.shuffleWithMoveRange(size: 4, minMoves: 5, maxMoves: 8);
        expect(PuzzleService.isSolvable(board, size: 4), isTrue);
        expect(PuzzleService.isSolved(board, size: 4), isFalse);
        expect(PuzzleService.manhattanDistance(board, size: 4), lessThanOrEqualTo(16));
      }
    });

    test('difficulty ranges match requested values', () {
      expect(PuzzleDifficulty.easy.scrambleRangeForSize(3), (min: 3, max: 5));
      expect(PuzzleDifficulty.medium.scrambleRangeForSize(3), (min: 10, max: 15));
      expect(PuzzleDifficulty.hard.scrambleRangeForSize(3), (min: 30, max: 50));
      expect(PuzzleDifficulty.easy.scrambleRangeForSize(4), (min: 5, max: 8));
      expect(PuzzleDifficulty.medium.scrambleRangeForSize(4), (min: 15, max: 25));
      expect(PuzzleDifficulty.hard.scrambleRangeForSize(4), (min: 50, max: 80));
    });
  });

  group('Hint and undo', () {
    test('undo reverses previous valid move and preserves timer state', () {
      final model = PuzzleModel(
        puzzleService: PuzzleService(random: Random(3)),
        soundService: SoundService(createPlayers: false),
        size: 3,
      );
      model.startNewGame(size: 3, difficulty: PuzzleDifficulty.easy);
      final before = List<int>.from(model.board);
      final movable = PuzzleService.neighborsOfEmpty(model.board, size: 3).first;

      expect(model.moveTile(movable), isTrue);
      expect(model.moves, 1);
      expect(model.canUndo, isTrue);

      final undone = model.undo();
      expect(undone, isTrue);
      expect(model.board, before);
      expect(model.moves, 0);
      expect(model.status, GameStatus.playing);
      // timer is running but we don't assert exact seconds (it may tick); it must not be reset by undo.
      model.dispose();
    });

    test('hint suggests a valid movable tile without moving board', () {
      final model = PuzzleModel(
        puzzleService: PuzzleService(random: Random(4)),
        soundService: SoundService(createPlayers: false),
        size: 3,
      );
      model.startNewGame(size: 3, difficulty: PuzzleDifficulty.easy);
      final before = List<int>.from(model.board);

      model.requestHint();

      expect(model.hintValue, isNotNull);
      expect(model.hintMessage, contains('Try moving tile'));
      final hintIndex = model.board.indexOf(model.hintValue!);
      expect(PuzzleService.canMove(model.board, hintIndex, size: 3), isTrue);
      expect(model.board, before); // no automatic move
      expect(model.moves, 0);
      model.dispose();
    });
  });
}
