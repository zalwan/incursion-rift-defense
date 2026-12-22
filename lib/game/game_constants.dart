import 'package:flutter/material.dart';

/// Color palette and gameplay constants for INCURSION: Rift Defense.
abstract final class GameColors {
  static const Color voidBlack = Color(0xFF03060A);
  static const Color obsidian = Color(0xFF070C14);
  static const Color deepSlate = Color(0xFF0E1726);

  // Signature Doomsday / Incursion palette
  static const Color doomEmerald = Color(0xFF18F296);
  static const Color arcaneTeal = Color(0xFF00D4B4);
  static const Color emeraldDeep = Color(0xFF064E3B);

  static const Color riftViolet = Color(0xFFA855F7);
  static const Color riftMagenta = Color(0xFFE879F9);
  static const Color crimsonAlert = Color(0xFFFF3B6B);

  static const Color nexusGold = Color(0xFFFBBF24);
  static const Color nexusWarm = Color(0xFFFFF3C4);

  static const Color steelSilver = Color(0xFF94A3B8);
  static const Color iceWhite = Color(0xFFF1F5F9);
}

abstract final class GameConstants {
  // Normalized arena coordinates (center = 0,0; outer rift radius = 1.0)
  // Rendered with a uniform scale factor derived from viewport min side.
  static const double arenaRadius = 1.0;
  static const double coreRadius = 0.13;
  static const double shieldRadius = 0.28;
  static const double shieldThickness = 0.032;

  // Base shield arc width in radians (~68 degrees)
  static const double baseShieldArc = 1.18;
  static const double keyboardTurnSpeed = 4.6; // rad/s

  // Health & energy
  static const int maxIntegrity = 5;
  static const double maxPulseEnergy = 100.0;

  // Parry detection window (when player snapped shield quickly before impact)
  static const double parryAngularVelocityThreshold = 2.1;
  static const double parryCenterBonusRad = 0.24;

  // Wave progression
  static const double baseWaveDuration = 22.0;

  // Simulation limits
  static const double maxDt = 0.05;
  static const int maxParticles = 320;
  static const int starCount = 130;
}
