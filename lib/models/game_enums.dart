/// High-level game state for the puzzle session.
enum GameStatus {
  notStarted,
  playing,
  paused,
  completed,
}

/// Supported board modes.
enum PuzzleMode {
  classic3x3,
  advanced4x4,
}

extension PuzzleModeX on PuzzleMode {
  int get size {
    switch (this) {
      case PuzzleMode.classic3x3:
        return 3;
      case PuzzleMode.advanced4x4:
        return 4;
    }
  }

  String get label {
    switch (this) {
      case PuzzleMode.classic3x3:
        return '3x3 Classic';
      case PuzzleMode.advanced4x4:
        return '4x4 Advanced';
    }
  }

  String get shortLabel {
    switch (this) {
      case PuzzleMode.classic3x3:
        return '3x3';
      case PuzzleMode.advanced4x4:
        return '4x4';
    }
  }
}

/// Difficulty controls how many valid scramble moves are applied.
enum PuzzleDifficulty {
  easy,
  medium,
  hard,
}

extension PuzzleDifficultyX on PuzzleDifficulty {
  String get label {
    switch (this) {
      case PuzzleDifficulty.easy:
        return 'Easy';
      case PuzzleDifficulty.medium:
        return 'Medium';
      case PuzzleDifficulty.hard:
        return 'Hard';
    }
  }

  /// Inclusive scramble move range for a board [size].
  ({int min, int max}) scrambleRangeForSize(int size) {
    if (size >= 4) {
      switch (this) {
        case PuzzleDifficulty.easy:
          return (min: 5, max: 8);
        case PuzzleDifficulty.medium:
          return (min: 15, max: 25);
        case PuzzleDifficulty.hard:
          return (min: 50, max: 80);
      }
    }

    // Default/3x3 ranges.
    switch (this) {
      case PuzzleDifficulty.easy:
        return (min: 3, max: 5);
      case PuzzleDifficulty.medium:
        return (min: 10, max: 15);
      case PuzzleDifficulty.hard:
        return (min: 30, max: 50);
    }
  }

  /// Backward-compatible 3x3 range.
  ({int min, int max}) get scrambleRange => scrambleRangeForSize(3);

  /// Default move count used when no randomization is needed (e.g. tests can
  /// still pass an explicit move count to the service).
  int get defaultScrambleMoves {
    switch (this) {
      case PuzzleDifficulty.easy:
        return 15;
      case PuzzleDifficulty.medium:
        return 32;
      case PuzzleDifficulty.hard:
        return 65;
    }
  }
}
