import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../audio/sound_engine.dart';
import '../storage/score_storage.dart';
import 'game_constants.dart';
import 'game_models.dart';

/// Pure simulation engine for INCURSION: Rift Defense.
///
/// Uses normalized arena coordinates centered at `(0, 0)` where the outer
/// incursion rift boundary sits at radius `1.0`.
class GameEngine extends ChangeNotifier {
  GameEngine({
    math.Random? random,
    SoundEngine? sound,
    ScoreStorage? storage,
  })  : _rng = random ?? math.Random(),
        sound = sound ?? SoundEngine(),
        _storage = storage ?? ScoreStorage() {
    bestScore = _storage.loadBestScore();
    _initStars();
    _initRiftCracks();
  }

  final math.Random _rng;
  final SoundEngine sound;
  final ScoreStorage _storage;

  void toggleMute() {
    sound.toggleMute();
    notifyListeners();
  }

  // State
  GamePhase phase = GamePhase.menu;
  double worldTime = 0.0;

  // Player / Shield
  double shieldAngle = -math.pi / 2;
  double targetShieldAngle = -math.pi / 2;
  double shieldArc = GameConstants.baseShieldArc;
  double shieldAngularVelocity = 0.0;
  double shieldFlash = 0.0;
  double parryFlash = 0.0;
  double coreFlash = 0.0;
  double corePulsePhase = 0.0;
  int _keyboardDirection = 0; // -1 left, 0 none, 1 right

  // Progression & Stats
  int score = 0;
  int bestScore = 0;
  int wave = 1;
  int combo = 0;
  int maxCombo = 0;
  int deflectCount = 0;
  int perfectCount = 0;
  int integrity = GameConstants.maxIntegrity;
  double pulseEnergy = 35.0; // Start partially charged so first Pulse feels close
  double waveTimer = 0.0;
  double waveBannerTimer = 0.0;

  // Juice / Camera
  double hitstopTimer = 0.0;
  double shakeIntensity = 0.0;
  double shakeX = 0.0;
  double shakeY = 0.0;
  double pulseCannonFlash = 0.0;
  double dangerVignette = 0.0;

  // Entities
  final List<Threat> threats = [];
  final List<Particle> particles = [];
  final List<Shockwave> shockwaves = [];
  final List<LightningBolt> lightningBolts = [];
  final List<RiftCrack> riftCracks = [];
  final List<FloatingText> floatingTexts = [];
  final List<Star> stars = [];

  int _nextThreatId = 1;
  double _spawnTimer = 0.8;
  double _ambientLightningTimer = 1.6;
  double _menuAmbientTimer = 0.55;

  bool get isPulseReady => pulseEnergy >= GameConstants.maxPulseEnergy;

  double get waveProgress =>
      (waveTimer / _currentWaveDuration).clamp(0.0, 1.0);

  double get _currentWaveDuration =>
      GameConstants.baseWaveDuration + (wave - 1) * 3.0;

  void _initStars() {
    stars.clear();
    for (int i = 0; i < GameConstants.starCount; i++) {
      final layer = i % 3;
      stars.add(
        Star(
          x: _rng.nextDouble() * 2.0 - 1.0,
          y: _rng.nextDouble() * 2.0 - 1.0,
          size: 0.7 + layer * 0.65 + _rng.nextDouble() * 0.5,
          baseAlpha: 0.25 + _rng.nextDouble() * 0.55,
          twinkleSpeed: 0.8 + _rng.nextDouble() * 2.2,
          phase: _rng.nextDouble() * math.pi * 2,
          layer: layer,
        ),
      );
    }
  }

  void _initRiftCracks() {
    riftCracks.clear();
    const crackCount = 10;
    for (int i = 0; i < crackCount; i++) {
      final baseAngle = (i / crackCount) * math.pi * 2 + (_rng.nextDouble() - 0.5) * 0.28;
      final color = i.isEven ? GameColors.doomEmerald : GameColors.riftViolet;
      riftCracks.add(_buildRiftCrack(baseAngle, color));
    }
  }

