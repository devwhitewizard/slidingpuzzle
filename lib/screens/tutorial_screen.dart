import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/game_enums.dart';
import '../services/puzzle_service.dart';
import '../widgets/puzzle_board.dart';
import '../widgets/target_pattern.dart';

class TutorialScreen extends StatefulWidget {
  const TutorialScreen({super.key, this.initialMode = PuzzleMode.classic3x3});

  final PuzzleMode initialMode;

  static const String seenKey = 'tutorial_seen_v1';

  static Future<bool> hasSeenTutorial() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(seenKey) ?? false;
    } catch (_) {
      return false; // fail open: don't block app
    }
  }

  static Future<void> markSeen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(seenKey, true);
    } catch (_) {
      // ignore storage errors
    }
  }

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _Lesson {
  const _Lesson({
    required this.title,
    required this.instruction,
    required this.board,
    required this.suggestedValue,
    required this.requireSuggested,
  });

  final String title;
  final String instruction;
  final List<int> board;
  final int? suggestedValue;
  final bool requireSuggested; // if true, only suggested tile advances
}

class _TutorialScreenState extends State<TutorialScreen> {
  late List<_Lesson> _lessons;
  int _lessonIndex = 0;
  late List<int> _board;
  bool _lessonCompleted = false;
  bool _tutorialCompleted = false;
  String? _feedback;
  bool _feedbackIsError = false;
  int _totalMoves = 0;

  @override
  void initState() {
    super.initState();
    _buildLessons();
    _loadLesson(0);
  }

  void _buildLessons() {
    _lessons = const [
      _Lesson(
        title: 'Lesson 1: Move a tile',
        instruction:
            'Tap the highlighted tile to move it into the empty space. Only tiles next to the empty space can move.',
        board: [1, 2, 3, 4, 6, 5, 7, 8, 0], // empty at 8; tile 5 (index 5) is movable
        suggestedValue: 5,
        requireSuggested: true,
      ),
      _Lesson(
        title: 'Lesson 2: Find another movable tile',
        instruction:
            'Good! Now tap the highlighted tile. Remember: tiles must be directly next to the empty space.',
        board: [1, 2, 3, 4, 6, 0, 7, 8, 5], // after lesson 1; empty at 5; tile 6 (index 4) movable
        suggestedValue: 6,
        requireSuggested: true,
      ),
      _Lesson(
        title: 'Lesson 3: Understand the empty space',
        instruction:
            'The empty space is what lets tiles slide. Make any valid move by tapping a tile next to the empty space.',
        board: [1, 2, 3, 4, 0, 6, 7, 8, 5], // after lesson 2; empty at 4; valid: 2,4,6,8
        suggestedValue: 2,
        requireSuggested: false, // any valid move is accepted
      ),
      _Lesson(
        title: 'Lesson 4: Complete a small practice puzzle',
        instruction:
            'Now solve this small practice puzzle. Slide tiles until the numbers are in order.',
        board: [1, 2, 3, 4, 0, 6, 7, 5, 8], // 2 moves from solved (5 then 8)
        suggestedValue: 5,
        requireSuggested: false,
      ),
    ];
  }

  void _loadLesson(int index) {
    setState(() {
      _lessonIndex = index;
      _board = List<int>.from(_lessons[index].board);
      _lessonCompleted = false;
      _tutorialCompleted = false;
      _feedback = null;
      _feedbackIsError = false;
    });
  }

  void _restartTutorial() {
    setState(() {
      _totalMoves = 0;
    });
    _loadLesson(0);
  }

  void _showFeedback(String message, {bool error = false}) {
    setState(() {
      _feedback = message;
      _feedbackIsError = error;
    });
  }

