import 'package:flutter/material.dart';
import '../assets.dart';
import '../theme.dart';
import '../game/game_config.dart';
import '../game/game_controller.dart';
import '../widgets/neon_button.dart';
import '../widgets/stat_card.dart';
import '../widgets/neon_particles.dart';

class GameOverScreen extends StatefulWidget {
  final bool win;
  final int crossings;
  final double speed;
  final int best;
  final LoseReason reason;
  final VoidCallback onPlayAgain;
  final VoidCallback onMenu;

  const GameOverScreen({
    super.key,
    required this.win,
    required this.crossings,
    required this.speed,
    required this.best,
    required this.reason,
    required this.onPlayAgain,
    required this.onMenu,
  });

  @override
  State<GameOverScreen> createState() => _GameOverScreenState();
}

class _GameOverScreenState extends State<GameOverScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  String get _reasonText {
    switch (widget.reason) {
      case LoseReason.hitByCar:
        return 'HIT BY A CAR';
      case LoseReason.threeWrong:
        return '3 WRONG LANES';
      case LoseReason.none:
        return '';
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bounce = CurvedAnimation(parent: _intro, curve: Curves.elasticOut);
    final fade = CurvedAnimation(parent: _intro, curve: Curves.easeOut);
    final Color heroColor = widget.win ? AppColors.green : AppColors.magenta;
    final best = widget.best.toString().padLeft(2, '0');

    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(AppAssets.bgMenu),
          fit: BoxFit.cover,
          opacity: 0.4,
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.bgDeep, Color(0xFF12121F)],
        ),
      ),
      child: Stack(
        children: [
          if (widget.win)
            const Positioned.fill(
              child: NeonParticles(
                count: 50,
                colors: [AppColors.cyan, AppColors.magenta, AppColors.yellow],
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
              child: Column(
                children: [
                  const Spacer(flex: 2),
                  ScaleTransition(
                    scale: bounce,
                    child: Column(
                      children: [
                        Text(
                          widget.win ? 'YOU MADE IT!' : 'CLUCKED!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3,
                            color: heroColor,
                            shadows: [
                              Shadow(color: heroColor, blurRadius: 18),
                              const Shadow(
                                color: AppColors.cyan,
                                blurRadius: 26,
                              ),
                            ],
                          ),
                        ),
                        if (!widget.win && _reasonText.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            _reasonText,
                            style: const TextStyle(
                              fontSize: 14,
                              letterSpacing: 2,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 36),
                  FadeTransition(
                    opacity: fade,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        StatCard(
                          value: '${widget.crossings}/${GameConfig.goal}',
                          label: 'Crossed',
                          accentColor: AppColors.cyan,
                        ),
                        const SizedBox(width: 12),
                        StatCard(
                          value: 'x${widget.speed.toStringAsFixed(1)}',
                          label: 'Speed',
                          accentColor: AppColors.yellow,
                        ),
                        const SizedBox(width: 12),
                        StatCard(
                          value: best,
                          label: 'Best',
                          accentColor: AppColors.magenta,
                        ),
                      ],
                    ),
                  ),
                  const Spacer(flex: 3),
                  NeonButton(
                    label: 'PLAY AGAIN',
                    icon: Icons.replay,
                    onTap: widget.onPlayAgain,
                  ),
                  const SizedBox(height: 14),
                  NeonButton(
                    label: 'MENU',
                    variant: NeonVariant.secondary,
                    onTap: widget.onMenu,
                  ),
                  const Spacer(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