  RiftCrack _buildRiftCrack(double angle, Color color) {
    final points = <Offset>[];
    const segments = 6;
    double r = 1.08;
    double a = angle;
    for (int s = 0; s <= segments; s++) {
      points.add(Offset(math.cos(a) * r, math.sin(a) * r));
      r -= 0.042 + _rng.nextDouble() * 0.032;
      a += (_rng.nextDouble() - 0.5) * 0.14;
    }
    return RiftCrack(
      angle: angle,
      points: points,
      pulsePhase: _rng.nextDouble() * math.pi * 2,
      color: color,
      intensity: 0.35 + _rng.nextDouble() * 0.35,
    );
  }

  // --- Controls ---

  void setShieldTargetFromOffset(Offset dxdy) {
    if (dxdy.distanceSquared < 16.0) return;
    targetShieldAngle = math.atan2(dxdy.dy, dxdy.dx);
  }

  void setKeyboardDirection(int direction) {
    _keyboardDirection = direction.clamp(-1, 1);
  }

  void startGame() {
    score = 0;
    wave = 1;
    combo = 0;
    maxCombo = 0;
    deflectCount = 0;
    perfectCount = 0;
    integrity = GameConstants.maxIntegrity;
    pulseEnergy = 35.0;
    waveTimer = 0.0;
    waveBannerTimer = 2.0;
    hitstopTimer = 0.0;
    shakeIntensity = 0.0;
    pulseCannonFlash = 0.0;
    dangerVignette = 0.0;
    shieldFlash = 0.0;
    parryFlash = 0.0;
    coreFlash = 0.0;
    shieldArc = GameConstants.baseShieldArc;

    threats.clear();
    particles.clear();
    shockwaves.clear();
    lightningBolts.clear();
    floatingTexts.clear();

    _spawnTimer = 0.75;
    _ambientLightningTimer = 1.4;
    phase = GamePhase.playing;

    _addShockwave(0, 0, GameConstants.coreRadius, 1.05, 0.75,
        GameColors.doomEmerald, 4.5);
    _spawnRadialBurst(0, 0, 26, GameColors.doomEmerald, minSpeed: 0.4, maxSpeed: 1.5);
    sound.playStart();
    notifyListeners();
  }

  void togglePause() {
    if (phase == GamePhase.playing) {
      phase = GamePhase.paused;
      notifyListeners();
    } else if (phase == GamePhase.paused) {
      phase = GamePhase.playing;
      notifyListeners();
    }
  }

  void returnToMenu() {
    phase = GamePhase.menu;
    threats.clear();
    floatingTexts.clear();
    notifyListeners();
  }

  /// Unleashes the Repulsor Pulse Cannon when energy reaches 100%.
  bool triggerPulseCannon() {
    if (phase != GamePhase.playing || !isPulseReady) return false;

    pulseEnergy = 0.0;
    pulseCannonFlash = 1.0;
    hitstopTimer = 0.055;
    shakeIntensity = 0.042;
    coreFlash = 1.0;
    sound.playPulseCannon();

    _addShockwave(
      0,
      0,
      GameConstants.coreRadius,
      1.35,
      0.85,
      GameColors.doomEmerald,
      10.0,
      isPulseCannon: true,
    );
    _addShockwave(
      0,
      0,
      GameConstants.coreRadius * 0.7,
      1.15,
      0.65,
      GameColors.nexusGold,
      5.0,
      isPulseCannon: true,
    );

    // Radial arcs of emerald lightning
    for (int i = 0; i < 8; i++) {
      final a = (i / 8) * math.pi * 2 + _rng.nextDouble() * 0.25;
      _spawnLightning(
        Offset(math.cos(a) * GameConstants.coreRadius,
            math.sin(a) * GameConstants.coreRadius),
        Offset(math.cos(a) * 1.05, math.sin(a) * 1.05),
        i.isEven ? GameColors.doomEmerald : GameColors.nexusWarm,
        strokeWidth: 3.0,
        life: 0.42,
      );
    }

    int cleared = 0;
    for (final threat in threats) {
      if (threat.type == ThreatType.nexus) {
        // Auto-collect Nexus orbs during Pulse!
        _collectNexus(threat);
        continue;
      }
      if (!threat.deflected) {
        cleared++;
        final tx = math.cos(threat.angle) * threat.distance;
        final ty = math.sin(threat.angle) * threat.distance;
        _spawnRadialBurst(tx, ty, 12, threat.color, minSpeed: 0.25, maxSpeed: 0.95);
        threat.deflected = true;
        threat.hp = 0;
        threat.deflectVelocity = 1.8;
      }
    }

    threats.removeWhere((t) => t.hp <= 0);

    if (cleared > 0) {
      combo += cleared;
      if (combo > maxCombo) maxCombo = combo;
      final bonus = cleared * 120;
      score += bonus;
      _addFloatingText(0, -0.34, 'PULSE +$bonus', GameColors.doomEmerald,
          scale: 1.35, life: 1.25);
    } else {
      _addFloatingText(0, -0.34, 'INCURSION REPELLED', GameColors.doomEmerald,
          scale: 1.15, life: 1.1);
    }

    // Calm rift cracks briefly
    for (final crack in riftCracks) {
      crack.intensity = 0.2;
    }

    notifyListeners();
    return true;
  }

