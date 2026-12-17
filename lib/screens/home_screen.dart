import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/game_enums.dart';
import '../models/puzzle_model.dart';
import '../services/update_service.dart';
import '../widgets/game_controls.dart';
import '../widgets/target_pattern.dart';
import 'about_updates_screen.dart';
import 'game_screen.dart';
import 'tutorial_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  PuzzleMode _selectedMode = PuzzleMode.classic3x3;
  PuzzleDifficulty _selectedDifficulty = PuzzleDifficulty.easy;
  final UpdateService _updateService = UpdateService();
  UpdateInfo? _availableUpdate;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<PuzzleModel>().init();
      _checkForUpdates();
      _showTutorialIfFirstLaunch();
    });
  }

  Future<void> _showTutorialIfFirstLaunch() async {
    final seen = await TutorialScreen.hasSeenTutorial();
    if (!mounted || seen) return;
    await _openTutorial();
  }

  Future<void> _openTutorial() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TutorialScreen(initialMode: _selectedMode),
      ),
    );
  }

  Future<void> _checkForUpdates() async {
    // Silent check for menu indicator only (no popup). Full details on About & Updates page.
    try {
      final installed = await _updateService.getInstalledVersion();
      final info = await _updateService.checkForUpdate(installedVersion: installed);
      if (!mounted) return;
      setState(() {
        _availableUpdate = info;
      });
    } catch (e) {
      debugPrint('Update check failed: $e');
    }
  }

  Future<void> _openAboutUpdates() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AboutUpdatesScreen(
          updateService: _updateService,
          initialInfo: _availableUpdate,
        ),
      ),
    );
  }

  void _startGame(BuildContext context) {
    final model = context.read<PuzzleModel>();
    model.startNewGame(size: _selectedMode.size, difficulty: _selectedDifficulty);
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
                        _HowToPlayCard(onOpenTutorial: _openTutorial),
                        const SizedBox(height: 16),
                        _AboutUpdatesCard(
                          onOpen: _openAboutUpdates,
                          updateAvailable: _availableUpdate != null,
                        ),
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
              _MiniBoardPreview(size: _selectedMode.size),
              const Icon(
                Icons.arrow_forward_rounded,
                color: Color(0xFF8B5A2B),
                size: 28,
              ),
              TargetPattern(size: _selectedMode.size, tileSize: _selectedMode.size == 4 ? 24 : 32),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControlsCard(PuzzleModel model) {
    final range = _selectedDifficulty.scrambleRangeForSize(_selectedMode.size);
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Game Mode',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: Color(0xFF5A3318),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _buildModeOption(PuzzleMode.classic3x3, '3x3 Classic', '8 tiles')),
              const SizedBox(width: 10),
              Expanded(child: _buildModeOption(PuzzleMode.advanced4x4, '4x4 Advanced', '15 tiles')),
            ],
          ),
          const SizedBox(height: 16),
          GameControls(
            difficulty: _selectedDifficulty,
            status: GameStatus.notStarted,
            soundEnabled: model.soundEnabled,
            onDifficultyChanged: (value) {
              setState(() {
                _selectedDifficulty = value;
              });
            },
            onSoundToggled: (_) => model.toggleSound(),
            onPrimaryAction: () => _startGame(context),
            onNewGame: () => _startGame(context),
            showPrimary: true,
            showNewGame: false,
          ),
          const SizedBox(height: 10),
          Text(
            'Mode: ${_selectedMode.label}  •  Difficulty: ${_selectedDifficulty.label} (${range.min}-${range.max} scramble moves)',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF7A5A3A),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeOption(PuzzleMode mode, String title, String subtitle) {
    final selected = _selectedMode == mode;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedMode = mode;
        });
      },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF8B5A2B) : const Color(0xFFF6E8D2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? const Color(0xFF6F4518) : const Color(0xFFD8BE9A),
            width: selected ? 1.5 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Column(
          children: [
            Text(
              title,
              style: TextStyle(
                color: selected ? const Color(0xFFF8ECD8) : const Color(0xFF4A2C14),
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: TextStyle(
                color: selected ? const Color(0xFFF0DCC0) : const Color(0xFF7A5A3A),
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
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
    const preview4x4 = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 0, 14, 15];
    final board = size == 3
        ? preview3x3
        : size == 4
            ? preview4x4
            : List<int>.generate(size * size, (i) => i == size * size - 1 ? 0 : i + 1);

    final tileSize = size == 4 ? 24.0 : 32.0;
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
  const _HowToPlayCard({required this.onOpenTutorial});

  final VoidCallback onOpenTutorial;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF6E8D2).withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE4D0B3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.lightbulb_outline_rounded,
                  color: Color(0xFF8B5A2B), size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'How to play',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4A2C14),
                  ),
                ),
              ),
              TextButton(
                onPressed: onOpenTutorial,
                child: const Text(
                  'View Tutorial',
                  style: TextStyle(
                    color: Color(0xFF8B5A2B),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const _HowToPlayRow(text: 'Tap a tile next to the empty space to slide it.'),
          const SizedBox(height: 6),
          const _HowToPlayRow(text: 'Put the numbers in order to match the target pattern.'),
          const SizedBox(height: 6),
          const _HowToPlayRow(text: 'Try to solve the puzzle in the fewest moves and time.'),
        ],
      ),
    );
  }
}

class _AboutUpdatesCard extends StatelessWidget {
  const _AboutUpdatesCard({required this.onOpen, required this.updateAvailable});

  final VoidCallback onOpen;
  final bool updateAvailable;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onOpen,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: const Color(0xFFF6E8D2).withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE4D0B3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded, color: Color(0xFF8B5A2B), size: 22),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('About & Updates', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF4A2C14))),
                  SizedBox(height: 2),
                  Text('Version, GitHub, and app updates', style: TextStyle(fontSize: 12, color: Color(0xFF7A5A3A))),
                ],
              ),
            ),
            if (updateAvailable)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5A2B),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text('Update', style: TextStyle(color: Color(0xFFF8ECD8), fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            const SizedBox(width: 8),
            const Icon(Icons.chevron_right_rounded, color: Color(0xFF8B5A2B)),
          ],
        ),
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










