import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'game_constants.dart';
import 'game_engine.dart';
import 'game_models.dart';

/// High-craft procedural renderer for INCURSION: Rift Defense.
class GamePainter extends CustomPainter {
  GamePainter({required this.engine}) : super(repaint: engine);

  final GameEngine engine;

  @override
  void paint(Canvas canvas, Size size) {
    final minDim = math.min(size.width, size.height);
    final arenaScale = minDim * 0.44;
    final center = Offset(
      size.width * 0.5 + engine.shakeX * arenaScale,
      size.height * 0.5 + engine.shakeY * arenaScale,
    );

    _drawBackground(canvas, size, center, arenaScale);
    _drawStars(canvas, size, center, arenaScale);

    canvas.save();
    canvas.translate(center.dx, center.dy);

    _drawArcaneRunes(canvas, arenaScale);
    _drawOuterRiftRing(canvas, arenaScale);
    _drawRiftCracks(canvas, arenaScale);
    _drawShockwaves(canvas, arenaScale);
    _drawWorldHeart(canvas, arenaScale);
    _drawShield(canvas, arenaScale);
    _drawThreats(canvas, arenaScale);
    _drawLightningBolts(canvas, arenaScale);
    _drawParticles(canvas, arenaScale);
    _drawFloatingTexts(canvas, arenaScale);

    canvas.restore();

    _drawScreenFlashes(canvas, size);
  }