  // --- Main Loop ---

  void update(double rawDt) {
    final dt = rawDt.clamp(0.0, GameConstants.maxDt);
    if (dt <= 0) return;

    worldTime += dt;
    corePulsePhase += dt * (phase == GamePhase.playing ? 3.2 : 1.7);

    // Decay screen shake & flashes even during hitstop
    _updateShake(dt);
    shieldFlash = math.max(0.0, shieldFlash - dt * 4.5);
    parryFlash = math.max(0.0, parryFlash - dt * 3.4);
    coreFlash = math.max(0.0, coreFlash - dt * 3.2);
    pulseCannonFlash = math.max(0.0, pulseCannonFlash - dt * 2.2);
    dangerVignette = math.max(0.0, dangerVignette - dt * 1.4);
    if (waveBannerTimer > 0) {
      waveBannerTimer = math.max(0.0, waveBannerTimer - dt);
    }

    _updateParticlesAndEffects(dt);
    _updateRiftCracks(dt);

    if (phase == GamePhase.paused) return;

    if (phase == GamePhase.menu || phase == GamePhase.gameOver) {
      _updateMenuAmbient(dt);
      notifyListeners();
      return;
    }

    // Hitstop freeze for tactile impact feel
    if (hitstopTimer > 0) {
      hitstopTimer = math.max(0.0, hitstopTimer - dt);
      notifyListeners();
      return;
    }

    _updateShield(dt);
    _updateWaveAndSpawning(dt);
    _updateThreats(dt);
    _updateAmbientLightning(dt);

    // Subtle energy regen on high combo
    if (combo >= 5 && pulseEnergy < GameConstants.maxPulseEnergy) {
      pulseEnergy = math.min(
        GameConstants.maxPulseEnergy,
        pulseEnergy + dt * (1.2 + math.min(combo, 20) * 0.1),
      );
    }

    // Slight shield widen when Pulse is ready (visual + power feel)
    final desiredArc = isPulseReady
        ? GameConstants.baseShieldArc + 0.14
        : GameConstants.baseShieldArc;
    shieldArc += (desiredArc - shieldArc) * math.min(1.0, dt * 6.0);

    notifyListeners();
  }

  void _updateMenuAmbient(double dt) {
    // Gentle autonomous shield orbit in the live background
    shieldAngle = _normalizeAngle(shieldAngle + dt * 0.65);
    targetShieldAngle = shieldAngle;

    _menuAmbientTimer -= dt;
    if (_menuAmbientTimer <= 0) {
      _menuAmbientTimer = 0.65 + _rng.nextDouble() * 0.55;
      final a = _rng.nextDouble() * math.pi * 2;
      final isEmerald = _rng.nextBool();
      _addShockwave(
        math.cos(a) * 0.85,
        math.sin(a) * 0.85,
        0.02,
        0.22,
        1.1,
        isEmerald ? GameColors.doomEmerald : GameColors.riftViolet,
        1.8,
      );
      _spawnLightning(
        Offset(math.cos(a) * 1.05, math.sin(a) * 1.05),
        Offset(math.cos(a + 0.18) * 0.78, math.sin(a + 0.18) * 0.78),
        isEmerald ? GameColors.doomEmerald : GameColors.riftViolet,
        strokeWidth: 1.5,
        life: 0.25,
      );
    }
  }

