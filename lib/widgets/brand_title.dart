import 'package:flutter/material.dart';
import '../theme.dart';

/// Hero wordmark with a warm roadside sign glow.
class BrandTitle extends StatelessWidget {
  final String text;
  final double size;

  const BrandTitle({super.key, required this.text, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        fontSize: size,
        fontWeight: FontWeight.w900,
        letterSpacing: size * 0.09,
        color: AppColors.yellow,
        shadows: const [
          Shadow(color: AppColors.magentaLight, blurRadius: 18),
          Shadow(color: AppColors.magenta, blurRadius: 28),
        ],
      ),
    );
  }
}
