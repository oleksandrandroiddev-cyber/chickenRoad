import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../assets.dart';
import '../theme.dart';
import '../game/game_config.dart';
import '../game/game_controller.dart';
import '../widgets/lane_column.dart';
import '../widgets/chicken_sprite.dart';
import '../widgets/progress_segment_bar.dart';
import '../widgets/lives_row.dart';

class GameScreen extends StatefulWidget {
  final void Function(bool win, int crossings, double speed, LoseReason reason)
  onGameOver;
  final GameTuning tuning;

  const GameScreen({
    super.key,
    required this.onGameOver,
    this.tuning = GameTuning.standard,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late final GameController _game = GameController(tuning: widget.tuning);

  late final Ticker _ticker;
  int _elapsedMs = 0;

  late final AnimationController _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
  );

  bool _finished = false;
  bool _flash = false;

  static const List<Color> _laneTints = [
    AppColors.magenta,
    AppColors.magentaLight,
    AppColors.yellow,
  ];
  static const List<String> _laneLabels = ['L', 'M', 'R'];

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      if (!_finished) {
        setState(() => _elapsedMs = elapsed.inMilliseconds);
      }
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _hop.dispose();
    super.dispose();
  }

  void _endGame(bool win, LoseReason reason) {
    if (_finished) return;
    _finished = true;
    final crossings = _game.crossings;
    final speed = _game.speedMultiplier;
    Future.delayed(const Duration(milliseconds: 480), () {
      if (mounted) widget.onGameOver(win, crossings, speed, reason);
    });
  }

  void _onLaneTap(int i) {
    if (_finished) return;
    final result = _game.tapLane(i, _elapsedMs);
    switch (result) {
      case TapResult.success:
        _hop.forward(from: 0);
        setState(() {});
        if (_game.isWin) _endGame(true, LoseReason.none);
        break;
      case TapResult.hit:
        setState(() => _flash = true);
        _endGame(false, LoseReason.hitByCar);
        break;
      case TapResult.wrong:
        setState(() {});
        if (_game.isLose) {
          setState(() => _flash = true);
          _endGame(false, LoseReason.threeWrong);
        }
        break;
      case TapResult.ignored:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final speed = _game.speedMultiplier;
    final lane = (_game.crossings + 1).clamp(1, widget.tuning.goal);

    return Stack(
      children: [
        Column(
          children: [
            _buildHeader(lane),
            Expanded(child: _buildGameArea()),
            _buildControls(speed),
          ],
        ),
        if (_flash)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                color: AppColors.magenta.withValues(alpha: 0.35),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildHeader(int lane) {
    final laneStr = lane.toString().padLeft(2, '0');
    return Container(
      padding: const EdgeInsets.only(top: 44, left: 12, right: 12, bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xE60A0A0F),
        border: Border(
          bottom: BorderSide(color: AppColors.magenta.withValues(alpha: 0.13)),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          _glassIcon(
            Icons.arrow_back,
            () => widget.onGameOver(
              false,
              _game.crossings,
              _game.speedMultiplier,
              LoseReason.none,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'LANE $laneStr / ${widget.tuning.goal}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                    color: AppColors.yellow,
                  ),
                ),
                const SizedBox(height: 6),
                ProgressSegmentBar(
                  crossings: _game.crossings,
                  goal: widget.tuning.goal,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          LivesRow(lives: _game.lives),
        ],
      ),
    );
  }

  Widget _glassIcon(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.06),
          border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
        ),
        child: Icon(icon, size: 22, color: AppColors.textSecondary),
      ),
    );
  }

  Widget _buildGameArea() {
    return Container(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage(AppAssets.bgGame),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.bgDeep.withValues(alpha: 0.55),
              AppColors.surface.withValues(alpha: 0.35),
            ],
          ),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double areaW = constraints.maxWidth;
            final double areaH = constraints.maxHeight;
            final double laneH = areaH - 24;
            final double laneW = (areaW - 32) / GameConfig.laneCount;

            return Stack(
              alignment: Alignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(GameConfig.laneCount, (i) {
                      return LaneColumn(
                        laneIndex: i,
                        state: _game.laneStateAt(i, _elapsedMs),
                        width: laneW - 6,
                        height: laneH,
                        carTint: _laneTints[i],
                        onTap: () => _onLaneTap(i),
                      );
                    }),
                  ),
                ),
                // Chicken at bottom-center with hop bounce.
                Positioned(
                  bottom: 18,
                  child: AnimatedBuilder(
                    animation: _hop,
                    builder: (context, child) {
                      final t = _hop.value;
                      final dy = -36 * (t < 0.5 ? t * 2 : (1 - t) * 2);
                      final scale =
                          1.0 + 0.15 * (t < 0.5 ? t * 2 : (1 - t) * 2);
                      return Transform.translate(
                        offset: Offset(0, dy),
                        child: Transform.scale(scale: scale, child: child),
                      );
                    },
                    child: const ChickenSprite(size: 64),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildControls(double speed) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 22),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: AppColors.magenta.withValues(alpha: 0.13)),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: List.generate(GameConfig.laneCount, (i) {
              final safe = _game.laneStateAt(i, _elapsedMs).isSafe;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: GestureDetector(
                    onTap: () => _onLaneTap(i),
                    child: Container(
                      height: 64,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: Colors.white.withValues(alpha: 0.05),
                        border: Border.all(
                          color: safe
                              ? AppColors.green.withValues(alpha: 0.7)
                              : AppColors.yellow.withValues(alpha: 0.32),
                          width: safe ? 2 : 1,
                        ),
                        boxShadow: safe
                            ? [
                                BoxShadow(
                                  color: AppColors.green.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 14,
                                ),
                              ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _laneLabels[i],
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: safe
                              ? AppColors.green
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SPEED x${speed.toStringAsFixed(1)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  color: AppColors.yellow,
                ),
              ),
              Text(
                'WRONG ${_game.wrongCount}/${widget.tuning.maxWrong}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1,
                  color: AppColors.magenta,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
