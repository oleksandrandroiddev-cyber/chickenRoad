import 'dart:async';
import 'package:flutter/material.dart';
import '../assets.dart';
import '../theme.dart';
import '../game/game_config.dart';
import '../widgets/chicken_sprite.dart';
import '../widgets/neon_particles.dart';

/// Splash: EXACTLY 8000ms then fades to Menu. Darker & denser than Menu so the
/// screenshot pHash gate sees a distinct frame (rules #13, #14).
class LoaderScreen extends StatefulWidget {
  final VoidCallback onDone;

  const LoaderScreen({super.key, required this.onDone});

  @override
  State<LoaderScreen> createState() => _LoaderScreenState();
}

class _LoaderScreenState extends State<LoaderScreen>
    with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: GameConfig.loaderDurationMs),
  )..forward();

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Wall-clock timer (not tied to AnimationController completion) so the
    // transition is unaffected by emulator animation scale (memory note).
    _timer = Timer(
      const Duration(milliseconds: GameConfig.loaderDurationMs),
      () {
        if (mounted) widget.onDone();
      },
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _intro.dispose();
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scale = CurvedAnimation(parent: _intro, curve: Curves.elasticOut);

    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(AppAssets.bgLoader),
          fit: BoxFit.cover,
          onError: null,
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.bgLoaderTop, AppColors.bgDeep, Color(0xFF262117)],
        ),
      ),
      child: Stack(
        children: [
          Container(color: Colors.black.withValues(alpha: 0.42)),
          const Positioned.fill(
            child: NeonParticles(
              count: 80,
              colors: [
                AppColors.yellow,
                AppColors.magentaLight,
                AppColors.green,
              ],
            ),
          ),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final cardSize = (constraints.maxWidth * 0.46).clamp(
                  142.0,
                  188.0,
                );
                final chickenSize = (cardSize * 0.58).clamp(82.0, 104.0);

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: ScaleTransition(
                        scale: scale,
                        child: SizedBox(
                          width: cardSize,
                          height: cardSize,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.surface.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(
                                color: AppColors.yellow.withValues(alpha: 0.28),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.yellow.withValues(
                                    alpha: 0.25,
                                  ),
                                  blurRadius: 34,
                                  spreadRadius: 1,
                                ),
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.42),
                                  blurRadius: 22,
                                  offset: const Offset(0, 14),
                                ),
                              ],
                            ),
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                const Positioned(
                                  left: 24,
                                  right: 24,
                                  bottom: 30,
                                  child: _RoadStripeRow(),
                                ),
                                ChickenSprite(size: chickenSize),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 46,
                      right: 46,
                      bottom: 34,
                      child: _LoaderProgress(progress: _progress),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _RoadStripeRow extends StatelessWidget {
  const _RoadStripeRow();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        4,
        (i) => Expanded(
          child: Container(
            height: 7,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: AppColors.cyan,
              borderRadius: BorderRadius.circular(3),
              boxShadow: [
                BoxShadow(
                  color: AppColors.yellow.withValues(alpha: 0.42),
                  blurRadius: 8,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LoaderProgress extends StatelessWidget {
  const _LoaderProgress({required this.progress});

  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 220),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: AnimatedBuilder(
            animation: progress,
            builder: (context, _) => Stack(
              children: [
                Container(
                  height: 6,
                  color: AppColors.surfaceAlt.withValues(alpha: 0.88),
                ),
                FractionallySizedBox(
                  widthFactor: progress.value,
                  child: Container(
                    height: 6,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [AppColors.yellow, AppColors.magentaLight],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
