import 'package:flutter/material.dart';
import '../theme.dart';

/// Row of 3 hearts showing remaining wrong-lane strikes.
class LivesRow extends StatelessWidget {
  final int lives;
  final int maxLives;

  const LivesRow({super.key, required this.lives, this.maxLives = 3});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(maxLives, (i) {
        final bool active = i < lives;
        return Padding(
          padding: const EdgeInsets.only(left: 4),
          child: Icon(
            active ? Icons.favorite : Icons.favorite_border,
            size: 18,
            color: active ? AppColors.magenta : AppColors.textFaint,
          ),
        );
      }),
    );
  }
}
