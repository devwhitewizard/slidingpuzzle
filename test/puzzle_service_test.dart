import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:slidingpuzzle/models/puzzle_model.dart';
import 'package:slidingpuzzle/services/puzzle_service.dart';
import 'package:slidingpuzzle/services/sound_service.dart';

void main() {
  group('PuzzleService', () {
    test('solvedBoard returns the canonical 3x3 solved arrangement', () {
      expect(PuzzleService.solvedBoard(size: 3), [1, 2, 3, 4, 5, 6, 7, 8, 0]);
    });

    test('isSolved detects solved and unsolved boards', () {
      expect(PuzzleService.isSolved([1, 2, 3, 4, 5, 6, 7, 8, 0]), isTrue);
      expect(PuzzleService.isSolved([1, 2, 3, 4, 5, 6, 7, 0, 8]), isFalse);
    });

    test('emptyIndex finds the empty space', () {
      expect(PuzzleService.emptyIndex([1, 2, 3, 4, 5, 6, 7, 8, 0]), 8);
      expect(PuzzleService.emptyIndex([1, 2, 3, 4, 0, 6, 7, 5, 8]), 4);
      expect(PuzzleService.emptyIndex([0, 1, 2, 3, 4, 5, 6, 7, 8]), 0);
    });

    group('canMove / valid and invalid movements', () {
      test('allows a tile adjacent to the empty space (horizontal/vertical)', () {
        // Empty at index 4 (center). Adjacent are 1 (up), 3 (left), 5 (right), 7 (down).
        const board = [1, 2, 3, 4, 0, 6, 7, 5, 8];

        expect(PuzzleService.canMove(board, 1), isTrue); // above
        expect(PuzzleService.canMove(board, 3), isTrue); // left
        expect(PuzzleService.canMove(board, 5), isTrue); // right
        expect(PuzzleService.canMove(board, 7), isTrue); // below
      });

      test('rejects tiles not adjacent to the empty space', () {
        const board = [1, 2, 3, 4, 0, 6, 7, 5, 8];

        expect(PuzzleService.canMove(board, 0), isFalse); // diagonal
        expect(PuzzleService.canMove(board, 2), isFalse); // diagonal
        expect(PuzzleService.canMove(board, 6), isFalse); // diagonal
        expect(PuzzleService.canMove(board, 8), isFalse); // diagonal
        expect(PuzzleService.canMove(board, 4), isFalse); // empty space itself
      });

      test('rejects out-of-bounds indices', () {
        const board = [1, 2, 3, 4, 5, 6, 7, 8, 0];
        expect(PuzzleService.canMove(board, -1), isFalse);
        expect(PuzzleService.canMove(board, 9), isFalse);
      });

      test('allows valid move when empty space is in a corner', () {
        // Empty at index 8 (bottom-right). Adjacent are 5 (up) and 7 (left).
        const board = [1, 2, 3, 4, 5, 6, 7, 8, 0];

        expect(PuzzleService.canMove(board, 5), isTrue);
        expect(PuzzleService.canMove(board, 7), isTrue);
        expect(PuzzleService.canMove(board, 4), isFalse);
        expect(PuzzleService.canMove(board, 0), isFalse);
      });
    });

    group('move', () {
      test('moves a valid tile into the empty space', () {
        const board = [1, 2, 3, 4, 5, 6, 7, 8, 0];
        final next = PuzzleService.move(board, 7); // move 8 left into empty

        expect(next, [1, 2, 3, 4, 5, 6, 7, 0, 8]);
      });

      test('returns null for an invalid move', () {
        const board = [1, 2, 3, 4, 5, 6, 7, 8, 0];
        final next = PuzzleService.move(board, 0); // not adjacent

        expect(next, isNull);
      });

      test('does not mutate the original board', () {
        final board = [1, 2, 3, 4, 5, 6, 7, 8, 0];
        final original = List<int>.from(board);

        PuzzleService.move(board, 7);

        expect(board, original);
      });
    });

    group('shuffle', () {
      test('produces a solvable board', () {
        final service = PuzzleService(random: Random(42));

        for (var i = 0; i < 50; i++) {
          final board = service.shuffle(size: 3, moves: 120);
          expect(
            PuzzleService.isSolvable(board, size: 3),
            isTrue,
            reason: 'Shuffled board should be solvable: $board',
          );
        }
      });

      test('produces a board that is not already solved', () {
        final service = PuzzleService(random: Random(7));

        for (var i = 0; i < 50; i++) {
          final board = service.shuffle(size: 3, moves: 120);
          expect(
            PuzzleService.isSolved(board, size: 3),
            isFalse,
            reason: 'Shuffled board should not be solved: $board',
          );
        }
      });

      test('produces a valid permutation of the 3x3 board', () {
        final service = PuzzleService(random: Random(99));
        final board = service.shuffle(size: 3, moves: 120);

        expect(board.length, 9);
        expect(board.toSet(), {0, 1, 2, 3, 4, 5, 6, 7, 8});
      });

      test('is deterministic with the same random seed', () {
        final a = PuzzleService(random: Random(123)).shuffle(size: 3, moves: 80);
        final b = PuzzleService(random: Random(123)).shuffle(size: 3, moves: 80);

        expect(a, b);
      });
    });

    group('isSolvable', () {
      test('returns true for the solved board', () {
        expect(PuzzleService.isSolvable([1, 2, 3, 4, 5, 6, 7, 8, 0]), isTrue);
      });

      test('returns true for a known solvable configuration', () {
        // One valid move from solved state is solvable.
        expect(PuzzleService.isSolvable([1, 2, 3, 4, 5, 6, 7, 0, 8]), isTrue);
      });

      test('returns false for a known unsolvable configuration', () {
        // Swapping 7 and 8 in the solved board creates an unsolvable 3x3.
        expect(PuzzleService.isSolvable([1, 2, 3, 4, 5, 6, 8, 7, 0]), isFalse);
      });
    });
  });

  group('PuzzleModel move counter behavior', () {
    test('increments move counter only for valid moves', () {
      final model = PuzzleModel(puzzleService: PuzzleService(random: Random(1)), soundService: SoundService(createPlayers: false), size: 3);

      model.startNewGame(size: 3);
      // Timer is cancelled by dispose() at the end of the test.
      expect(model.moves, 0);

      final board = model.board;
      final validIndex = PuzzleService.neighborsOfEmpty(board, size: 3).first;
      final invalidIndex = List<int>.generate(board.length, (i) => i).firstWhere(
        (i) => board[i] != 0 && !PuzzleService.canMove(board, i, size: 3),
      );

      final movedInvalid = model.moveTile(invalidIndex);
      expect(movedInvalid, isFalse);
      expect(model.moves, 0);

      final movedValid = model.moveTile(validIndex);
      expect(movedValid, isTrue);
      expect(model.moves, 1);

      model.dispose();
    });

    test('restart resets move counter and time state', () {
      final model = PuzzleModel(puzzleService: PuzzleService(random: Random(2)), soundService: SoundService(createPlayers: false), size: 3);

      model.startNewGame(size: 3);
      // Timer is cancelled by dispose() at the end of the test.
      final validIndex =
          PuzzleService.neighborsOfEmpty(model.board, size: 3).first;
      model.moveTile(validIndex);
      expect(model.moves, 1);

      model.restart();
      // Timer is cancelled by dispose() at the end of the test.
      expect(model.moves, 0);
      expect(model.elapsedSeconds, 0);
      expect(model.isSolved, isFalse);
      expect(model.hasStarted, isTrue);

      model.dispose();
    });
  });
}


