import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:slidingpuzzle/models/game_enums.dart';
import 'package:slidingpuzzle/models/puzzle_model.dart';
import 'package:slidingpuzzle/services/puzzle_service.dart';
import 'package:slidingpuzzle/services/sound_service.dart';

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
  group('4x4 puzzle service', () {
    test('solved board initialization is correct', () {
      expect(PuzzleService.solvedBoard(size: 4), [
        1, 2, 3, 4,
        5, 6, 7, 8,
        9, 10, 11, 12,
        13, 14, 15, 0,
      ]);
    });

    test('empty tile position is bottom-right in solved board', () {
      final board = PuzzleService.solvedBoard(size: 4);
      expect(PuzzleService.emptyIndex(board), 15);
      expect(PuzzleService.toRowCol(15, size: 4), (row: 3, col: 3));
    });

    test('valid and invalid movements work for 4x4', () {
      final board = PuzzleService.solvedBoard(size: 4); // empty at 15
      expect(PuzzleService.canMove(board, 14, size: 4), isTrue); // left of empty
      expect(PuzzleService.canMove(board, 11, size: 4), isTrue); // above empty
      expect(PuzzleService.canMove(board, 10, size: 4), isFalse); // diagonal
      expect(PuzzleService.canMove(board, 0, size: 4), isFalse); // far away

      final moved = PuzzleService.move(board, 14, size: 4);
      expect(moved, isNotNull);
      expect(moved![15], 15);
      expect(moved[14], 0);
    });

    test('solved-state detection works for 4x4', () {
      final solved = PuzzleService.solvedBoard(size: 4);
      final notSolved = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 15, 14, 0];
      expect(PuzzleService.isSolved(solved, size: 4), isTrue);
      expect(PuzzleService.isSolved(notSolved, size: 4), isFalse);
    });

    test('shuffle generates solvable non-solved 4x4 boards at all difficulties', () {
      final service = PuzzleService(random: Random(123));
      for (final difficulty in PuzzleDifficulty.values) {
        for (var i = 0; i < 15; i++) {
          final range = difficulty.scrambleRangeForSize(4);
          final board = service.shuffleWithMoveRange(
            size: 4,
            minMoves: range.min,
            maxMoves: range.max,
          );
          expect(board.length, 16);
          expect(board.toSet(), {0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15});
          expect(PuzzleService.isSolvable(board, size: 4), isTrue,
              reason: '${difficulty.label} 4x4 should be solvable');
          expect(PuzzleService.isSolved(board, size: 4), isFalse,
              reason: '${difficulty.label} 4x4 should not be solved');
        }
      }
    });
  });

  group('4x4 model behavior', () {
    test('start/pause/resume works for 4x4 mode', () {
      final model = PuzzleModel(
        puzzleService: PuzzleService(random: Random(7)),
        soundService: SoundService(createPlayers: false),
        size: 4,
      );

      model.startNewGame(size: 4, difficulty: PuzzleDifficulty.medium);
      expect(model.mode, PuzzleMode.advanced4x4);
      expect(model.size, 4);
      expect(model.status, GameStatus.playing);
      expect(model.board.length, 16);

      model.pauseGame();
      expect(model.status, GameStatus.paused);
      final board = model.board;
      final valid = PuzzleService.neighborsOfEmpty(model.board, size: 4).first;
      expect(model.moveTile(valid), isFalse);
      expect(model.board, board);

      model.resumeGame();
      expect(model.status, GameStatus.playing);
      model.dispose();
    });

    test('completion detection works for 4x4', () {
      final model = PuzzleModel(
        puzzleService: _FixedShuffleService([1,2,3,4,5,6,7,8,9,10,11,12,13,14,0,15]),
        soundService: SoundService(createPlayers: false),
        size: 4,
      );
      model.startNewGame(size: 4, difficulty: PuzzleDifficulty.easy);
      expect(model.moveTile(15), isTrue); // move tile 15 (index 15) into empty (index 14)
      expect(model.status, GameStatus.completed);
      expect(model.isSolved, isTrue);
      model.dispose();
    });
  });
}