  void _updateShield(double dt) {
    if (_keyboardDirection != 0) {
      targetShieldAngle = _normalizeAngle(
        targetShieldAngle + _keyboardDirection * GameConstants.keyboardTurnSpeed * dt,
      );
    }

    final diff = _shortestAngleDiff(shieldAngle, targetShieldAngle);
    final followRate = math.min(1.0, dt * 22.0);
    final delta = diff * followRate;
    shieldAngle = _normalizeAngle(shieldAngle + delta);
    shieldAngularVelocity = delta.abs() / math.max(dt, 0.0001);
  }

  void _updateWaveAndSpawning(double dt) {
    waveTimer += dt;
    if (waveTimer >= _currentWaveDuration) {
      waveTimer = 0.0;
      wave++;
      waveBannerTimer = 2.4;
      score += 250 * wave;
      sound.playWaveUp();
      _addShockwave(0, 0, GameConstants.coreRadius, 1.15, 0.9,
          GameColors.riftViolet, 5.5);
      _addFloatingText(0, -0.45, 'WAVE $wave', GameColors.iceWhite,
          scale: 1.35, life: 1.6);

      // Refresh a couple of rift cracks dramatically
      final idx = _rng.nextInt(riftCracks.length);
      riftCracks[idx] = _buildRiftCrack(
        _rng.nextDouble() * math.pi * 2,
        wave.isEven ? GameColors.riftMagenta : GameColors.doomEmerald,
      );
      riftCracks[idx].intensity = 1.0;
    }

    _spawnTimer -= dt;
    if (_spawnTimer <= 0) {
      _spawnWavePattern();
      final baseInterval = math.max(0.42, 1.32 - (wave - 1) * 0.095);
      _spawnTimer = baseInterval * (0.78 + _rng.nextDouble() * 0.42);
    }
  }

  void _spawnWavePattern() {
    final roll = _rng.nextDouble();

    // Occasional golden Nexus orb to reward daring play
    if (roll < 0.095) {
      _spawnThreat(ThreatType.nexus, _rng.nextDouble() * math.pi * 2);
      return;
    }

    // Pincer incursion starting at wave 2
    if (wave >= 2 && roll < 0.28) {
      final baseAngle = _rng.nextDouble() * math.pi * 2;
      _spawnThreat(ThreatType.shard, baseAngle);
      _spawnThreat(ThreatType.shard, baseAngle + math.pi * (0.78 + _rng.nextDouble() * 0.44));
      return;
    }

    // Rapid twin burst starting at wave 3
    if (wave >= 3 && roll < 0.43) {
      final baseAngle = _rng.nextDouble() * math.pi * 2;
      _spawnThreat(ThreatType.plasma, baseAngle);
      _spawnThreat(ThreatType.shard, baseAngle + (_rng.nextBool() ? 0.34 : -0.34));
      return;
    }

    // Single escalated threat
    if (wave >= 4 && roll > 0.84) {
      _spawnThreat(ThreatType.titan, _rng.nextDouble() * math.pi * 2);
    } else if (wave >= 2 && roll > 0.68) {
      _spawnThreat(ThreatType.splitter, _rng.nextDouble() * math.pi * 2);
    } else if (roll > 0.50) {
      _spawnThreat(ThreatType.plasma, _rng.nextDouble() * math.pi * 2);
    } else {
      _spawnThreat(ThreatType.shard, _rng.nextDouble() * math.pi * 2);
    }
  }