  void _handleTileTap(int tileIndex) {
    if (_tutorialCompleted) return;
    if (_lessonCompleted && _lessonIndex < 3) return; // wait for Next

    final lesson = _lessons[_lessonIndex];
    final value = _board[tileIndex];
    if (value == 0) return;

    final canMove = PuzzleService.canMove(_board, tileIndex, size: 3);
    if (!canMove) {
      _showFeedback('That tile can\'t move. Choose a tile next to the empty space.', error: true);
      return;
    }

    if (lesson.requireSuggested && value != lesson.suggestedValue) {
      _showFeedback('Try the highlighted tile for this step.', error: true);
      return;
    }

    final moved = PuzzleService.move(_board, tileIndex, size: 3);
    if (moved == null) {
      _showFeedback('That move is not allowed.', error: true);
      return;
    }

    setState(() {
      _board = moved;
      _totalMoves++;
      _feedbackIsError = false;
    });

    final solved = PuzzleService.isSolved(_board, size: 3);

    if (_lessonIndex == 3) {
      if (solved) {
        setState(() {
          _lessonCompleted = true;
          _tutorialCompleted = true;
          _feedback = 'Puzzle completed! Great job.';
        });
      } else {
        // gentle guidance: suggest next optimal-ish simple hint
        final hint = _suggestedNextValue(_board);
        setState(() {
          _feedback = hint != null
              ? 'Nice move! Try tile $hint next.'
              : 'Nice move! Keep going.';
        });
      }
      return;
    }

    // Lessons 1-3
    if (_lessonIndex == 2) {
      // any valid move completes lesson 3
      setState(() {
        _lessonCompleted = true;
        _feedback = 'Nice! You used the empty space to slide a tile.';
      });
      return;
    }

    // Lessons 1-2 required the suggested tile
    setState(() {
      _lessonCompleted = true;
      _feedback = 'Great move!';
    });
  }

  int? _suggestedNextValue(List<int> board) {
    // For the known lesson 4 board states, give a friendly hint.
    // General fallback: pick a movable tile that is not in its solved position or any movable.
    const solutionHints = <String, int>{
      '1,2,3,4,0,6,7,5,8': 5, // move 5 up
      '1,2,3,4,5,6,7,0,8': 8, // move 8 right
      '1,2,3,4,6,0,7,5,8': 6, // move 6 left
      '1,2,3,4,6,5,7,0,8': 5, // move 5 up
      '1,2,3,4,6,5,0,7,8': 7, // move 7 up
      '1,2,3,4,0,5,7,6,8': 6, // move 6 left
      '1,2,3,0,4,5,7,6,8': 4, // move 4 right etc
    };
    final key = board.join(',');
    if (solutionHints.containsKey(key)) return solutionHints[key];
    // fallback: any movable tile
    final neighbors = PuzzleService.neighborsOfEmpty(board, size: 3);
    if (neighbors.isEmpty) return null;
    return board[neighbors.first];
  }

  void _nextLesson() {
    if (_lessonIndex < _lessons.length - 1) {
      _loadLesson(_lessonIndex + 1);
    }
  }

