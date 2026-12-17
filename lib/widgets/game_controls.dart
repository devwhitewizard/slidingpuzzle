import 'package:material_ui/material_ui.dart';

import '../models/game_enums.dart';

/// Controls for difficulty selection, sound toggle, and game actions.
class GameControls extends StatelessWidget {
  const GameControls({
    super.key,
    required this.difficulty,
    required this.status,
    required this.soundEnabled,
    required this.onDifficultyChanged,
    required this.onSoundToggled,
    required this.onPrimaryAction,
    required this.onNewGame,
    this.showPrimary = true,
    this.showNewGame = true,
  });

  final PuzzleDifficulty difficulty;
  final GameStatus status;
  final bool soundEnabled;
  final ValueChanged<PuzzleDifficulty> onDifficultyChanged;
  final ValueChanged<bool> onSoundToggled;
  final VoidCallback onPrimaryAction;
  final VoidCallback onNewGame;
  final bool showPrimary;
  final bool showNewGame;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: _buildDifficultySelector()),
            const SizedBox(width: 12),
            _buildSoundToggle(),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            if (showPrimary)
              Expanded(
                child: _ActionButton(
                  label: _primaryLabel,
                  icon: _primaryIcon,
                  onPressed: onPrimaryAction,
                  primary: true,
                ),
              ),
            if (showPrimary && showNewGame) const SizedBox(width: 12),
            if (showNewGame)
              Expanded(
                child: _ActionButton(
                  label: 'New Game',
                  icon: Icons.refresh_rounded,
                  onPressed: onNewGame,
                  primary: !showPrimary,
                ),
              ),
          ],
        ),
      ],
    );
  }

  String get _primaryLabel {
    switch (status) {
      case GameStatus.notStarted:
        return 'Start Game';
      case GameStatus.playing:
        return 'Pause Game';
      case GameStatus.paused:
        return 'Resume Game';
      case GameStatus.completed:
        return 'Play Again';
    }
  }

  IconData get _primaryIcon {
    switch (status) {
      case GameStatus.notStarted:
        return Icons.play_arrow_rounded;
      case GameStatus.playing:
        return Icons.pause_rounded;
      case GameStatus.paused:
        return Icons.play_arrow_rounded;
      case GameStatus.completed:
        return Icons.replay_rounded;
    }
  }

  Widget _buildDifficultySelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF6E8D2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD8BE9A)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<PuzzleDifficulty>(
          value: difficulty,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              color: Color(0xFF6F4518)),
          dropdownColor: const Color(0xFFFDF6EC),
          style: const TextStyle(
            color: Color(0xFF3D2110),
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          items: PuzzleDifficulty.values
              .map(
                (d) => DropdownMenuItem<PuzzleDifficulty>(
                  value: d,
                  child: Text('Difficulty: ${d.label}'),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) onDifficultyChanged(value);
          },
        ),
      ),
    );
  }

  Widget _buildSoundToggle() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFF6E8D2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD8BE9A)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            soundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
            color: const Color(0xFF6F4518),
            size: 20,
          ),
          const SizedBox(width: 6),
          const Text(
            'Sound',
            style: TextStyle(
              color: Color(0xFF3D2110),
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
          const SizedBox(width: 4),
          SizedBox(
            height: 32,
            child: FittedBox(
              fit: BoxFit.contain,
              child: Switch(
                value: soundEnabled,
                onChanged: onSoundToggled,
                activeThumbColor: const Color(0xFF8B5A2B),
                activeTrackColor: const Color(0xFFD7B899),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    required this.primary,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final background =
        primary ? const Color(0xFF8B5A2B) : const Color(0xFFF6E8D2);
    final foreground =
        primary ? const Color(0xFFF8ECD8) : const Color(0xFF5A3318);

    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        elevation: primary ? 3 : 0,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: primary
              ? BorderSide.none
              : const BorderSide(color: Color(0xFFC9A06A)),
        ),
      ),
    );
  }
}
