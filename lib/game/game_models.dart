import 'dart:ui';

enum GamePhase {
  menu,
  playing,
  paused,
  gameOver,
}

enum ThreatType {
  /// Crystalline dimension shard — steady speed, standard deflect.
  shard,

  /// High-velocity emerald-violet plasma streak.
  plasma,

  /// Heavy violet core that splits into two shards unless perfectly parried.
  splitter,

  /// Golden Nexus energy orb — restores energy & integrity if intercepted!
  nexus,

  /// Armored Doom-forged juggernaut that takes two hits or a perfect parry.
  titan,
}

class Threat {
  Threat({
    required this.id,
    required this.type,
    required this.angle,
    required this.distance,
    required this.speed,
    required this.radius,
    required this.hp,
    required this.color,
    this.angularDrift = 0.0,
    this.spin = 0.0,
    this.spinSpeed = 0.0,
    this.deflected = false,
    this.deflectVelocity = 0.0,
    this.flashTimer = 0.0,
    this.trail = const [],
  });

  final int id;
  final ThreatType type;
  double angle;
  double distance;
  double speed;
  final double radius;
  int hp;
  final Color color;
  double angularDrift;
  double spin;
  final double spinSpeed;
  bool deflected;
  double deflectVelocity;
  double flashTimer;
  List<Offset> trail;
}

class Particle {
  Particle({
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.life,
    required this.maxLife,
    required this.size,
    required this.color,
    this.drag = 0.92,
    this.isSpark = false,
  });

  double x;
  double y;
  double vx;
  double vy;
  double life;
  final double maxLife;
  final double size;
  final Color color;
  final double drag;
  final bool isSpark;

  double get progress => 1.0 - (life / maxLife).clamp(0.0, 1.0);
  double get opacity => (life / maxLife).clamp(0.0, 1.0);
}

class Shockwave {
  Shockwave({
    required this.x,
    required this.y,
    required this.radius,
    required this.maxRadius,
    required this.life,
    required this.maxLife,
    required this.color,
    required this.strokeWidth,
    this.isPulseCannon = false,
  });

  final double x;
  final double y;
  double radius;
  final double maxRadius;
  double life;
  final double maxLife;
  final Color color;
  final double strokeWidth;
  final bool isPulseCannon;

  double get opacity => (life / maxLife).clamp(0.0, 1.0);
}

class LightningBolt {
  LightningBolt({
    required this.points,
    required this.life,
    required this.maxLife,
    required this.color,
    this.strokeWidth = 2.2,
  });

  final List<Offset> points;
  double life;
  final double maxLife;
  final Color color;
  final double strokeWidth;

  double get opacity => (life / maxLife).clamp(0.0, 1.0);
}

class RiftCrack {
  RiftCrack({
    required this.angle,
    required this.points,
    required this.pulsePhase,
    required this.color,
    this.intensity = 0.45,
  });

  final double angle;
  final List<Offset> points;
  final double pulsePhase;
  final Color color;
  double intensity;
}

class FloatingText {
  FloatingText({
    required this.x,
    required this.y,
    required this.vy,
    required this.text,
    required this.color,
    required this.life,
    required this.maxLife,
    this.scale = 1.0,
  });

  double x;
  double y;
  final double vy;
  final String text;
  final Color color;
  double life;
  final double maxLife;
  final double scale;

  double get opacity => (life / maxLife).clamp(0.0, 1.0);
}

class Star {
  Star({
    required this.x,
    required this.y,
    required this.size,
    required this.baseAlpha,
    required this.twinkleSpeed,
    required this.phase,
    required this.layer,
  });

  double x;
  double y;
  final double size;
  final double baseAlpha;
  final double twinkleSpeed;
  final double phase;
  final int layer;
}
