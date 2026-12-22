import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:incursion_rift_defense/game/game_constants.dart';
import 'package:incursion_rift_defense/game/game_engine.dart';
import 'package:incursion_rift_defense/game/game_models.dart';
import 'package:incursion_rift_defense/main.dart';

void main() {
  group('GameEngine', () {
    test('starts in menu and transitions cleanly to playing', () {
      final engine = GameEngine(random: math.Random(42));
      expect(engine.phase, GamePhase.menu);

      engine.startGame();
      expect(engine.phase, GamePhase.playing);
      expect(engine.score, 0);
      expect(engine.wave, 1);
      expect(engine.integrity, GameConstants.maxIntegrity);
    });

    test('deflects incoming threats and increments score/combo', () {
      final engine = GameEngine(random: math.Random(1));
      engine.startGame();
      engine.shieldAngle = 0.0;
      engine.targetShieldAngle = 0.0;

      // Place a shard right outside the shield moving directly into it.
      engine.threats.add(
        Threat(
          id: 999,
          type: ThreatType.shard,
          angle: 0.0,
          distance: GameConstants.shieldRadius + 0.03,
          speed: 0.5,
          radius: 0.044,
          hp: 1,
          color: GameColors.doomEmerald,
        ),
      );

      engine.update(0.016);

      expect(engine.deflectCount, 1);
      expect(engine.combo, 1);
      expect(engine.score, greaterThan(0));
    });

    test('pulse cannon clears threats when energy is full', () {
      final engine = GameEngine(random: math.Random(7));
      engine.startGame();
      engine.pulseEnergy = GameConstants.maxPulseEnergy;
      engine.threats.add(
        Threat(
          id: 1001,
          type: ThreatType.plasma,
          angle: math.pi,
          distance: 0.65,
          speed: 0.4,
          radius: 0.04,
          hp: 1,
          color: GameColors.crimsonAlert,
        ),
      );

      final fired = engine.triggerPulseCannon();
      expect(fired, isTrue);
      expect(engine.pulseEnergy, 0.0);
      expect(engine.threats.where((t) => !t.deflected), isEmpty);
      expect(engine.score, greaterThan(0));
    });
  });

  testWidgets('IncursionApp renders main menu cleanly', (tester) async {
    await tester.pumpWidget(const IncursionApp());
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('INCURSION'), findsOneWidget);
    expect(find.text('RIFT DEFENSE'), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
  });
}
