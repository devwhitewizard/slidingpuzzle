import 'package:material_ui/material_ui.dart';

import '../services/puzzle_service.dart';

/// Displays the target (solved) pattern for reference.
class TargetPattern extends StatelessWidget {
  const TargetPattern({
    super.key,
    this.size = 3,
    this.tileSize = 28,
  });

  final int size;
  final double tileSize;

  @override
  Widget build(BuildContext context) {
    final board = PuzzleService.solvedBoard(size: size);
    final dimension = (tileSize + 1) * size;
    const borderWidth = 1.5;
    const paddingSize = 4.0;
    final outer = dimension + (paddingSize * 2) + (borderWidth * 2);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'TARGET',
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
            color: const Color(0xFFF3E3C8),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFC9A06A), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.10),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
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
                          ? const Color(0xFFE5D2B3)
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



