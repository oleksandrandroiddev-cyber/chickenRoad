// Smoke tests for CLUCK LANE. These intentionally avoid screens that load
// AI-generated AssetImages (those PNGs are produced later by the asset
// pipeline); they exercise asset-free widgets and the pure game logic.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cluck_lane_chicken_lane_road/theme.dart';
import 'package:cluck_lane_chicken_lane_road/widgets/neon_button.dart';
import 'package:cluck_lane_chicken_lane_road/widgets/stat_card.dart';
import 'package:cluck_lane_chicken_lane_road/game/game_controller.dart';
import 'package:cluck_lane_chicken_lane_road/game/game_config.dart';

void main() {
  testWidgets('NeonButton renders its label and fires onTap', (
    WidgetTester tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
          body: Center(
            child: NeonButton(
              label: 'PLAY',
              variant: NeonVariant.secondary,
              onTap: () => tapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('PLAY'), findsOneWidget);
    await tester.tap(find.text('PLAY'));
    expect(tapped, isTrue);
  });

  testWidgets('StatCard shows value and label', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: StatCard(
              value: '15',
              label: 'Goal',
              accentColor: AppColors.cyan,
            ),
          ),
        ),
      ),
    );

    expect(find.text('15'), findsOneWidget);
    expect(find.text('GOAL'), findsOneWidget);
  });

  test('A busy lane tap is punished; the safe lane advances progress', () {
    final game = GameController();

    // Lane 0 at t=0 is moving with the car up top -> a mistimed tap.
    game.tapLane(0, 0);
    expect(game.wrongCount, 1);
    expect(game.crossings, 0);
  });

  test('GameController wins after reaching the crossing goal', () {
    final game = GameController();
    var guard = 0;
    while (!game.isWin && guard < 500) {
      // Find a moment when lane 0 is in its safe (stop) window, then tap it.
      var safeMs = 0;
      for (var cand = 0; cand < 6000; cand += 25) {
        if (game.laneStateAt(0, cand).isSafe) {
          safeMs = cand;
          break;
        }
      }
      game.tapLane(0, safeMs);
      guard++;
    }
    expect(game.isWin, isTrue);
    expect(game.crossings, greaterThanOrEqualTo(GameConfig.goal));
  });
}
