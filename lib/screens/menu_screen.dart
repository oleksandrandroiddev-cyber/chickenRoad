import 'package:flutter/material.dart';
import '../assets.dart';
import '../theme.dart';
import '../game/game_config.dart';
import '../widgets/brand_title.dart';
import '../widgets/chicken_sprite.dart';
import '../widgets/neon_button.dart';
import '../widgets/stat_card.dart';

class MenuScreen extends StatefulWidget {
  final int bestCrossings;
  final VoidCallback onPlay;

  const MenuScreen({
    super.key,
    required this.bestCrossings,
    required this.onPlay,
  });

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  void _showHowTo() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 34),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            Text(
              'HOW TO PLAY',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
                color: AppColors.yellow,
              ),
            ),
            SizedBox(height: 14),
            _Rule(text: 'Tap a lane when its cars STOP (green glow).'),
            _Rule(text: 'Cross 15 lanes to win. Speed keeps rising.'),
            _Rule(text: '3 wrong lanes — or a hit — ends the run.'),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = CurvedAnimation(parent: _intro, curve: Curves.easeOut);
    final scale = CurvedAnimation(parent: _intro, curve: Curves.elasticOut);
    final best = widget.bestCrossings.toString().padLeft(2, '0');

    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(AppAssets.bgMenu),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xD010110D), Color(0xA820211A), Color(0xD02B3027)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
              children: [
                // Top bar: best-score chip + settings.
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.yellow.withValues(alpha: 0.42),
                        ),
                      ),
                      child: Text(
                        'BEST $best/${GameConfig.goal}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: AppColors.yellow,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.settings,
                      size: 22,
                      color: AppColors.yellow,
                    ),
                  ],
                ),
                const Spacer(flex: 2),
                // Hero.
                ScaleTransition(
                  scale: scale,
                  child: const ChickenSprite(size: 140),
                ),
                const SizedBox(height: 20),
                FadeTransition(
                  opacity: fade,
                  child: const BrandTitle(text: 'CLUCK LANE', size: 40),
                ),
                const SizedBox(height: 10),
                const Text(
                  "CROSS 15 LANES. DON'T GET CLUCKED.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    StatCard(
                      value: '15',
                      label: 'Goal',
                      accentColor: AppColors.yellow,
                    ),
                    SizedBox(width: 14),
                    StatCard(
                      value: '3',
                      label: 'Lives',
                      accentColor: AppColors.green,
                    ),
                  ],
                ),
                const Spacer(flex: 3),
                const Text(
                  'TAP A LANE WHEN CARS STOP',
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                FadeTransition(
                  opacity: fade,
                  child: NeonButton(
                    label: 'PLAY',
                    icon: Icons.play_arrow,
                    onTap: widget.onPlay,
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _showHowTo,
                  child: const Text(
                    'HOW TO PLAY',
                    style: TextStyle(
                      fontSize: 12,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                const Spacer(),
                const Text(
                  'CHICKEN ROAD',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 3,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textFaint,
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

class _Rule extends StatelessWidget {
  final String text;
  const _Rule({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.chevron_right,
              size: 18,
              color: AppColors.magenta,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