  Future<void> _finish() async {
    await TutorialScreen.markSeen();
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final lesson = _lessons[_lessonIndex];
    final showNext = _lessonCompleted && !_tutorialCompleted && _lessonIndex < 3;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF8F1E5), Color(0xFFEEDCC3), Color(0xFFE6D0AE)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildTopBar(),
                    const SizedBox(height: 10),
                    _buildProgress(),
                    const SizedBox(height: 12),
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth >= 760;
                          final boardCard = _buildBoardCard(lesson);
                          final infoCard = _buildInfoCard(lesson, showNext);
                          if (wide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 5, child: SingleChildScrollView(child: boardCard)),
                                const SizedBox(width: 16),
                                Expanded(flex: 4, child: SingleChildScrollView(child: infoCard)),
                              ],
                            );
                          }
                          return SingleChildScrollView(
                            child: Column(
                              children: [
                                boardCard,
                                const SizedBox(height: 16),
                                infoCard,
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'HOW TO PLAY',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.6,
              color: Color(0xFF7A5A3A),
            ),
          ),
        ),
        TextButton.icon(
          onPressed: _restartTutorial,
          icon: const Icon(Icons.replay_rounded, size: 18, color: Color(0xFF6F4518)),
          label: const Text('Replay', style: TextStyle(color: Color(0xFF6F4518), fontWeight: FontWeight.w700)),
        ),
        TextButton(
          onPressed: _finish,
          child: const Text('Skip Tutorial', style: TextStyle(color: Color(0xFF6F4518), fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }

  Widget _buildProgress() {
    return Column(
      children: [
        Row(
          children: [
            Text(
              'Lesson ${_lessonIndex + 1} of ${_lessons.length}',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Color(0xFF5A3A22)),
            ),
            const Spacer(),
            Text(
              'Moves: $_totalMoves',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF7A5A3A)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: (_lessonIndex + (_lessonCompleted ? 1 : 0)) / _lessons.length,
            minHeight: 8,
            backgroundColor: const Color(0xFFE4D0B3),
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF8B5A2B)),
          ),
        ),
      ],
    );
  }

  Widget _buildBoardCard(_Lesson lesson) {
    final suggested = (!_lessonCompleted || _lessonIndex == 3) ? _suggestedNextValue(_board) ?? lesson.suggestedValue : null;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAF2).withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE4D0B3)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _tutorialCompleted ? 'Practice puzzle solved!' : 'Practice board',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Color(0xFF4A2C14)),
          ),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: AspectRatio(
              aspectRatio: 1,
              child: PuzzleBoard(
                board: _board,
                gridSize: 3,
                onTileTap: _handleTileTap,
                enabled: !_tutorialCompleted,
                highlightedValue: _tutorialCompleted ? null : suggested,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _tutorialCompleted
                ? 'You completed the practice puzzle.'
                : 'Tap/click a tile next to the empty space.',
            style: const TextStyle(color: Color(0xFF6D4C2F), fontWeight: FontWeight.w500),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(_Lesson lesson, bool showNext) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAF2).withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE4D0B3)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.06), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _tutorialCompleted ? 'Well done!' : lesson.title,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: Color(0xFF4A2C14), height: 1.15),
          ),
          const SizedBox(height: 12),
          Text(
            _tutorialCompleted
                ? "You've learned how to play Sliding Puzzle."
                : lesson.instruction,
            style: const TextStyle(fontSize: 16, color: Color(0xFF6D4C2F), height: 1.5, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 16),
          if (_feedback != null) _feedbackBox(_feedback!, isError: _feedbackIsError),
          if (_feedback != null) const SizedBox(height: 16),
          if (_lessonIndex == 0 || _lessonIndex == 1)
            _tip('Tip: The highlighted tile is a safe move.'),
          if (_lessonIndex == 2)
            _tip('Tip: If a tile is not next to the empty space, it cannot move.'),
          if (_lessonIndex == 3 && !_tutorialCompleted)
            _tip('Tip: Match the target pattern. One empty space is normal.'),
          if (_tutorialCompleted) ...[
            const SizedBox(height: 8),
            const TargetPattern(size: 3, tileSize: 28),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _finish,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8B5A2B),
                  foregroundColor: const Color(0xFFF8ECD8),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Start Playing', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: _restartTutorial,
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF6F4518),
                  side: const BorderSide(color: Color(0xFFC9A06A)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Replay Tutorial', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ] else ...[
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _lessonIndex == 0 ? null : () => _loadLesson(_lessonIndex - 1),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF6F4518),
                      side: const BorderSide(color: Color(0xFFC9A06A)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Previous', style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: showNext ? _nextLesson : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8B5A2B),
                      foregroundColor: const Color(0xFFF8ECD8),
                      disabledBackgroundColor: const Color(0xFFD8C7AF),
                      disabledForegroundColor: const Color(0xFFF8ECD8),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text(showNext ? 'Next Lesson' : 'Do the move', style: const TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Next unlocks after you complete the move.',
              style: TextStyle(fontSize: 12, color: Color(0xFF7A5A3A)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _feedbackBox(String message, {required bool isError}) {
    final color = isError ? const Color(0xFFB85C3B) : const Color(0xFF5E8C5A);
    final bg = isError ? const Color(0xFFFBEAE5) : const Color(0xFFEDF6EC);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(isError ? Icons.info_outline_rounded : Icons.check_circle_outline_rounded, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: TextStyle(color: color, fontWeight: FontWeight.w600, height: 1.35))),
        ],
      ),
    );
  }

  Widget _tip(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF6E8D2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE4D0B3)),
      ),
      child: Text(text, style: const TextStyle(color: Color(0xFF6D4C2F), fontWeight: FontWeight.w500)),
    );
  }
}



