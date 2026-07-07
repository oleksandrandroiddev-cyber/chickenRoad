import 'package:flutter/material.dart';

/// Drifting neon "headlight" particles used on Loader / Menu / Win.
/// Deterministic positions (seeded from index) — no Random() in build.
class NeonParticles extends StatefulWidget {
  final int count;
  final List<Color> colors;

  const NeonParticles({super.key, this.count = 40, required this.colors});

  @override
  State<NeonParticles> createState() => _NeonParticlesState();
}

class _NeonParticlesState extends State<NeonParticles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => CustomPaint(
        painter: _ParticlePainter(
          t: _c.value,
          count: widget.count,
          colors: widget.colors,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  final double t;
  final int count;
  final List<Color> colors;

  _ParticlePainter({
    required this.t,
    required this.count,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < count; i++) {
      final double seedX = ((i * 73) % 100) / 100.0;
      final double seedR = 1.0 + ((i * 37) % 30) / 12.0;
      final double speed = 0.4 + ((i * 53) % 60) / 100.0;
      final double y =
          (1.0 - ((t * speed + (i * 17 % 100) / 100.0) % 1.0)) * size.height;
      final double x = seedX * size.width;
      final Color color = colors[i % colors.length];
      final paint = Paint()
        ..color = color.withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(Offset(x, y), seedR, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ParticlePainter old) => old.t != t;
}
