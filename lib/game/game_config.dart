import 'dart:math' as math;

/// Static gameplay tuning constants and progression formulas.
class GameConfig {
  GameConfig._();

  /// EXACTLY 8000ms — required by the screenshot pHash gate (rule #13).
  static const int loaderDurationMs = 8000;

  static const int goal = 15; // crossings needed to win
  static const int maxLives = 3;
  static const int maxWrong = 3;
  static const int laneCount = 3;

  static const double baseLaneCycleMs = 2200;

  /// Fixed per-lane phase offsets so the "safe" lane shifts unpredictably
  /// without calling Random() inside build().
  static const List<double> lanePhaseFraction = [0.0, 0.37, 0.71];

  static double speedMultiplier(int crossings) => 1.0 + crossings * 0.12;

  static double stopWindowMs(int crossings) =>
      math.max(420.0, 1000.0 - crossings * 45.0);
}

class GameTuning {
  const GameTuning({
    this.goal = GameConfig.goal,
    this.maxLives = GameConfig.maxLives,
    this.maxWrong = GameConfig.maxWrong,
    this.baseLaneCycleMs = GameConfig.baseLaneCycleMs,
    this.speedStep = 0.12,
    this.stopWindowStartMs = 1000,
    this.stopWindowDecayMs = 45,
    this.stopWindowMinMs = 420,
  });

  static const standard = GameTuning();

  final int goal;
  final int maxLives;
  final int maxWrong;
  final double baseLaneCycleMs;
  final double speedStep;
  final double stopWindowStartMs;
  final double stopWindowDecayMs;
  final double stopWindowMinMs;

  factory GameTuning.fromWorkerMap(Map<String, dynamic> data) {
    if (data.isEmpty) {
      return standard;
    }

    final goal = _readInt(
      data,
      const [
        'crossingsToWin',
        'crossings_to_win',
        'targetCrossings',
        'target_crossings',
        'goal',
        'fishToWin',
        'targetFish',
      ],
      GameConfig.goal,
      min: 1,
      max: 64,
    );
    final lives = _readInt(
      data,
      const ['maxLives', 'max_lives', 'pinMaxLives', 'pin_max_lives'],
      GameConfig.maxLives,
      min: 1,
      max: 9,
    );
    final wrong = _readInt(
      data,
      const ['maxWrong', 'max_wrong', 'pinStartLives', 'pin_start_lives'],
      GameConfig.maxWrong,
      min: 1,
      max: 9,
    );
    final speed = _readDouble(
      data,
      const ['speedMultiplier', 'speed_multiplier', 'pinBallSpeedMultiplier'],
      1,
      min: 0.35,
      max: 4,
    );
    final pressure = _readDouble(
      data,
      const [
        'difficultyMultiplier',
        'difficulty_multiplier',
        'pinGravityMultiplier',
      ],
      1,
      min: 0.35,
      max: 4,
    );

    return GameTuning(
      goal: goal,
      maxLives: lives,
      maxWrong: wrong,
      baseLaneCycleMs: (GameConfig.baseLaneCycleMs / speed).clamp(650, 5000),
      speedStep: (0.12 * pressure).clamp(0.02, 0.35),
      stopWindowStartMs: (1000 / speed).clamp(360, 1800),
      stopWindowDecayMs: (45 * pressure).clamp(10, 120),
      stopWindowMinMs: (420 / speed).clamp(180, 900),
    );
  }

  double speedMultiplier(int crossings) => 1.0 + crossings * speedStep;

  double stopWindowMs(int crossings) => math.max(
    stopWindowMinMs,
    stopWindowStartMs - crossings * stopWindowDecayMs,
  );

  static int _readInt(
    Map<String, dynamic> data,
    List<String> keys,
    int fallback, {
    required int min,
    required int max,
  }) {
    for (final key in keys) {
      final parsed = int.tryParse('${data[key] ?? ''}'.trim());
      if (parsed != null) {
        return parsed.clamp(min, max).toInt();
      }
    }
    return fallback;
  }

  static double _readDouble(
    Map<String, dynamic> data,
    List<String> keys,
    double fallback, {
    required double min,
    required double max,
  }) {
    for (final key in keys) {
      final parsed = double.tryParse('${data[key] ?? ''}'.trim());
      if (parsed != null) {
        return parsed.clamp(min, max).toDouble();
      }
    }
    return fallback;
  }
}