  void _spawnThreat(
    ThreatType type,
    double angle, {
    double startDistance = 1.06,
  }) {
    final speedScale = 1.0 + math.min(wave - 1, 10) * 0.068;
    double speed;
    double radius;
    int hp;
    Color color;
    double drift = 0.0;
    double spinSpeed = 0.0;

    switch (type) {
      case ThreatType.shard:
        speed = (0.37 + _rng.nextDouble() * 0.09) * speedScale;
        radius = 0.044;
        hp = 1;
        color = GameColors.doomEmerald;
        spinSpeed = (_rng.nextBool() ? 1 : -1) * (2.5 + _rng.nextDouble() * 2.0);
        break;
      case ThreatType.plasma:
        speed = (0.56 + _rng.nextDouble() * 0.11) * speedScale;
        radius = 0.036;
        hp = 1;
        color = GameColors.crimsonAlert;
        drift = (_rng.nextDouble() - 0.5) * (wave >= 3 ? 0.42 : 0.18);
        break;
      case ThreatType.splitter:
        speed = (0.29 + _rng.nextDouble() * 0.05) * speedScale;
        radius = 0.060;
        hp = 1;
        color = GameColors.riftViolet;
        spinSpeed = 1.9;
        break;
      case ThreatType.nexus:
        speed = (0.31 + _rng.nextDouble() * 0.06) * speedScale;
        radius = 0.048;
        hp = 1;
        color = GameColors.nexusGold;
        spinSpeed = -2.8;
        break;
      case ThreatType.titan:
        speed = (0.24 + _rng.nextDouble() * 0.04) * speedScale;
        radius = 0.068;
        hp = 2;
        color = GameColors.arcaneTeal;
        spinSpeed = 1.1;
        break;
    }

    final normalizedAngle = _normalizeAngle(angle);
    threats.add(
      Threat(
        id: _nextThreatId++,
        type: type,
        angle: normalizedAngle,
        distance: startDistance,
        speed: speed,
        radius: radius,
        hp: hp,
        color: color,
        angularDrift: drift,
        spin: _rng.nextDouble() * math.pi * 2,
        spinSpeed: spinSpeed,
        trail: [],
      ),
    );

    // Highlight nearest rift crack and flash portal spawn spark
    final sx = math.cos(normalizedAngle) * startDistance;
    final sy = math.sin(normalizedAngle) * startDistance;
    if (startDistance > 0.9) {
      _addShockwave(sx, sy, 0.015, 0.13, 0.42, color, 2.2);
      _boostNearestCrack(normalizedAngle, 0.85);
    }
  }

  void _updateThreats(double dt) {
    final toRemove = <int>{};
    final pendingSpawns = <({ThreatType type, double angle, double dist})>[];

    for (final threat in threats) {
      threat.spin += threat.spinSpeed * dt;
      threat.flashTimer = math.max(0.0, threat.flashTimer - dt * 5.0);

      // Update trail
      final px = math.cos(threat.angle) * threat.distance;
      final py = math.sin(threat.angle) * threat.distance;
      if (threat.trail.length > (threat.deflected ? 10 : 7)) {
        threat.trail = threat.trail.sublist(1);
      }
      threat.trail = [...threat.trail, Offset(px, py)];

      if (threat.deflected) {
        threat.distance += threat.deflectVelocity * dt;
        threat.angle = _normalizeAngle(threat.angle + threat.angularDrift * 0.4 * dt);

        // Deflected projectiles can smash other incoming threats for chain bonus!
        final nx = math.cos(threat.angle) * threat.distance;
        final ny = math.sin(threat.angle) * threat.distance;
        for (final other in threats) {
          if (other.id == threat.id ||
              other.deflected ||
              toRemove.contains(other.id) ||
              other.type == ThreatType.nexus) {
            continue;
          }
          final ox = math.cos(other.angle) * other.distance;
          final oy = math.sin(other.angle) * other.distance;
          final distSq = (nx - ox) * (nx - ox) + (ny - oy) * (ny - oy);
          final hitR = threat.radius + other.radius + 0.02;
          if (distSq <= hitR * hitR) {
            toRemove.add(other.id);
            combo++;
            if (combo > maxCombo) maxCombo = combo;
            const bonus = 150;
            score += bonus + combo * 15;
            pulseEnergy = math.min(GameConstants.maxPulseEnergy, pulseEnergy + 8.0);
            _spawnRadialBurst(ox, oy, 16, other.color, minSpeed: 0.3, maxSpeed: 1.0);
            _addShockwave(ox, oy, 0.02, 0.18, 0.36, GameColors.doomEmerald, 3.0);
            _addFloatingText(ox, oy, 'CHAIN +$bonus', GameColors.arcaneTeal, scale: 0.95);
            shakeIntensity = math.max(shakeIntensity, 0.014);
            sound.playChain();
          }
        }

        if (threat.distance > 1.25) {
          toRemove.add(threat.id);
        }
        continue;
      }

      // Move inward
      threat.distance -= threat.speed * dt;
      threat.angle = _normalizeAngle(threat.angle + threat.angularDrift * dt);

      // Check shield collision
      final shieldInner = GameConstants.shieldRadius - GameConstants.shieldThickness * 0.8;
      final shieldOuter = GameConstants.shieldRadius + GameConstants.shieldThickness * 0.9 + threat.radius * 0.55;
      if (threat.distance <= shieldOuter && threat.distance >= shieldInner) {
        final angleDiff = _shortestAngleDiff(shieldAngle, threat.angle).abs();
        if (angleDiff <= shieldArc * 0.5 + 0.08) {
          if (threat.type == ThreatType.nexus) {
            _collectNexus(threat);
            toRemove.add(threat.id);
            continue;
          }

          final isPerfect = angleDiff <= GameConstants.parryCenterBonusRad ||
              shieldAngularVelocity >= GameConstants.parryAngularVelocityThreshold;

          _handleDeflect(threat, isPerfect, pendingSpawns);
          continue;
        }
      }

      // Check core collision
      if (threat.distance <= GameConstants.coreRadius + threat.radius * 0.45) {
        toRemove.add(threat.id);
        if (threat.type == ThreatType.nexus) {
          _collectNexus(threat);
        } else {
          _handleCoreHit(threat);
        }
      }
    }

    if (toRemove.isNotEmpty) {
      threats.removeWhere((t) => toRemove.contains(t.id));
    }

    for (final s in pendingSpawns) {
      _spawnThreat(s.type, s.angle, startDistance: s.dist);
    }
  }

