import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/puzzle_model.dart';
import '../widgets/game_controls.dart';
import '../widgets/target_pattern.dart';
import 'game_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedSize = 3;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<PuzzleModel>().init();
    });
  }

  void _startGame(BuildContext context) {
    final model = context.read<PuzzleModel>();
    model.startNewGame(size: _selectedSize);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const GameScreen(),
      ),
    );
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
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Consumer<PuzzleModel>(
                  builder: (context, model, _) {
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHero(),
                        const SizedBox(height: 28),
                        _buildPreviewCard(model),
                        const SizedBox(height: 24),
                        _buildControlsCard(model),
                        const SizedBox(height: 20),
                        const _HowToPlayCard(),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHero() {
    return Column(
      children: [
        Container(
          width: 84,
          height: 84,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFB8875A),
                Color(0xFF6F4518),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.20),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.grid_3x3_rounded,
            color: Color(0xFFF8ECD8),
            size: 44,
          ),
        ),
        const SizedBox(height: 18),
        const Text(
          'SLIDING PUZZLE',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.4,
            color: Color(0xFF4A2C14),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'A classic wooden 8-puzzle game',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16,
            color: Color(0xFF7A5A3A),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewCard(PuzzleModel model) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAF2).withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE4D0B3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Arrange the tiles to match the target pattern',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF5A3A22),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _MiniBoardPreview(size: _selectedSize),
              const Icon(
                Icons.arrow_forward_rounded,
                color: Color(0xFF8B5A2B),
                size: 28,
              ),
              TargetPattern(size: _selectedSize, tileSize: 32),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControlsCard(PuzzleModel model) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAF2).withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE4D0B3)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: GameControls(
        size: _selectedSize,
        soundEnabled: model.soundEnabled,
        onSizeChanged: (value) {
          setState(() {
            _selectedSize = value;
          });
        },
        onSoundToggled: (_) => model.toggleSound(),
        onStart: () => _startGame(context),
        onRestart: () => _startGame(context),
        showStart: true,
        showRestart: false,
      ),
    );
  }
}

class _MiniBoardPreview extends StatelessWidget {
  const _MiniBoardPreview({required this.size});

  final int size;

  @override
  Widget build(BuildContext context) {
    // A static "scrambled" preview for visual context (not the actual game state).
    const preview3x3 = [1, 2, 3, 4, 0, 6, 7, 5, 8];
    final board = size == 3
        ? preview3x3
        : List<int>.generate(size * size, (i) => i == size * size - 1 ? 0 : i + 1);

    const tileSize = 32.0;
    final dimension = (tileSize + 1) * size;
    const borderWidth = 1.5;
    const paddingSize = 4.0;
    final outer = dimension + (paddingSize * 2) + (borderWidth * 2);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'EXAMPLE',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: Color(0xFF6F4518),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          width: outer,
          height: outer,
          padding: const EdgeInsets.all(paddingSize),
          decoration: BoxDecoration(
            color: const Color(0xFF3D2110),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFF8B5A2B), width: 1.5),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(size, (row) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(size, (col) {
                  final value = board[row * size + col];
                  final isEmpty = value == 0;
                  return Container(
                    width: tileSize,
                    height: tileSize,
                    margin: const EdgeInsets.all(0.5),
                    decoration: BoxDecoration(
                      color: isEmpty
                          ? const Color(0xFF2C1810)
                          : const Color(0xFF8B5A2B),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    alignment: Alignment.center,
                    child: isEmpty
                        ? null
                        : Text(
                            '$value',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFFF8ECD8),
                            ),
                          ),
                  );
                }),
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _HowToPlayCard extends StatelessWidget {
  const _HowToPlayCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF6E8D2).withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4D0B3)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.lightbulb_outline_rounded,
                  color: Color(0xFF8B5A2B), size: 20),
              SizedBox(width: 8),
              Text(
                'How to play',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4A2C14),
                ),
              ),
            ],
          ),
          SizedBox(height: 10),
          _HowToPlayRow(text: 'Tap a tile next to the empty space to slide it.'),
          SizedBox(height: 6),
          _HowToPlayRow(text: 'Put the numbers in order to match the target pattern.'),
          SizedBox(height: 6),
          _HowToPlayRow(text: 'Try to solve the puzzle in the fewest moves and time.'),
        ],
      ),
    );
  }
}

class _HowToPlayRow extends StatelessWidget {
  const _HowToPlayRow({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 3),
          child: Icon(Icons.circle, size: 6, color: Color(0xFF8B5A2B)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF5A3A22),
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}



