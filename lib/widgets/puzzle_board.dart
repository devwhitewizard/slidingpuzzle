import 'package:material_ui/material_ui.dart';

import '../services/puzzle_service.dart';
import 'puzzle_tile.dart';

/// Displays the sliding puzzle board with animated tile movement.
class PuzzleBoard extends StatelessWidget {
  const PuzzleBoard({
    super.key,
    required this.board,
    required this.gridSize,
    required this.onTileTap,
    this.enabled = true,
    this.highlightedValue,
  });

  final List<int> board;
  final int gridSize;
  final void Function(int tileIndex) onTileTap;
  final bool enabled;
  /// Optional tile value to visually highlight as the suggested move.
  final int? highlightedValue;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final boardSize = constraints.biggest.shortestSide;
        const framePadding = 6.0;
        const frameBorder = 4.0;
        final innerSize = boardSize - (framePadding * 2) - (frameBorder * 2);
        final tileSize = innerSize / gridSize;

        return Center(
          child: Container(
            width: boardSize,
            height: boardSize,
            padding: const EdgeInsets.all(framePadding),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF5A3318),
                  Color(0xFF3D2110),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: const Color(0xFFD7B899).withValues(alpha: 0.25),
                  blurRadius: 2,
                  offset: const Offset(-1, -1),
                ),
              ],
              border: Border.all(
                color: const Color(0xFF8B5A2B),
                width: frameBorder,
              ),
            ),
            child: Container(
              width: innerSize,
              height: innerSize,
              decoration: BoxDecoration(
                color: const Color(0xFF2C1810),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Stack(
                children: [
                  // Empty slot backgrounds
                  for (var row = 0; row < gridSize; row++)
                    for (var col = 0; col < gridSize; col++)
                      Positioned(
                        left: col * tileSize,
                        top: row * tileSize,
                        width: tileSize,
                        height: tileSize,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A0F0A),
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black54,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  // Tiles
                  for (var value = 1; value < gridSize * gridSize; value++)
                    _buildAnimatedTile(value, tileSize),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAnimatedTile(int value, double tileSize) {
    final boardIndex = board.indexOf(value);
    final pos = PuzzleService.toRowCol(boardIndex, size: gridSize);
    final movable = enabled && PuzzleService.canMove(board, boardIndex, size: gridSize);
    final highlighted = highlightedValue == value;

    return AnimatedPositioned(
      key: ValueKey(value),
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      left: pos.col * tileSize,
      top: pos.row * tileSize,
      width: tileSize,
      height: tileSize,
      child: PuzzleTile(
        value: value,
        size: tileSize,
        isMovable: movable,
        highlighted: highlighted,
        onTap: () => onTileTap(boardIndex),
      ),
    );
  }
}



