import 'package:flutter/material.dart';
import '../theme.dart';
import '../game/game_config.dart';

/// 15-segment progress bar for lane crossings.
class ProgressSegmentBar extends StatelessWidget {
  final int crossings;
  final int goal;

  const ProgressSegmentBar({
    super.key,
    required this.crossings,
    this.goal = GameConfig.goal,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(goal, (i) {
        Color c;
        if (i < crossings) {
          c = AppColors.green;
        } else if (i == crossings) {
          c = AppColors.yellow;
        } else {
          c = AppColors.surfaceAlt;
        }
        return Expanded(
          child: Container(
            height: 4,
            margin: const EdgeInsets.symmetric(horizontal: 1),
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(2),
              boxShadow: i <= crossings
                  ? [BoxShadow(color: c.withValues(alpha: 0.7), blurRadius: 4)]
                  : null,
            ),
          ),
        );
      }),
    );
  }
}
