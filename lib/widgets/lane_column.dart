import 'package:flutter/material.dart';
import '../theme.dart';
import '../game/game_controller.dart';
import 'car_sprite.dart';

/// One of the 3 vertical lanes: tap zone + moving car + safe-glow.
class LaneColumn extends StatelessWidget {
  final int laneIndex;
  final LaneState state;
  final double width;
  final double height;
  final Color carTint;
  final VoidCallback onTap;

  const LaneColumn({
    super.key,
    required this.laneIndex,
    required this.state,
    required this.width,
    required this.height,
    required this.carTint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool safe = state.isSafe;
    final double carTop = state.carOffsetY * (height - 110);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: width,
        height: height,
        margin: const EdgeInsets.symmetric(horizontal: 3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: safe
                ? [
                    AppColors.surfaceAlt.withValues(alpha: 0.4),
                    AppColors.green.withValues(alpha: 0.28),
                  ]
                : [
                    AppColors.surfaceAlt.withValues(alpha: 0.55),
                    AppColors.surface.withValues(alpha: 0.35),
                  ],
          ),
          border: Border.all(
            color: safe
                ? AppColors.green.withValues(alpha: 0.7)
                : AppColors.yellow.withValues(alpha: 0.28),
            width: safe ? 2 : 1,
          ),
          boxShadow: safe
              ? [
                  BoxShadow(
                    color: AppColors.green.withValues(alpha: 0.4),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // Moving car.
            if (state.phase == LanePhase.moving && carTop > -90)
              Positioned(
                top: carTop.clamp(-90.0, height),
                left: 0,
                right: 0,
                child: Center(
                  child: CarSprite(tint: carTint, width: width * 0.62),
                ),
              ),
            // Safe indicator glow at the bottom.
            if (safe)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 46,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        AppColors.green.withValues(alpha: 0.55),
                        AppColors.green.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
