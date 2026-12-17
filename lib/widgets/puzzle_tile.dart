import 'package:material_ui/material_ui.dart';

/// A single wooden-style puzzle tile.
class PuzzleTile extends StatelessWidget {
  const PuzzleTile({
    super.key,
    required this.value,
    required this.size,
    required this.onTap,
    this.isMovable = false,
    this.highlighted = false,
  });

  final int value;
  final double size;
  final VoidCallback onTap;
  final bool isMovable;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFFB8875A),
                    Color(0xFF8B5A2B),
                    Color(0xFF6F4518),
                  ],
                  stops: [0.0, 0.55, 1.0],
                ),
                border: Border.all(
                  color: highlighted ? const Color(0xFFF6D36A) : const Color(0xFFD7B899),
                  width: highlighted ? 2.4 : 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: isMovable ? 8 : 5,
                    offset: const Offset(2, 3),
                  ),
                  BoxShadow(
                    color: Colors.white.withValues(alpha: 0.12),
                    blurRadius: 2,
                    offset: const Offset(-1, -1),
                  ),
                  if (highlighted)
                    BoxShadow(
                      color: const Color(0xFFF6D36A).withValues(alpha: 0.75),
                      blurRadius: 14,
                      spreadRadius: 1,
                    ),
                ],
              ),
              child: Stack(
                children: [
                  // Wood grain highlight
                  Positioned(
                    top: 6,
                    left: 8,
                    right: 8,
                    child: Container(
                      height: 5,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                    ),
                  ),
                  Center(
                    child: Text(
                      '$value',
                      style: TextStyle(
                        fontSize: size * 0.34,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFFF8ECD8),
                        shadows: const [
                          Shadow(
                            color: Color(0xFF3A1F0C),
                            offset: Offset(1, 2),
                            blurRadius: 2,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}



