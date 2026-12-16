import 'package:material_ui/material_ui.dart';

/// Controls for difficulty selection, sound toggle, and game actions.
class GameControls extends StatelessWidget {
  const GameControls({
    super.key,
    required this.size,
    required this.soundEnabled,
    required this.onSizeChanged,
    required this.onSoundToggled,
    required this.onStart,
    required this.onRestart,
    this.showStart = true,
    this.showRestart = true,
  });

  final int size;
  final bool soundEnabled;
  final ValueChanged<int> onSizeChanged;
  final ValueChanged<bool> onSoundToggled;
  final VoidCallback onStart;
  final VoidCallback onRestart;
  final bool showStart;
  final bool showRestart;

  static const List<int> supportedSizes = [3];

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
            if (showStart)
              Expanded(
                child: _ActionButton(
                  label: 'Start Game',
                  icon: Icons.play_arrow_rounded,
                  onPressed: onStart,
                  primary: true,
                ),
              ),
            if (showStart && showRestart) const SizedBox(width: 12),
            if (showRestart)
              Expanded(
                child: _ActionButton(
                  label: 'Restart',
                  icon: Icons.refresh_rounded,
                  onPressed: onRestart,
                  primary: !showStart,
                ),
              ),
          ],
        ),
      ],
    );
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
        child: DropdownButton<int>(
          value: size,
          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              color: Color(0xFF6F4518)),
          dropdownColor: const Color(0xFFFDF6EC),
          style: const TextStyle(
            color: Color(0xFF3D2110),
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
          items: supportedSizes
              .map(
                (s) => DropdownMenuItem<int>(
                  value: s,
                  child: Text('Difficulty: $s x $s'),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) onSizeChanged(value);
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



