// ignore_for_file: prefer_initializing_formals
import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/puzzle_service.dart';
import '../services/sound_service.dart';
import 'game_enums.dart';

/// Holds the state for a sliding puzzle game session.
class PuzzleModel extends ChangeNotifier {
  PuzzleModel({
    PuzzleService? puzzleService,
    SoundService? soundService,
    int size = 3,
    PuzzleDifficulty difficulty = PuzzleDifficulty.easy,
  })  : _puzzleService = puzzleService ?? PuzzleService(),
        _soundService = soundService ?? SoundService(),
        _size = size,
        _difficulty = difficulty,
        _board = PuzzleService.solvedBoard(size: size);

  final PuzzleService _puzzleService;
  final SoundService _soundService;

  int _size;
  PuzzleDifficulty _difficulty;
  List<int> _board;
  int _moves = 0;
  int _elapsedSeconds = 0;
  GameStatus _status = GameStatus.notStarted;
  Timer? _timer;
  final List<List<int>> _history = [];
  int? _hintValue;
  String? _hintMessage;

  int get size => _size;
  PuzzleMode get mode => _size == 4 ? PuzzleMode.advanced4x4 : PuzzleMode.classic3x3;
  PuzzleDifficulty get difficulty => _difficulty;
  GameStatus get status => _status;
  List<int> get board => List<int>.unmodifiable(_board);
  int get moves => _moves;
  int get elapsedSeconds => _elapsedSeconds;
  bool get isSolved => _status == GameStatus.completed;
  bool get hasStarted => _status != GameStatus.notStarted;
  bool get isPlaying => _status == GameStatus.playing;
  bool get isPaused => _status == GameStatus.paused;
  bool get isRunning => _status == GameStatus.playing;
  bool get canMoveTiles => _status == GameStatus.playing;
  bool get soundEnabled => _soundService.enabled;
  bool get canUndo => _history.isNotEmpty && _status == GameStatus.playing;
  int? get hintValue => _hintValue;
  String? get hintMessage => _hintMessage;

  /// Formatted time as mm:ss.
  String get formattedTime {
    final minutes = _elapsedSeconds ~/ 60;
    final seconds = _elapsedSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  /// The target/solved arrangement for the current board size.
  List<int> get targetBoard => PuzzleService.solvedBoard(size: _size);

  Future<void> init() async {
    await _soundService.init();
  }

  /// Starts a new shuffled game. Resets moves and timer.
  void startNewGame({int? size, PuzzleDifficulty? difficulty}) {
    if (size != null) {
      _size = size;
    }
    if (difficulty != null) {
      _difficulty = difficulty;
    }
    _cancelTimer();
    final range = _difficulty.scrambleRangeForSize(_size);
    _board = _puzzleService.shuffleWithMoveRange(
      size: _size,
      minMoves: range.min,
      maxMoves: range.max,
    );
    _moves = 0;
    _elapsedSeconds = 0;
    _history.clear();
    _hintValue = null;
    _hintMessage = null;
    _status = GameStatus.playing;
    _startTimer();
    notifyListeners();
  }

  /// Restarts the game with a fresh shuffle at the same size/difficulty.
  void restart() {
    startNewGame(size: _size, difficulty: _difficulty);
  }

  /// Pauses the game (timer stops, moves blocked) while preserving progress.
  void pauseGame() {
    if (_status != GameStatus.playing) return;
    _status = GameStatus.paused;
    _cancelTimer();
    notifyListeners();
  }

  /// Resumes a paused game without resetting progress.
  void resumeGame() {
    if (_status != GameStatus.paused) return;
    _status = GameStatus.playing;
    _startTimer();
    notifyListeners();
  }

  /// Toggles pause/resume for the primary action button.
  void togglePauseResume() {
    if (_status == GameStatus.playing) {
      pauseGame();
    } else if (_status == GameStatus.paused) {
      resumeGame();
    }
  }

  /// Changes the selected difficulty for future/new games.
  /// Does not reset an active game by itself.
  void setDifficulty(PuzzleDifficulty difficulty) {
    if (_difficulty == difficulty) return;
    _difficulty = difficulty;
    notifyListeners();
  }

  /// Changes board mode (size). Resets to a fresh not-started board for that mode.
  /// Callers should confirm before using this during an active game.
  void setMode(PuzzleMode mode) {
    if (_size == mode.size) return;
    _cancelTimer();
    _size = mode.size;
    _board = PuzzleService.solvedBoard(size: _size);
    _moves = 0;
    _elapsedSeconds = 0;
    _history.clear();
    _hintValue = null;
    _hintMessage = null;
    _status = GameStatus.notStarted;
    notifyListeners();
  }

  /// Attempts to move the tile at [tileIndex].
  ///
  /// Returns true if the move was performed.
  bool moveTile(int tileIndex) {
    if (_status != GameStatus.playing) return false;

    final next = PuzzleService.move(_board, tileIndex, size: _size);
    if (next == null) return false;

    _history.add(List<int>.from(_board));
    _board = next;
    _moves++;
    _hintValue = null;
    _hintMessage = null;
    _soundService.playMove();

    if (PuzzleService.isSolved(_board, size: _size)) {
      _status = GameStatus.completed;
      _cancelTimer();
      _soundService.playComplete();
    }

    notifyListeners();
    return true;
  }

  /// Reverses the previous valid move. Preserves timer.
  bool undo() {
    if (!canUndo) return false;
    _board = _history.removeLast();
    if (_moves > 0) _moves--;
    _hintValue = null;
    _hintMessage = null;
    notifyListeners();
    return true;
  }

  /// Highlights a useful move without moving tiles.
  void requestHint() {
    if (_status != GameStatus.playing) return;
    final value = PuzzleService.suggestHint(_board, size: _size);
    _hintValue = value;
    _hintMessage = value == null
        ? 'No hint available right now.'
        : 'Try moving tile $value into the empty space.';
    notifyListeners();
  }

  void clearHint() {
    if (_hintValue == null && _hintMessage == null) return;
    _hintValue = null;
    _hintMessage = null;
    notifyListeners();
  }

  /// Toggles sound on/off.
  void toggleSound() {
    _soundService.toggle();
    notifyListeners();
  }

  void setSoundEnabled(bool value) {
    _soundService.setEnabled(value);
    notifyListeners();
  }

  /// Returns true if the tile at [index] can currently move.
  bool canMoveTile(int index) {
    if (_status != GameStatus.playing) return false;
    return PuzzleService.canMove(_board, index, size: _size);
  }

  void _startTimer() {
    _cancelTimer();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_status != GameStatus.playing) return;
      _elapsedSeconds++;
      notifyListeners();
    });
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  /// Stops the timer without resetting state (used when leaving screen/tests).
  void pauseTimer() {
    pauseGame();
  }

  @override
  void dispose() {
    _cancelTimer();
    _soundService.dispose();
    super.dispose();
  }
}








