import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/puzzle_service.dart';
import '../services/sound_service.dart';

/// Holds the state for a sliding puzzle game session.
class PuzzleModel extends ChangeNotifier {
  PuzzleModel({
    PuzzleService? puzzleService,
    SoundService? soundService,
    int size = 3,
  })  : _puzzleService = puzzleService ?? PuzzleService(),
        _soundService = soundService ?? SoundService(),
        _size = size,
        _board = PuzzleService.solvedBoard(size: size);

  final PuzzleService _puzzleService;
  final SoundService _soundService;

  int _size;
  List<int> _board;
  int _moves = 0;
  int _elapsedSeconds = 0;
  bool _isRunning = false;
  bool _hasStarted = false;
  bool _isSolved = false;
  Timer? _timer;

  int get size => _size;
  List<int> get board => List<int>.unmodifiable(_board);
  int get moves => _moves;
  int get elapsedSeconds => _elapsedSeconds;
  bool get isRunning => _isRunning;
  bool get hasStarted => _hasStarted;
  bool get isSolved => _isSolved;
  bool get soundEnabled => _soundService.enabled;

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
  void startNewGame({int? size}) {
    if (size != null) {
      _size = size;
    }
    _timer?.cancel();
    _board = _puzzleService.shuffle(size: _size);
    _moves = 0;
    _elapsedSeconds = 0;
    _isSolved = false;
    _hasStarted = true;
    _isRunning = true;
    _startTimer();
    notifyListeners();
  }

  /// Restarts the game with a fresh shuffle at the same size.
  void restart() {
    startNewGame(size: _size);
  }

  /// Attempts to move the tile at [tileIndex].
  ///
  /// Returns true if the move was performed.
  bool moveTile(int tileIndex) {
    if (!_hasStarted || _isSolved) return false;

    final next = PuzzleService.move(_board, tileIndex, size: _size);
    if (next == null) return false;

    _board = next;
    _moves++;
    _soundService.playMove();

    if (PuzzleService.isSolved(_board, size: _size)) {
      _isSolved = true;
      _isRunning = false;
      _timer?.cancel();
      _soundService.playComplete();
    }

    notifyListeners();
    return true;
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
    if (!_hasStarted || _isSolved) return false;
    return PuzzleService.canMove(_board, index, size: _size);
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_isRunning) return;
      _elapsedSeconds++;
      notifyListeners();
    });
  }

  /// Stops the timer without resetting state (used when leaving screen).
  void pauseTimer() {
    _isRunning = false;
    _timer?.cancel();
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _soundService.dispose();
    super.dispose();
  }
}



