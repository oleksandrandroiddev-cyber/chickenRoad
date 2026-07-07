import 'package:flutter/material.dart';
import '../assets.dart';
import '../theme.dart';

/// Neon chicken sprite with a yellow glow.
class ChickenSprite extends StatelessWidget {
  final double size;

  const ChickenSprite({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.yellow.withValues(alpha: 0.55),
            blurRadius: 26,
          ),
          BoxShadow(
            color: AppColors.magenta.withValues(alpha: 0.35),
            blurRadius: 34,
          ),
        ],
      ),
      child: Image.asset(
        AppAssets.chicken,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) =>
            Icon(Icons.egg_alt, size: size, color: AppColors.yellow),
      ),
    );
  }
}
