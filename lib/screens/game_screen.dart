import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/game_enums.dart';
import '../models/puzzle_model.dart';
import '../widgets/game_controls.dart';
import '../widgets/game_stats.dart';
import '../widgets/puzzle_board.dart';
import '../widgets/target_pattern.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  static const routeName = '/game';

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  bool _dialogShownForCurrentSolve = false;

  @override
  void initState() {
    super.initState();
    // Listen for completion after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final model = context.read<PuzzleModel>();
      model.addListener(_onModelChanged);
    });
  }

  @override
  void dispose() {
    // Safely remove listener if model is still accessible.
    try {
      context.read<PuzzleModel>().removeListener(_onModelChanged);
    } catch (_) {
      // Ignore if context is no longer valid.
    }
    super.dispose();
  }

  void _onModelChanged() {
    if (!mounted) return;
    final model = context.read<PuzzleModel>();
    if (model.status == GameStatus.completed && !_dialogShownForCurrentSolve) {
      _dialogShownForCurrentSolve = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showCompletionDialog(context);
      });
    } else if (model.status != GameStatus.completed) {
      _dialogShownForCurrentSolve = false;
    }
  }

  Future<void> _showCompletionDialog(BuildContext context) async {
    final model = context.read<PuzzleModel>();
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFDF6EC),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: const Row(
            children: [
              Icon(Icons.celebration_rounded, color: Color(0xFF8B5A2B)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Puzzle Solved!',
                  style: TextStyle(
                    color: Color(0xFF3D2110),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Great job! You completed the sliding puzzle.',
                style: TextStyle(color: Color(0xFF5A3A22)),
              ),
              const SizedBox(height: 16),
              _ResultRow(label: 'Mode', value: model.mode.label),
              const SizedBox(height: 8),
              _ResultRow(label: 'Difficulty', value: model.difficulty.label),
              const SizedBox(height: 8),
              _ResultRow(label: 'Moves', value: '${model.moves}'),
              const SizedBox(height: 8),
              _ResultRow(label: 'Time', value: model.formattedTime),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                Navigator.of(context).maybePop(); // back to mode selection/home
              },
              child: const Text(
                'Mode Select',
                style: TextStyle(color: Color(0xFF6F4518)),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.read<PuzzleModel>().startNewGame(
                      size: model.size,
                      difficulty: model.difficulty,
                    );
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Play Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8B5A2B),
                foregroundColor: const Color(0xFFF8ECD8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleDifficultyChange(PuzzleDifficulty difficulty) async {
    final model = context.read<PuzzleModel>();
    if (difficulty == model.difficulty) return;

    final isActive =
        model.status == GameStatus.playing || model.status == GameStatus.paused;

    if (!isActive) {
      model.setDifficulty(difficulty);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFDF6EC),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Start a new game?',
            style: TextStyle(
              color: Color(0xFF3D2110),
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            'Changing difficulty to ${difficulty.label} will start a new puzzle and reset your current progress.',
            style: const TextStyle(color: Color(0xFF5A3A22)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Color(0xFF6F4518)),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF8B5A2B),
                foregroundColor: const Color(0xFFF8ECD8),
              ),
              child: const Text('Start New Game'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      context.read<PuzzleModel>().startNewGame(difficulty: difficulty);
    }
  }

  void _handlePrimaryAction(PuzzleModel model) {
    switch (model.status) {
      case GameStatus.notStarted:
        model.startNewGame(difficulty: model.difficulty);
        break;
      case GameStatus.playing:
        model.pauseGame();
        break;
      case GameStatus.paused:
        model.resumeGame();
        break;
      case GameStatus.completed:
        model.startNewGame(difficulty: model.difficulty);
        break;
    }
  }

  void _handleNewGame(PuzzleModel model) {
    model.startNewGame(difficulty: model.difficulty);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFF8F1E5),
              Color(0xFFEEDCC3),
              Color(0xFFE6D0AE),
            ],
          ),
        ),
        child: SafeArea(
          child: Consumer<PuzzleModel>(
            builder: (context, model, _) {
              return LayoutBuilder(
                builder: (context, constraints) {
                  final isWide = constraints.maxWidth >= 900;
                  final content = isWide
                      ? _buildWideLayout(context, model, constraints)
                      : _buildNarrowLayout(context, model, constraints);

                  return Align(
                    alignment: Alignment.topCenter,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1100),
                        child: content,
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildNarrowLayout(
      BuildContext context, PuzzleModel model, BoxConstraints constraints) {
    final boardSize = (constraints.maxWidth - 40).clamp(260.0, 460.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildHeader(context),
        const SizedBox(height: 16),
        GameStats(moves: model.moves, time: model.formattedTime),
        const SizedBox(height: 20),
        SizedBox(
          width: boardSize,
          height: boardSize,
          child: PuzzleBoard(
            board: model.board,
            gridSize: model.size,
            enabled: model.status == GameStatus.playing,
            highlightedValue: model.hintValue,
            onTileTap: model.moveTile,
          ),
        ),
        const SizedBox(height: 20),
        _buildStatusBanner(model),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildModeSelector(model),
                  const SizedBox(height: 12),
                  GameControls(
                    difficulty: model.difficulty,
                    status: model.status,
                    soundEnabled: model.soundEnabled,
                    onDifficultyChanged: _handleDifficultyChange,
                    onSoundToggled: (_) => model.toggleSound(),
                    onPrimaryAction: () => _handlePrimaryAction(model),
                    onNewGame: () => _handleNewGame(model),
                    showPrimary: true,
                    showNewGame: true,
                  ),
                  const SizedBox(height: 10),
                  _buildHintUndoRow(model),
                  const SizedBox(height: 10),
                  Text(
                    'Mode: ${model.mode.label}  •  Difficulty: ${model.difficulty.label}',
                    style: const TextStyle(
                      color: Color(0xFF7A5A3A),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            TargetPattern(size: model.size, tileSize: model.size == 4 ? 20 : 28),
          ],
        ),
      ],
    );
  }

  Widget _buildHintUndoRow(PuzzleModel model) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: model.canUndo ? model.undo : null,
                icon: const Icon(Icons.undo_rounded, size: 18),
                label: const Text('Undo'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF6F4518),
                  side: const BorderSide(color: Color(0xFFC9A06A)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: model.status == GameStatus.playing ? model.requestHint : null,
                icon: const Icon(Icons.lightbulb_outline_rounded, size: 18),
                label: const Text('Hint'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF6F4518),
                  side: const BorderSide(color: Color(0xFFC9A06A)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
        if (model.hintMessage != null) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF6E8D2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE4D0B3)),
            ),
            child: Text(
              model.hintMessage!,
              style: const TextStyle(color: Color(0xFF5A3A22), fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildWideLayout(
      BuildContext context, PuzzleModel model, BoxConstraints constraints) {
    final boardSize = (constraints.maxWidth * 0.42).clamp(320.0, 480.0);

    return Column(
      children: [
        _buildHeader(context),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(
              width: boardSize,
              height: boardSize,
              child: PuzzleBoard(
                board: model.board,
                gridSize: model.size,
                enabled: model.status == GameStatus.playing,
                onTileTap: model.moveTile,
              ),
            ),
            const SizedBox(width: 32),
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GameStats(moves: model.moves, time: model.formattedTime),
                    const SizedBox(height: 20),
                    _buildStatusBanner(model),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFFAF2).withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFE4D0B3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                            _buildModeSelector(model),
                            const SizedBox(height: 12),
                          GameControls(
                            difficulty: model.difficulty,
                            status: model.status,
                            soundEnabled: model.soundEnabled,
                            onDifficultyChanged: _handleDifficultyChange,
                            onSoundToggled: (_) => model.toggleSound(),
                            onPrimaryAction: () => _handlePrimaryAction(model),
                            onNewGame: () => _handleNewGame(model),
                            showPrimary: true,
                            showNewGame: true,
                          ),
                          const SizedBox(height: 10),
                          _buildHintUndoRow(model),
                          const SizedBox(height: 10),
                          Text(
                            'Mode: ${model.mode.label}  •  Difficulty: ${model.difficulty.label}',
                            style: const TextStyle(
                              color: Color(0xFF7A5A3A),
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Center(
                            child: TargetPattern(size: model.size, tileSize: model.size == 4 ? 24 : 32,),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _handleModeChange(PuzzleMode mode) async {
    final model = context.read<PuzzleModel>();
    if (mode == model.mode) return;
    final isActive = model.status == GameStatus.playing || model.status == GameStatus.paused;
    if (!isActive) {
      model.setMode(mode);
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFFFDF6EC),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: const Text('Change game mode?', style: TextStyle(color: Color(0xFF3D2110), fontWeight: FontWeight.w800)),
          content: Text('Switching to  will reset the current game. Start a new  puzzle?', style: const TextStyle(color: Color(0xFF5A3A22))),
          actions: [
            TextButton(onPressed: () => Navigator.of(dialogContext).pop(false), child: const Text('Cancel', style: TextStyle(color: Color(0xFF6F4518)))),
            ElevatedButton(onPressed: () => Navigator.of(dialogContext).pop(true), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8B5A2B), foregroundColor: const Color(0xFFF8ECD8)), child: const Text('Switch Mode')),
          ],
        );
      },
    );
    if (confirmed == true && mounted) {
      context.read<PuzzleModel>().startNewGame(size: mode.size, difficulty: model.difficulty);
    }
  }

  Widget _buildModeSelector(PuzzleModel model) {
    return Row(
      children: [
        Expanded(child: _modeChip(model, PuzzleMode.classic3x3)),
        const SizedBox(width: 10),
        Expanded(child: _modeChip(model, PuzzleMode.advanced4x4)),
      ],
    );
  }

  Widget _modeChip(PuzzleModel model, PuzzleMode mode) {
    final selected = model.mode == mode;
    return InkWell(
      onTap: () => _handleModeChange(mode),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF8B5A2B) : const Color(0xFFF6E8D2),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? const Color(0xFF6F4518) : const Color(0xFFD8BE9A)),
        ),
        child: Text(
          mode.label,
          textAlign: TextAlign.center,
          style: TextStyle(color: selected ? const Color(0xFFF8ECD8) : const Color(0xFF4A2C14), fontWeight: FontWeight.w700, fontSize: 13),
        ),
      ),
    );
  }
  Widget _buildHeader(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_back_rounded),
              color: const Color(0xFF5A3318),
              tooltip: 'Back',
            ),
            const Expanded(
              child: Text(
                'SLIDING PUZZLE',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.0,
                  color: Color(0xFF4A2C14),
                ),
              ),
            ),
            const SizedBox(width: 48), // balance back button
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'Slide the tiles to match the target pattern',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            color: Color(0xFF7A5A3A),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBanner(PuzzleModel model) {
    final String message;
    final IconData icon;
    final Color color;

    switch (model.status) {
      case GameStatus.notStarted:
        message = 'Press Start Game to shuffle and begin.';
        icon = Icons.info_outline_rounded;
        color = const Color(0xFF7A5A3A);
        break;
      case GameStatus.playing:
        message = model.difficulty == PuzzleDifficulty.easy
            ? 'Easy mode: take your time and tap a tile next to the empty space.'
            : 'Game in progress - tap a tile next to the empty space.';
        icon = Icons.play_circle_outline_rounded;
        color = const Color(0xFF8B5A2B);
        break;
      case GameStatus.paused:
        message = 'Paused - press Resume Game to continue.';
        icon = Icons.pause_circle_outline_rounded;
        color = const Color(0xFF8A5A1F);
        break;
      case GameStatus.completed:
        message = 'Completed! You solved the puzzle.';
        icon = Icons.check_circle_rounded;
        color = const Color(0xFF4E7A3A);
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFF7A5A3A),
            fontWeight: FontWeight.w600,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFF3D2110),
            fontWeight: FontWeight.w800,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}



