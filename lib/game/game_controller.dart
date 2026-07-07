import 'game_config.dart';

enum LanePhase { moving, stop }

enum TapResult { success, wrong, hit, ignored }

enum LoseReason { none, hitByCar, threeWrong }

/// Immutable snapshot of a single lane at a given moment.
class LaneState {
  final LanePhase phase;

  /// Vertical position of the car in the lane, normalized 0..1
  /// (0 = top of lane, 1 = bottom / chicken zone).
  final double carOffsetY;
  final bool isSafe;

  const LaneState({
    required this.phase,
    required this.carOffsetY,
    required this.isSafe,
  });
}

/// Plain (non-notifying) game state holder. The GameScreen drives ticks and
/// reads/mutates this. Kept free of Flutter imports for easy unit testing.
class GameController {
  GameController({this.tuning = GameTuning.standard});

  final GameTuning tuning;

  int crossings = 0;
  int wrongCount = 0;
  late int lives = tuning.maxLives;
  LoseReason loseReason = LoseReason.none;

  double get speedMultiplier => tuning.speedMultiplier(crossings);

  bool get isWin => crossings >= tuning.goal;
  bool get isLose => loseReason != LoseReason.none;
  bool get isOver => isWin || isLose;

  void reset() {
    crossings = 0;
    wrongCount = 0;
    lives = tuning.maxLives;
    loseReason = LoseReason.none;
  }

  /// Compute a lane's state deterministically from elapsed time.
  LaneState laneStateAt(int laneIndex, int elapsedMs) {
    final double speed = speedMultiplier;
    final double cycleMs = tuning.baseLaneCycleMs / speed;
    final double stopMs = tuning.stopWindowMs(crossings);
    final double movingMs = (cycleMs - stopMs).clamp(1.0, cycleMs);

    final double offsetMs = GameConfig.lanePhaseFraction[laneIndex] * cycleMs;
    final double t = (elapsedMs + offsetMs) % cycleMs;

    if (t < movingMs) {
      final double p = t / movingMs; // 0..1
      final double offsetY = -0.15 + p * 1.35; // travels top -> below zone
      return LaneState(
        phase: LanePhase.moving,
        carOffsetY: offsetY,
        isSafe: false,
      );
    } else {
      // Car parked above the lane; gap is open -> safe.
      return const LaneState(
        phase: LanePhase.stop,
        carOffsetY: -0.5,
        isSafe: true,
      );
    }
  }

  /// Handle a tap on [laneIndex] at [elapsedMs]. Mutates state and returns
  /// the outcome for the UI to animate.
  TapResult tapLane(int laneIndex, int elapsedMs) {
    if (isOver) return TapResult.ignored;
    final lane = laneStateAt(laneIndex, elapsedMs);

    if (lane.phase == LanePhase.stop) {
      crossings += 1;
      return TapResult.success;
    }

    // Moving lane: if the car is inside the chicken zone -> instant collision.
    if (lane.carOffsetY >= 0.5 && lane.carOffsetY <= 0.95) {
      loseReason = LoseReason.hitByCar;
      return TapResult.hit;
    }

    // Otherwise a mistimed tap on a busy lane.
    wrongCount += 1;
    lives = (tuning.maxLives - wrongCount).clamp(0, tuning.maxLives);
    if (wrongCount >= tuning.maxWrong) {
      loseReason = LoseReason.threeWrong;
      return TapResult.wrong; // caller checks isLose
    }
    return TapResult.wrong;
  }
}