  void _handleDeflect(
    Threat threat,
    bool isPerfect,
    List<({ThreatType type, double angle, double dist})> pendingSpawns,
  ) {
    final hitX = math.cos(threat.angle) * GameConstants.shieldRadius;
    final hitY = math.sin(threat.angle) * GameConstants.shieldRadius;

    deflectCount++;
    combo++;
    if (combo > maxCombo) maxCombo = combo;

    shieldFlash = 1.0;

    if (isPerfect) {
      perfectCount++;
      parryFlash = 1.0;
      hitstopTimer = 0.032;
      shakeIntensity = math.max(shakeIntensity, 0.02);
      pulseEnergy = math.min(GameConstants.maxPulseEnergy, pulseEnergy + 14.0);
      final pts = 120 + combo * 20;
      score += pts;
      _addFloatingText(hitX, hitY - 0.06, 'PERFECT +$pts', GameColors.doomEmerald,
          scale: 1.08, life: 0.9);
      _addShockwave(hitX, hitY, 0.025, 0.28, 0.42, GameColors.doomEmerald, 3.8);
      _spawnRadialBurst(hitX, hitY, 20, GameColors.doomEmerald, minSpeed: 0.35, maxSpeed: 1.2);
      _spawnLightning(
        Offset(hitX, hitY),
        Offset(math.cos(threat.angle) * 0.98, math.sin(threat.angle) * 0.98),
        GameColors.doomEmerald,
        strokeWidth: 2.2,
        life: 0.22,
      );
      sound.playPerfectParry();
    } else {
      shakeIntensity = math.max(shakeIntensity, 0.011);
      pulseEnergy = math.min(GameConstants.maxPulseEnergy, pulseEnergy + 7.5);
      final pts = 50 + combo * 10;
      score += pts;
      _addFloatingText(hitX, hitY - 0.05, '+$pts', GameColors.iceWhite,
          scale: 0.85, life: 0.7);
      _addShockwave(hitX, hitY, 0.02, 0.16, 0.28, GameColors.arcaneTeal, 2.4);
      _spawnRadialBurst(hitX, hitY, 10, threat.color, minSpeed: 0.22, maxSpeed: 0.78);
      sound.playDeflect();
    }

    // Splitter splits if NOT perfectly parried
    if (threat.type == ThreatType.splitter && !isPerfect) {
      pendingSpawns.add((
        type: ThreatType.shard,
        angle: threat.angle + 0.48,
        dist: GameConstants.shieldRadius + 0.28,
      ));
      pendingSpawns.add((
        type: ThreatType.shard,
        angle: threat.angle - 0.48,
        dist: GameConstants.shieldRadius + 0.28,
      ));
      _addFloatingText(hitX, hitY + 0.05, 'SPLIT!', GameColors.riftMagenta, scale: 0.82);
    }

    // Reflect outward!
    threat.deflected = true;
    threat.distance = GameConstants.shieldRadius + 0.045;
    threat.deflectVelocity = isPerfect ? 1.55 : 1.05;
    threat.flashTimer = 1.0;
    threat.trail = [];
    // Slight knock deflection variation
    threat.angularDrift = (threat.angle - shieldAngle) * 0.25;
  }

