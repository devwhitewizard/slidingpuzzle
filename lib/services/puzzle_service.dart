import 'dart:math';

/// Pure puzzle logic for an N x N sliding puzzle.
///
/// The board is represented as a flat list of length `size * size`.
/// The value `0` represents the empty space.
class PuzzleService {
  PuzzleService({Random? random}) : _random = random ?? Random();

  final Random _random;

  /// Returns the solved board for a given [size] (default 3x3).
  static List<int> solvedBoard({int size = 3}) {
    final total = size * size;
    return List<int>.generate(total, (i) => i == total - 1 ? 0 : i + 1);
  }

  /// Returns true when [board] matches the solved arrangement.
  static bool isSolved(List<int> board, {int size = 3}) {
    final solved = solvedBoard(size: size);
    if (board.length != solved.length) return false;
    for (var i = 0; i < board.length; i++) {
      if (board[i] != solved[i]) return false;
    }
    return true;
  }

  /// Returns the index of the empty space (0) in [board].
  static int emptyIndex(List<int> board) => board.indexOf(0);

  /// Converts a flat [index] to (row, col).
  static ({int row, int col}) toRowCol(int index, {int size = 3}) {
    return (row: index ~/ size, col: index % size);
  }

  /// Converts (row, col) to a flat index.
  static int toIndex(int row, int col, {int size = 3}) => row * size + col;

  /// Returns true if the tile at [tileIndex] can move into the empty space.
  static bool canMove(List<int> board, int tileIndex, {int size = 3}) {
    if (tileIndex < 0 || tileIndex >= board.length) return false;
    if (board[tileIndex] == 0) return false;

    final empty = emptyIndex(board);
    final tilePos = toRowCol(tileIndex, size: size);
    final emptyPos = toRowCol(empty, size: size);

    final rowDiff = (tilePos.row - emptyPos.row).abs();
    final colDiff = (tilePos.col - emptyPos.col).abs();

    // Adjacent horizontally or vertically (not diagonal).
    return (rowDiff == 1 && colDiff == 0) || (rowDiff == 0 && colDiff == 1);
  }

  /// Returns the list of tile indices adjacent to the empty space.
  static List<int> neighborsOfEmpty(List<int> board, {int size = 3}) {
    final empty = emptyIndex(board);
    final pos = toRowCol(empty, size: size);
    final neighbors = <int>[];

    const deltas = <({int dr, int dc})>[
      (dr: -1, dc: 0),
      (dr: 1, dc: 0),
      (dr: 0, dc: -1),
      (dr: 0, dc: 1),
    ];

    for (final d in deltas) {
      final r = pos.row + d.dr;
      final c = pos.col + d.dc;
      if (r >= 0 && r < size && c >= 0 && c < size) {
        neighbors.add(toIndex(r, c, size: size));
      }
    }

    return neighbors;
  }

  /// Moves the tile at [tileIndex] into the empty space.
  ///
  /// Returns a new board list if the move is valid, otherwise returns null.
  static List<int>? move(List<int> board, int tileIndex, {int size = 3}) {
    if (!canMove(board, tileIndex, size: size)) return null;

    final empty = emptyIndex(board);
    final next = List<int>.from(board);
    next[empty] = next[tileIndex];
    next[tileIndex] = 0;
    return next;
  }

  /// Shuffles the puzzle by applying a series of valid random moves from the
  /// solved state. This guarantees the resulting board is solvable.
  ///
  /// - [moves] controls how many random moves are applied.
  /// - Avoids immediately reversing the previous move when possible.
  /// - Ensures the final board is not already solved.
  List<int> shuffle({int size = 3, int moves = 120}) {
    var board = solvedBoard(size: size);
    int? previousEmpty;

    for (var i = 0; i < moves; i++) {
      final neighbors = neighborsOfEmpty(board, size: size);

      // Avoid reversing the previous move when there is another option.
      var candidates = neighbors
          .where((n) => n != previousEmpty)
          .toList(growable: false);
      if (candidates.isEmpty) {
        candidates = neighbors;
      }

      final chosen = candidates[_random.nextInt(candidates.length)];
      previousEmpty = emptyIndex(board);
      board = move(board, chosen, size: size)!;
    }

    // Guarantee the shuffled board is not already solved.
    if (isSolved(board, size: size)) {
      final neighbors = neighborsOfEmpty(board, size: size);
      // Pick a move that doesn't undo nothing (any move works here).
      final chosen = neighbors[_random.nextInt(neighbors.length)];
      board = move(board, chosen, size: size)!;
      // If somehow still solved (impossible for size>1), apply one more.
      if (isSolved(board, size: size) && neighbors.length > 1) {
        final chosen2 = neighbors.firstWhere((n) => n != chosen);
        board = move(solvedBoard(size: size), chosen2, size: size)!;
      }
    }

    return board;
  }

