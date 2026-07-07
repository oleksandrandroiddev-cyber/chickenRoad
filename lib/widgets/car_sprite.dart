import 'package:flutter/material.dart';
import '../assets.dart';

/// Neon car sprite with a glow and optional brake-flash tint when stopped.
class CarSprite extends StatelessWidget {
  final Color tint;
  final double width;
  final bool isStopped;

  const CarSprite({
    super.key,
    required this.tint,
    this.width = 68,
    this.isStopped = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: (isStopped ? const Color(0xFFFF2D55) : tint).withValues(
              alpha: 0.7,
            ),
            blurRadius: 22,
            spreadRadius: 1,
          ),
        ],
      ),
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(
          tint.withValues(alpha: 0.55),
          BlendMode.modulate,
        ),
        child: Image.asset(
          AppAssets.car,
          width: width,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) =>
              Icon(Icons.directions_car, size: width, color: tint),
        ),
      ),
    );
  }
}