  void _collectNexus(Threat threat) {
    final nx = math.cos(threat.angle) * threat.distance;
    final ny = math.sin(threat.angle) * threat.distance;
    pulseEnergy = math.min(GameConstants.maxPulseEnergy, pulseEnergy + 24.0);
    if (integrity < GameConstants.maxIntegrity) {
      integrity++;
      _addFloatingText(nx, ny - 0.05, '+1 CORE', GameColors.nexusGold, scale: 1.05);
    } else {
      score += 300;
      _addFloatingText(nx, ny - 0.05, 'NEXUS +300', GameColors.nexusGold, scale: 1.05);
    }
    _addShockwave(nx, ny, 0.02, 0.26, 0.5, GameColors.nexusGold, 3.2);
    _spawnRadialBurst(nx, ny, 18, GameColors.nexusGold, minSpeed: 0.25, maxSpeed: 0.95);
    coreFlash = 0.7;
    sound.playNexus();
  }

  void _handleCoreHit(Threat threat) {
    final hx = math.cos(threat.angle) * GameConstants.coreRadius;
    final hy = math.sin(threat.angle) * GameConstants.coreRadius;

    integrity = math.max(0, integrity - 1);
    combo = 0;
    coreFlash = 1.0;
    dangerVignette = 1.0;
    hitstopTimer = 0.055;
    shakeIntensity = 0.048;

    _addShockwave(0, 0, GameConstants.coreRadius, 0.55, 0.5,
        GameColors.crimsonAlert, 5.0);
    _spawnRadialBurst(hx, hy, 24, GameColors.crimsonAlert, minSpeed: 0.3, maxSpeed: 1.25);
    _addFloatingText(0, -0.22, 'BREACH!', GameColors.crimsonAlert,
        scale: 1.2, life: 0.95);

    if (integrity <= 0) {
      if (score > bestScore) {
        bestScore = score;
        _storage.saveBestScore(bestScore);
      }
      phase = GamePhase.gameOver;
      sound.playGameOver();
      _addShockwave(0, 0, GameConstants.coreRadius, 1.4, 1.2,
          GameColors.crimsonAlert, 8.0);
      _spawnRadialBurst(0, 0, 56, GameColors.doomEmerald, minSpeed: 0.25, maxSpeed: 1.6);
      _spawnRadialBurst(0, 0, 36, GameColors.riftViolet, minSpeed: 0.2, maxSpeed: 1.3);
    } else {
      sound.playBreach();
    }
  }

  void _updateAmbientLightning(double dt) {
    _ambientLightningTimer -= dt;
    if (_ambientLightningTimer <= 0) {
      _ambientLightningTimer = math.max(0.45, 1.5 - wave * 0.08) + _rng.nextDouble() * 0.9;
      final a1 = _rng.nextDouble() * math.pi * 2;
      final a2 = a1 + (0.28 + _rng.nextDouble() * 0.38) * (_rng.nextBool() ? 1 : -1);
      final color = _rng.nextBool() ? GameColors.doomEmerald : GameColors.riftViolet;
      _spawnLightning(
        Offset(math.cos(a1) * 1.02, math.sin(a1) * 1.02),
        Offset(math.cos(a2) * 1.0, math.sin(a2) * 1.0),
        color,
        strokeWidth: 1.8,
        life: 0.26,
      );
    }
  }

  void _updateRiftCracks(double dt) {
    for (final crack in riftCracks) {
      final baseline = phase == GamePhase.playing
          ? (0.30 + math.min(wave, 8) * 0.045)
          : 0.26;
      crack.intensity += (baseline - crack.intensity) * math.min(1.0, dt * 1.8);
    }
  }

  void _boostNearestCrack(double angle, double strength) {
    RiftCrack? best;
    double bestDiff = double.infinity;
    for (final crack in riftCracks) {
      final d = _shortestAngleDiff(crack.angle, angle).abs();
      if (d < bestDiff) {
        bestDiff = d;
        best = crack;
      }
    }
    if (best != null) {
      best.intensity = math.max(best.intensity, strength);
    }
  }