  /// Shuffles using a random move count within [minMoves]..[maxMoves] (inclusive).
  ///
  /// Guarantees:
  /// - board is solvable
  /// - board is not already solved
  /// - move count is within [minMoves, maxMoves] (inclusive)
  /// - avoids immediately reversing the previous move when possible
  List<int> shuffleWithMoveRange({
    int size = 3,
    required int minMoves,
    required int maxMoves,
  }) {
    assert(minMoves > 0);
    assert(maxMoves >= minMoves);

    final isEasy = maxMoves <= (size == 3 ? 5 : 8);
    final attempts = isEasy ? 40 : 120;
    List<int>? best;
    var bestScore = 1 << 30;

    for (var attempt = 0; attempt < attempts; attempt++) {
      final moves = minMoves + _random.nextInt(maxMoves - minMoves + 1);
      final board = shuffle(size: size, moves: moves);
      if (isSolved(board, size: size) || !isSolvable(board, size: size)) {
        continue;
      }
      if (!isEasy) return board;

      // For Easy: prefer simpler, more predictable layouts.
      final score = _easyDifficultyScore(board, size: size);
      if (score < bestScore) {
        bestScore = score;
        best = board;
        // Very simple board found; good enough.
        if (score <= size * 2) return board;
      }
    }

    if (best != null) return best;

    // Fallback: deterministic extra walk from a fresh solved board.
    final fallbackMoves = maxMoves;
    final board = shuffle(size: size, moves: fallbackMoves);
    if (!isSolved(board, size: size)) return board;

    // Extremely unlikely: force one more valid move.
    final neighbors = neighborsOfEmpty(board, size: size);
    return move(board, neighbors.first, size: size) ?? board;
  }

  /// Lower score = simpler/easier board.
  static int _easyDifficultyScore(List<int> board, {int size = 3}) {
    return manhattanDistance(board, size: size) * 2 + misplacedTiles(board, size: size);
  }

  /// Sum of Manhattan distances of tiles from their solved positions.
  static int manhattanDistance(List<int> board, {int size = 3}) {
    var total = 0;
    for (var i = 0; i < board.length; i++) {
      final value = board[i];
      if (value == 0) continue;
      final goalIndex = value - 1;
      final current = toRowCol(i, size: size);
      final goal = toRowCol(goalIndex, size: size);
      total += (current.row - goal.row).abs() + (current.col - goal.col).abs();
    }
    return total;
  }

  /// Count of non-empty tiles not in their solved position.
  static int misplacedTiles(List<int> board, {int size = 3}) {
    var count = 0;
    for (var i = 0; i < board.length; i++) {
      final value = board[i];
      if (value == 0) continue;
      if (value != i + 1) count++;
    }
    return count;
  }

  /// Suggests a useful next tile value to move toward the solved state.
  /// Returns null if board is already solved or no move exists.
  static int? suggestHint(List<int> board, {int size = 3}) {
    if (isSolved(board, size: size)) return null;
    final neighbors = neighborsOfEmpty(board, size: size);
    if (neighbors.isEmpty) return null;

    // For small puzzles / shallow states, prefer a short-solution move.
    final bfsMove = _bfsHint(board, size: size, maxDepth: size == 3 ? 24 : 12);
    if (bfsMove != null) return board[bfsMove];

    // Fallback heuristic: minimize Manhattan distance after move.
    int? bestIndex;
    var bestScore = 1 << 30;
    for (final idx in neighbors) {
      final next = move(board, idx, size: size);
      if (next == null) continue;
      final score = manhattanDistance(next, size: size) * 4 + misplacedTiles(next, size: size);
      if (score < bestScore) {
        bestScore = score;
        bestIndex = idx;
      }
    }
    return bestIndex == null ? null : board[bestIndex];
  }

  /// BFS to find first move on a shortest path. Returns tile index to move.
  static int? _bfsHint(List<int> board, {required int size, required int maxDepth}) {
    final startKey = board.join(',');
    final goal = solvedBoard(size: size).join(',');
    if (startKey == goal) return null;

    // Each entry: board state and first move index taken from start.
    final queue = <({List<int> board, int? firstMove})>[];
    final seen = <String>{startKey};

    for (final idx in neighborsOfEmpty(board, size: size)) {
      final next = move(board, idx, size: size);
      if (next == null) continue;
      final key = next.join(',');
      if (seen.contains(key)) continue;
      if (key == goal) return idx;
      seen.add(key);
      queue.add((board: next, firstMove: idx));
    }

    var head = 0;
    var depth = 1;
    // BFS levels; depth counts moves already applied.
    while (head < queue.length && depth < maxDepth) {
      final levelCount = queue.length - head;
      depth++;
      for (var i = 0; i < levelCount; i++) {
        final current = queue[head++];
        for (final idx in neighborsOfEmpty(current.board, size: size)) {
          final next = move(current.board, idx, size: size);
          if (next == null) continue;
          final key = next.join(',');
          if (seen.contains(key)) continue;
          if (key == goal) return current.firstMove;
          seen.add(key);
          // Limit memory for 4x4.
          if (seen.length > 20000) return null;
          queue.add((board: next, firstMove: current.firstMove));
        }
      }
    }
    return null;
  }

  static bool isSolvable(List<int> board, {int size = 3}) {
    final flat = board.where((v) => v != 0).toList(growable: false);
    var inversions = 0;
    for (var i = 0; i < flat.length; i++) {
      for (var j = i + 1; j < flat.length; j++) {
        if (flat[i] > flat[j]) inversions++;
      }
    }

    if (size.isOdd) {
      return inversions.isEven;
    }

    // Even grid: count blank row from bottom (1-based).
    final emptyRowFromTop = toRowCol(emptyIndex(board), size: size).row;
    final emptyRowFromBottom = size - emptyRowFromTop;
    if (emptyRowFromBottom.isEven) {
      return inversions.isOdd;
    } else {
      return inversions.isEven;
    }
  }

  /// Returns a human-readable board string (useful for debugging/tests).
  static String boardToString(List<int> board, {int size = 3}) {
    final buffer = StringBuffer();
    for (var r = 0; r < size; r++) {
      for (var c = 0; c < size; c++) {
        final v = board[toIndex(r, c, size: size)];
        buffer.write(v == 0 ? ' . ' : '${v.toString().padLeft(2, ' ')} ');
      }
      if (r < size - 1) buffer.writeln();
    }
    return buffer.toString();
  }
}




