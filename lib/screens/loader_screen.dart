import 'dart:async';
import 'package:flutter/material.dart';
import '../assets.dart';
import '../theme.dart';
import '../game/game_config.dart';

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
      ),
      child: Stack(
        children: [
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final iconSize = (constraints.maxWidth * 0.34).clamp(
                  112.0,
                  164.0,
                );

                return Stack(
                  fit: StackFit.expand,
                  children: [
                    Center(
                      child: ScaleTransition(
                        scale: scale,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              iconSize * 0.22,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.38),
                                blurRadius: 28,
                                offset: const Offset(0, 12),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(
                              iconSize * 0.22,
                            ),
                            child: Image.asset(
                              AppAssets.icon,
                              width: iconSize,
                              height: iconSize,
                              fit: BoxFit.cover,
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