  void _updateShake(double dt) {
    if (shakeIntensity > 0.0005) {
      shakeX = (_rng.nextDouble() * 2.0 - 1.0) * shakeIntensity;
      shakeY = (_rng.nextDouble() * 2.0 - 1.0) * shakeIntensity;
      shakeIntensity *= math.pow(0.015, dt).toDouble();
    } else {
      shakeIntensity = 0.0;
      shakeX = 0.0;
      shakeY = 0.0;
    }
  }

  void _updateParticlesAndEffects(double dt) {
    for (final p in particles) {
      p.life -= dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      final damping = math.pow(p.drag, dt * 60.0).toDouble();
      p.vx *= damping;
      p.vy *= damping;
    }
    particles.removeWhere((p) => p.life <= 0);

    for (final s in shockwaves) {
      s.life -= dt;
      final t = 1.0 - (s.life / s.maxLife).clamp(0.0, 1.0);
      final eased = 1.0 - math.pow(1.0 - t, 2.4).toDouble();
      s.radius = s.maxRadius * eased;
    }
    shockwaves.removeWhere((s) => s.life <= 0);

    for (final b in lightningBolts) {
      b.life -= dt;
    }
    lightningBolts.removeWhere((b) => b.life <= 0);

    for (final f in floatingTexts) {
      f.life -= dt;
      f.y += f.vy * dt;
    }
    floatingTexts.removeWhere((f) => f.life <= 0);
  }

  void _spawnRadialBurst(
    double x,
    double y,
    int count,
    Color color, {
    double minSpeed = 0.2,
    double maxSpeed = 0.9,
  }) {
    if (particles.length >= GameConstants.maxParticles) {
      particles.removeRange(0, math.min(count, particles.length));
    }
    for (int i = 0; i < count; i++) {
      final a = _rng.nextDouble() * math.pi * 2;
      final spd = minSpeed + _rng.nextDouble() * (maxSpeed - minSpeed);
      final life = 0.28 + _rng.nextDouble() * 0.42;
      particles.add(
        Particle(
          x: x,
          y: y,
          vx: math.cos(a) * spd,
          vy: math.sin(a) * spd,
          life: life,
          maxLife: life,
          size: 1.8 + _rng.nextDouble() * 3.4,
          color: color,
          drag: 0.91 + _rng.nextDouble() * 0.05,
          isSpark: i.isEven,
        ),
      );
    }
  }

  void _addShockwave(
    double x,
    double y,
    double startRadius,
    double maxRadius,
    double duration,
    Color color,
    double strokeWidth, {
    bool isPulseCannon = false,
  }) {
    shockwaves.add(
      Shockwave(
        x: x,
        y: y,
        radius: startRadius,
        maxRadius: maxRadius,
        life: duration,
        maxLife: duration,
        color: color,
        strokeWidth: strokeWidth,
        isPulseCannon: isPulseCannon,
      ),
    );
  }

  void _spawnLightning(
    Offset start,
    Offset end,
    Color color, {
    double strokeWidth = 2.0,
    double life = 0.24,
  }) {
    const segments = 7;
    final pts = <Offset>[start];
    final dir = end - start;
    final normal = Offset(-dir.dy, dir.dx);
    for (int i = 1; i < segments; i++) {
      final t = i / segments;
      final jitter = (_rng.nextDouble() - 0.5) * 0.16;
      pts.add(start + dir * t + normal * jitter);
    }
    pts.add(end);
    lightningBolts.add(
      LightningBolt(
        points: pts,
        life: life,
        maxLife: life,
        color: color,
        strokeWidth: strokeWidth,
      ),
    );
  }

  void _addFloatingText(
    double x,
    double y,
    String text,
    Color color, {
    double scale = 1.0,
    double life = 0.85,
  }) {
    floatingTexts.add(
      FloatingText(
        x: x,
        y: y,
        vy: -0.18,
        text: text,
        color: color,
        life: life,
        maxLife: life,
        scale: scale,
      ),
    );
  }

  static double _normalizeAngle(double a) {
    while (a > math.pi) {
      a -= math.pi * 2;
    }
    while (a < -math.pi) {
      a += math.pi * 2;
    }
    return a;
  }

  static double _shortestAngleDiff(double from, double to) {
    return _normalizeAngle(to - from);
  }
}