  void _drawBackground(Canvas canvas, Size size, Offset center, double scale) {
    final fullRect = Offset.zero & size;
    final bgPaint = Paint()..color = GameColors.voidBlack;
    canvas.drawRect(fullRect, bgPaint);

    // Subtle breathing Doom Emerald vs Rift Violet incursion nebulae
    final breath = 0.5 + 0.5 * math.sin(engine.worldTime * 0.65);

    final emeraldCenter = Offset(
      center.dx - scale * 0.65 + math.sin(engine.worldTime * 0.28) * scale * 0.14,
      center.dy - scale * 0.45 + math.cos(engine.worldTime * 0.24) * scale * 0.12,
    );
    final emeraldPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          GameColors.doomEmerald.withValues(alpha: 0.11 + breath * 0.05),
          GameColors.emeraldDeep.withValues(alpha: 0.06),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: emeraldCenter, radius: scale * 1.45));
    canvas.drawRect(fullRect, emeraldPaint);

    final violetCenter = Offset(
      center.dx + scale * 0.72 + math.cos(engine.worldTime * 0.22) * scale * 0.16,
      center.dy + scale * 0.52 + math.sin(engine.worldTime * 0.27) * scale * 0.14,
    );
    final violetPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          GameColors.riftViolet.withValues(alpha: 0.10 + (1 - breath) * 0.05),
          GameColors.obsidian.withValues(alpha: 0.04),
          Colors.transparent,
        ],
        stops: const [0.0, 0.48, 1.0],
      ).createShader(Rect.fromCircle(center: violetCenter, radius: scale * 1.55));
    canvas.drawRect(fullRect, violetPaint);

    // Subtle dark-slate arena core gradient for depth
    final arenaBg = Paint()
      ..shader = RadialGradient(
        colors: [
          GameColors.deepSlate.withValues(alpha: 0.35),
          GameColors.obsidian.withValues(alpha: 0.18),
          Colors.transparent,
        ],
        stops: const [0.0, 0.65, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: scale * 1.15));
    canvas.drawCircle(center, scale * 1.15, arenaBg);
  }

  void _drawStars(Canvas canvas, Size size, Offset center, double scale) {
    final halfW = size.width * 0.5;
    final halfH = size.height * 0.5;
    final warp = engine.pulseCannonFlash * 16.0;

    for (final star in engine.stars) {
      final twinkle = 0.55 + 0.45 * math.sin(engine.worldTime * star.twinkleSpeed + star.phase);
      final sx = center.dx + star.x * halfW * 1.05;
      final sy = center.dy + star.y * halfH * 1.05;
      final alpha = (star.baseAlpha * twinkle).clamp(0.05, 0.9);
      final color = star.layer == 2
          ? GameColors.doomEmerald.withValues(alpha: alpha * 0.7)
          : (star.layer == 1
              ? GameColors.iceWhite.withValues(alpha: alpha)
              : GameColors.steelSilver.withValues(alpha: alpha));

      if (warp > 0.6) {
        final dir = Offset(sx - center.dx, sy - center.dy);
        final len = dir.distance;
        if (len > 1) {
          final norm = dir / len;
          canvas.drawLine(
            Offset(sx, sy),
            Offset(sx + norm.dx * warp * (star.layer + 1), sy + norm.dy * warp * (star.layer + 1)),
            Paint()
              ..color = color
              ..strokeWidth = star.size * 0.9
              ..strokeCap = StrokeCap.round,
          );
          continue;
        }
      }

      canvas.drawCircle(
        Offset(sx, sy),
        star.size,
        Paint()..color = color,
      );
    }
  }

  void _drawArcaneRunes(Canvas canvas, double scale) {
    final t = engine.worldTime;

    // Slow inner compass ring
    canvas.save();
    canvas.rotate(t * 0.14);
    final ringR = scale * 0.56;
    final faintPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = GameColors.doomEmerald.withValues(alpha: 0.14);
    canvas.drawCircle(Offset.zero, ringR, faintPaint);

    // Compass tick marks
    for (int i = 0; i < 24; i++) {
      final a = (i / 24) * math.pi * 2;
      final inner = i % 3 == 0 ? ringR - 10 : ringR - 5;
      canvas.drawLine(
        Offset(math.cos(a) * inner, math.sin(a) * inner),
        Offset(math.cos(a) * (ringR + 3), math.sin(a) * (ringR + 3)),
        Paint()
          ..color = (i % 6 == 0 ? GameColors.doomEmerald : GameColors.steelSilver)
              .withValues(alpha: i % 3 == 0 ? 0.25 : 0.10)
          ..strokeWidth = i % 6 == 0 ? 1.6 : 1.0,
      );
    }
    canvas.restore();

    // Counter-rotating geometric hex/sigil ring
    canvas.save();
    canvas.rotate(-t * 0.09);
    final sigilR = scale * 0.78;
    final path = Path();
    const sides = 6;
    for (int i = 0; i < sides; i++) {
      final a = (i / sides) * math.pi * 2;
      final pt = Offset(math.cos(a) * sigilR, math.sin(a) * sigilR);
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = GameColors.riftViolet.withValues(alpha: 0.09),
    );
    canvas.restore();

    // Subtle shield orbit track
    canvas.drawCircle(
      Offset.zero,
      scale * GameConstants.shieldRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = GameColors.steelSilver.withValues(alpha: 0.14),
    );
  }

  void _drawOuterRiftRing(Canvas canvas, double scale) {
    final outerR = scale * GameConstants.arenaRadius;
    final pulse = 0.5 + 0.5 * math.sin(engine.worldTime * 2.2);

    // Glow halo
    canvas.drawCircle(
      Offset.zero,
      outerR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7.0
        ..color = GameColors.doomEmerald.withValues(alpha: 0.08 + pulse * 0.05)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );

    // Crisp hairline border with emerald-violet sweep gradient
    final rect = Rect.fromCircle(center: Offset.zero, radius: outerR);
    canvas.drawCircle(
      Offset.zero,
      outerR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..shader = SweepGradient(
          transform: GradientRotation(engine.worldTime * 0.25),
          colors: const [
            GameColors.doomEmerald,
            Color(0x4400D4B4),
            GameColors.riftViolet,
            Color(0x44A855F7),
            GameColors.doomEmerald,
          ],
        ).createShader(rect),
    );

    // Segmented wave progress arc just outside the rift ring
    if (engine.phase == GamePhase.playing) {
      final waveRect = Rect.fromCircle(center: Offset.zero, radius: outerR + 8);
      canvas.drawArc(
        waveRect,
        -math.pi / 2,
        math.pi * 2 * engine.waveProgress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..color = GameColors.doomEmerald.withValues(alpha: 0.45),
      );
    }
  }

  void _drawRiftCracks(Canvas canvas, double scale) {
    for (final crack in engine.riftCracks) {
      final shimmer = 0.65 + 0.35 * math.sin(engine.worldTime * 3.4 + crack.pulsePhase);
      final alpha = (crack.intensity * shimmer).clamp(0.1, 1.0);
      final path = Path();
      for (int i = 0; i < crack.points.length; i++) {
        final p = crack.points[i] * scale;
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }

      // Outer glow
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = crack.color.withValues(alpha: alpha * 0.28)
          ..blendMode = BlendMode.plus,
      );

      // Sharp energy core
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Color.lerp(crack.color, GameColors.iceWhite, alpha * 0.5)!
              .withValues(alpha: alpha * 0.85),
      );
    }
  }

  void _drawWorldHeart(Canvas canvas, double scale) {
    final r = scale * GameConstants.coreRadius;
    final breathe = 1.0 + 0.045 * math.sin(engine.corePulsePhase);
    final isLowHp = engine.integrity <= 2 && engine.phase == GamePhase.playing;
    final baseColor = engine.coreFlash > 0.3
        ? Color.lerp(GameColors.doomEmerald, GameColors.crimsonAlert,
            engine.dangerVignette > 0.2 ? 0.85 : 0.0)!
        : (isLowHp ? GameColors.crimsonAlert : GameColors.doomEmerald);

    // Outer ambient bloom
    canvas.drawCircle(
      Offset.zero,
      r * (2.0 + engine.coreFlash * 0.9),
      Paint()
        ..shader = RadialGradient(
          colors: [
            baseColor.withValues(alpha: 0.34 + engine.coreFlash * 0.3),
            baseColor.withValues(alpha: 0.06),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * 2.4))
        ..blendMode = BlendMode.plus,
    );

    // Rotating forged metallic inner rings
    canvas.save();
    canvas.rotate(engine.worldTime * 0.9);
    for (int i = 0; i < 3; i++) {
      final start = (i / 3) * math.pi * 2;
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r * 1.18),
        start,
        1.15,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = GameColors.steelSilver.withValues(alpha: 0.65),
      );
    }
    canvas.restore();

    // Diegetic integrity arc segments around core
    final segCount = GameConstants.maxIntegrity;
    final gap = 0.14;
    final sweep = (math.pi * 2 - gap * segCount) / segCount;
    for (int i = 0; i < segCount; i++) {
      final active = i < engine.integrity;
      final start = -math.pi / 2 + i * (sweep + gap) + gap * 0.5;
      canvas.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r * 1.44),
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round
          ..color = active
              ? (isLowHp ? GameColors.crimsonAlert : GameColors.doomEmerald)
                  .withValues(alpha: 0.85)
              : GameColors.steelSilver.withValues(alpha: 0.16),
      );
    }

    // Main core orb gradient
    canvas.drawCircle(
      Offset.zero,
      r * breathe,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.25),
          colors: [
            GameColors.iceWhite,
            baseColor,
            GameColors.emeraldDeep,
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: r * breathe)),
    );

    // Inner bright diamond emblem
    canvas.save();
    canvas.rotate(-engine.worldTime * 0.6);
    final d = r * 0.44 * breathe;
    final diamond = Path()
      ..moveTo(0, -d)
      ..lineTo(d * 0.72, 0)
      ..lineTo(0, d)
      ..lineTo(-d * 0.72, 0)
      ..close();
    canvas.drawPath(
      diamond,
      Paint()..color = GameColors.iceWhite.withValues(alpha: 0.82),
    );
    canvas.restore();
  }

  void _drawShield(Canvas canvas, double scale) {
    final r = scale * GameConstants.shieldRadius;
    final arc = engine.shieldArc;
    final start = engine.shieldAngle - arc * 0.5;
    final rect = Rect.fromCircle(center: Offset.zero, radius: r);
    final thickness = scale * GameConstants.shieldThickness;

    final shieldColor = engine.parryFlash > 0.25
        ? GameColors.nexusWarm
        : (engine.isPulseReady ? GameColors.nexusGold : GameColors.doomEmerald);

    // Wide luminous aura
    canvas.drawArc(
      rect,
      start,
      arc,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness * (2.6 + engine.shieldFlash * 1.4)
        ..strokeCap = StrokeCap.round
        ..color = shieldColor.withValues(alpha: 0.18 + engine.shieldFlash * 0.28)
        ..blendMode = BlendMode.plus,
    );

    // Primary forged energy arc
    canvas.drawArc(
      rect,
      start,
      arc,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness * (1.0 + engine.shieldFlash * 0.28)
        ..strokeCap = StrokeCap.round
        ..color = shieldColor,
    );

    // Bright specular inner ridge
    canvas.drawArc(
      rect,
      start + 0.08,
      arc - 0.16,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness * 0.36
        ..strokeCap = StrokeCap.round
        ..color = GameColors.iceWhite.withValues(alpha: 0.88),
    );

    // Subtle parry sweet-spot chevron at center of shield
    final centerPt = Offset(
      math.cos(engine.shieldAngle) * (r + thickness * 0.72),
      math.sin(engine.shieldAngle) * (r + thickness * 0.72),
    );
    canvas.drawCircle(
      centerPt,
      3.0 + engine.parryFlash * 2.5,
      Paint()
        ..color = GameColors.iceWhite.withValues(alpha: 0.9)
        ..blendMode = BlendMode.plus,
    );
  }

  void _drawThreats(Canvas canvas, double scale) {
    for (final threat in engine.threats) {
      final pos = Offset(
        math.cos(threat.angle) * threat.distance * scale,
        math.sin(threat.angle) * threat.distance * scale,
      );
      final rad = threat.radius * scale;

      // Glowing trail
      if (threat.trail.length > 1) {
        for (int i = 1; i < threat.trail.length; i++) {
          final frac = i / threat.trail.length;
          final p0 = threat.trail[i - 1] * scale;
          final p1 = threat.trail[i] * scale;
          canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = (threat.deflected ? GameColors.doomEmerald : threat.color)
                  .withValues(alpha: frac * 0.45)
              ..strokeWidth = rad * 0.7 * frac
              ..strokeCap = StrokeCap.round
              ..blendMode = BlendMode.plus,
          );
        }
      }

      // Aura glow
      canvas.drawCircle(
        pos,
        rad * 1.9,
        Paint()
          ..color = threat.color.withValues(alpha: 0.25 + threat.flashTimer * 0.3)
          ..blendMode = BlendMode.plus,
      );

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(threat.spin + threat.angle);

      final fillColor = threat.flashTimer > 0.35
          ? GameColors.iceWhite
          : threat.color;

      switch (threat.type) {
        case ThreatType.shard:
          final p = Path()
            ..moveTo(rad * 1.35, 0)
            ..lineTo(-rad * 0.55, rad * 0.85)
            ..lineTo(-rad * 0.95, 0)
            ..lineTo(-rad * 0.55, -rad * 0.85)
            ..close();
          canvas.drawPath(p, Paint()..color = fillColor);
          canvas.drawPath(
            p,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.5
              ..color = GameColors.iceWhite.withValues(alpha: 0.85),
          );
          break;

        case ThreatType.plasma:
          final rect = Rect.fromCenter(
            center: Offset.zero,
            width: rad * 2.4,
            height: rad * 1.0,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(rect, Radius.circular(rad)),
            Paint()..color = fillColor,
          );
          canvas.drawCircle(
            Offset(rad * 0.4, 0),
            rad * 0.42,
            Paint()..color = GameColors.iceWhite,
          );
          break;

        case ThreatType.splitter:
          canvas.drawCircle(
            Offset.zero,
            rad * 0.92,
            Paint()..color = fillColor.withValues(alpha: 0.85),
          );
          canvas.drawCircle(
            Offset.zero,
            rad * 1.25,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.8
              ..color = GameColors.riftMagenta.withValues(alpha: 0.8),
          );
          canvas.drawCircle(
            Offset.zero,
            rad * 0.38,
            Paint()..color = GameColors.iceWhite,
          );
          break;

        case ThreatType.nexus:
          final d = Path()
            ..moveTo(0, -rad * 1.25)
            ..lineTo(rad * 0.95, 0)
            ..lineTo(0, rad * 1.25)
            ..lineTo(-rad * 0.95, 0)
            ..close();
          canvas.drawPath(d, Paint()..color = GameColors.nexusGold);
          canvas.drawPath(
            d,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.8
              ..color = GameColors.nexusWarm,
          );
          canvas.drawCircle(
            Offset.zero,
            rad * 0.32,
            Paint()..color = GameColors.iceWhite,
          );
          break;

        case ThreatType.titan:
          final hex = Path();
          for (int i = 0; i < 6; i++) {
            final a = (i / 6) * math.pi * 2;
            final pt = Offset(math.cos(a) * rad * 1.15, math.sin(a) * rad * 1.15);
            if (i == 0) {
              hex.moveTo(pt.dx, pt.dy);
            } else {
              hex.lineTo(pt.dx, pt.dy);
            }
          }
          hex.close();
          canvas.drawPath(hex, Paint()..color = GameColors.emeraldDeep);
          canvas.drawPath(
            hex,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.6
              ..color = fillColor,
          );
          canvas.drawCircle(
            Offset.zero,
            rad * 0.44,
            Paint()..color = GameColors.doomEmerald,
          );
          break;
      }

      canvas.restore();
    }
  }

  void _drawShockwaves(Canvas canvas, double scale) {
    for (final s in engine.shockwaves) {
      final center = Offset(s.x * scale, s.y * scale);
      final alpha = s.opacity;
      canvas.drawCircle(
        center,
        s.radius * scale,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s.strokeWidth * (0.45 + alpha * 0.85)
          ..color = s.color.withValues(alpha: alpha * (s.isPulseCannon ? 0.92 : 0.72))
          ..blendMode = BlendMode.plus,
      );
    }
  }

  void _drawLightningBolts(Canvas canvas, double scale) {
    for (final bolt in engine.lightningBolts) {
      if (bolt.points.length < 2) continue;
      final path = Path()
        ..moveTo(bolt.points.first.dx * scale, bolt.points.first.dy * scale);
      for (int i = 1; i < bolt.points.length; i++) {
        path.lineTo(bolt.points[i].dx * scale, bolt.points[i].dy * scale);
      }

      final alpha = bolt.opacity;
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = bolt.strokeWidth * 2.5
          ..strokeCap = StrokeCap.round
          ..color = bolt.color.withValues(alpha: alpha * 0.35)
          ..blendMode = BlendMode.plus,
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = bolt.strokeWidth * 0.85
          ..strokeCap = StrokeCap.round
          ..color = GameColors.iceWhite.withValues(alpha: alpha * 0.92)
          ..blendMode = BlendMode.plus,
      );
    }
  }

  void _drawParticles(Canvas canvas, double scale) {
    for (final p in engine.particles) {
      final pos = Offset(p.x * scale, p.y * scale);
      final alpha = p.opacity;
      final paint = Paint()
        ..color = p.color.withValues(alpha: alpha)
        ..blendMode = BlendMode.plus;

      if (p.isSpark) {
        final tail = Offset(
          pos.dx - p.vx * scale * 0.032,
          pos.dy - p.vy * scale * 0.032,
        );
        canvas.drawLine(
          pos,
          tail,
          paint
            ..strokeWidth = p.size * 0.72
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.drawCircle(pos, p.size * (0.4 + alpha * 0.6), paint);
      }
    }
  }

  void _drawFloatingTexts(Canvas canvas, double scale) {
    for (final f in engine.floatingTexts) {
      final painter = TextPainter(
        text: TextSpan(
          text: f.text,
          style: TextStyle(
            color: f.color.withValues(alpha: f.opacity),
            fontSize: 13.5 * f.scale,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
            shadows: [
              Shadow(
                color: f.color.withValues(alpha: f.opacity * 0.75),
                blurRadius: 10,
              ),
            ],
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      painter.paint(
        canvas,
        Offset(
          f.x * scale - painter.width * 0.5,
          f.y * scale - painter.height * 0.5,
        ),
      );
    }
  }

  void _drawScreenFlashes(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;

    if (engine.pulseCannonFlash > 0.01) {
      canvas.drawRect(
        fullRect,
        Paint()
          ..color = GameColors.doomEmerald
              .withValues(alpha: engine.pulseCannonFlash * 0.22)
          ..blendMode = BlendMode.plus,
      );
    }

    if (engine.dangerVignette > 0.01) {
      canvas.drawRect(
        fullRect,
        Paint()
          ..shader = RadialGradient(
            radius: 0.9,
            colors: [
              Colors.transparent,
              GameColors.crimsonAlert.withValues(alpha: engine.dangerVignette * 0.42),
            ],
          ).createShader(fullRect),
      );
    }
  }

  @override
  bool shouldRepaint(covariant GamePainter oldDelegate) => false;
}
