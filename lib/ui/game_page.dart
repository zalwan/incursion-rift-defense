import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../game/game_constants.dart';
import '../game/game_engine.dart';
import '../game/game_models.dart';
import '../game/game_painter.dart';

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage>
    with SingleTickerProviderStateMixin {
  late final GameEngine _engine;
  late final Ticker _ticker;
  final FocusNode _focusNode = FocusNode();

  Duration _lastElapsed = Duration.zero;
  bool _leftHeld = false;
  bool _rightHeld = false;

  @override
  void initState() {
    super.initState();
    _engine = GameEngine();
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    if (_lastElapsed == Duration.zero) {
      _lastElapsed = elapsed;
      return;
    }
    final dt = (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;
    _engine.update(dt);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _focusNode.dispose();
    _engine.dispose();
    super.dispose();
  }

  void _updateKeyboardDirection() {
    final dir = (_rightHeld ? 1 : 0) - (_leftHeld ? 1 : 0);
    _engine.setKeyboardDirection(dir);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    final isDown = event is KeyDownEvent;
    final isUp = event is KeyUpEvent;

    if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.keyA) {
      if (isDown) _leftHeld = true;
      if (isUp) _leftHeld = false;
      _updateKeyboardDirection();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight || key == LogicalKeyboardKey.keyD) {
      if (isDown) _rightHeld = true;
      if (isUp) _rightHeld = false;
      _updateKeyboardDirection();
      return KeyEventResult.handled;
    }
    if (isDown && key == LogicalKeyboardKey.space) {
      if (_engine.phase == GamePhase.menu || _engine.phase == GamePhase.gameOver) {
        _engine.startGame();
      } else {
        _engine.triggerPulseCannon();
      }
      return KeyEventResult.handled;
    }
    if (isDown &&
        (key == LogicalKeyboardKey.keyP || key == LogicalKeyboardKey.escape)) {
      _engine.togglePause();
      return KeyEventResult.handled;
    }
    if (isDown &&
        key == LogicalKeyboardKey.keyR &&
        _engine.phase == GamePhase.gameOver) {
      _engine.startGame();
      return KeyEventResult.handled;
    }
    if (isDown && key == LogicalKeyboardKey.keyM) {
      _engine.toggleMute();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _updateAim(Offset localPosition, Size size) {
    if (_engine.phase != GamePhase.playing) return;
    final center = Offset(size.width * 0.5, size.height * 0.5);
    _engine.setShieldTargetFromOffset(localPosition - center);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GameColors.voidBlack,
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            return MouseRegion(
              onHover: (event) => _updateAim(event.localPosition, size),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanDown: (details) {
                  _focusNode.requestFocus();
                  _updateAim(details.localPosition, size);
                },
                onPanUpdate: (details) =>
                    _updateAim(details.localPosition, size),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: GamePainter(engine: _engine),
                        size: Size.infinite,
                      ),
                    ),
                    AnimatedBuilder(
                      animation: _engine,
                      builder: (context, _) {
                        return Stack(
                          fit: StackFit.expand,
                          children: [
                            if (_engine.phase == GamePhase.playing ||
                                _engine.phase == GamePhase.paused)
                              _HudOverlay(engine: _engine),
                            if (_engine.phase == GamePhase.menu)
                              _MenuOverlay(engine: _engine),
                            if (_engine.phase == GamePhase.paused)
                              _PauseOverlay(engine: _engine),
                            if (_engine.phase == GamePhase.gameOver)
                              _GameOverOverlay(engine: _engine),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _HudOverlay extends StatelessWidget {
  const _HudOverlay({required this.engine});

  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Score & Combo
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SCORE',
                      style: TextStyle(
                        color: GameColors.steelSilver.withValues(alpha: 0.72),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${engine.score}',
                      style: const TextStyle(
                        color: GameColors.iceWhite,
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                        height: 1.0,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (engine.combo >= 2) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: GameColors.doomEmerald.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: GameColors.doomEmerald.withValues(alpha: 0.55),
                          ),
                        ),
                        child: Text(
                          '${engine.combo}× COMBO',
                          style: const TextStyle(
                            color: GameColors.doomEmerald,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const Spacer(),
                // Wave pill
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: GameColors.obsidian.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: GameColors.riftViolet.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: GameColors.riftViolet,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'WAVE ${engine.wave}',
                        style: const TextStyle(
                          color: GameColors.iceWhite,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                // Integrity + Pause button
                Row(
                  children: [
                    Row(
                      children: List.generate(GameConstants.maxIntegrity, (i) {
                        final active = i < engine.integrity;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          margin: const EdgeInsets.only(right: 4),
                          width: 10,
                          height: 18,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(3),
                            color: active
                                ? (engine.integrity <= 2
                                    ? GameColors.crimsonAlert
                                    : GameColors.doomEmerald)
                                : GameColors.steelSilver.withValues(alpha: 0.16),
                            boxShadow: active
                                ? [
                                    BoxShadow(
                                      color: (engine.integrity <= 2
                                              ? GameColors.crimsonAlert
                                              : GameColors.doomEmerald)
                                          .withValues(alpha: 0.55),
                                      blurRadius: 8,
                                    ),
                                  ]
                                : null,
                          ),
                        );
                      }),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      tooltip: engine.sound.enabled ? 'Mute (M)' : 'Unmute (M)',
                      onPressed: engine.toggleMute,
                      style: IconButton.styleFrom(
                        backgroundColor: GameColors.obsidian.withValues(alpha: 0.65),
                        side: BorderSide(
                          color: GameColors.steelSilver.withValues(alpha: 0.25),
                        ),
                      ),
                      icon: Icon(
                        engine.sound.enabled
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        color: engine.sound.enabled
                            ? GameColors.doomEmerald
                            : GameColors.steelSilver,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: 'Pause (P)',
                      onPressed: engine.togglePause,
                      style: IconButton.styleFrom(
                        backgroundColor: GameColors.obsidian.withValues(alpha: 0.65),
                        side: BorderSide(
                          color: GameColors.steelSilver.withValues(alpha: 0.25),
                        ),
                      ),
                      icon: Icon(
                        engine.phase == GamePhase.paused
                            ? Icons.play_arrow_rounded
                            : Icons.pause_rounded,
                        color: GameColors.iceWhite,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const Spacer(),
            // Bottom Pulse Cannon Gauge / Button
            _PulseEnergyBar(engine: engine),
          ],
        ),
      ),
    );
  }
}

class _PulseEnergyBar extends StatelessWidget {
  const _PulseEnergyBar({required this.engine});

  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    final ready = engine.isPulseReady;
    final fraction = (engine.pulseEnergy / GameConstants.maxPulseEnergy).clamp(0.0, 1.0);

    return GestureDetector(
      onTap: ready ? engine.triggerPulseCannon : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 248,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: ready
              ? GameColors.doomEmerald.withValues(alpha: 0.18)
              : GameColors.obsidian.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(
            color: ready
                ? GameColors.doomEmerald
                : GameColors.steelSilver.withValues(alpha: 0.28),
            width: ready ? 1.6 : 1.0,
          ),
          boxShadow: ready
              ? [
                  BoxShadow(
                    color: GameColors.doomEmerald.withValues(alpha: 0.42),
                    blurRadius: 18,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  ready ? 'PULSE READY [SPACE]' : 'PULSE CANNON',
                  style: TextStyle(
                    color: ready ? GameColors.doomEmerald : GameColors.steelSilver,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
                Text(
                  '${(fraction * 100).round()}%',
                  style: TextStyle(
                    color: ready ? GameColors.nexusWarm : GameColors.iceWhite,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 6,
                backgroundColor: GameColors.steelSilver.withValues(alpha: 0.16),
                valueColor: AlwaysStoppedAnimation<Color>(
                  ready ? GameColors.nexusGold : GameColors.doomEmerald,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuOverlay extends StatelessWidget {
  const _MenuOverlay({required this.engine});

  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: GameColors.doomEmerald.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: GameColors.doomEmerald.withValues(alpha: 0.4),
                ),
              ),
              child: const Text(
                'MULTIVERSE ARCADE',
                style: TextStyle(
                  color: GameColors.doomEmerald,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 3.0,
                ),
              ),
            ),
            const SizedBox(height: 16),
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [
                  GameColors.iceWhite,
                  GameColors.doomEmerald,
                  GameColors.arcaneTeal,
                ],
              ).createShader(bounds),
              child: const Text(
                'INCURSION',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 52,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 6.5,
                  height: 1.0,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'RIFT DEFENSE',
              style: TextStyle(
                color: GameColors.riftViolet.withValues(alpha: 0.92),
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 8.5,
              ),
            ),
            const SizedBox(height: 44),
            _PrimaryGlowButton(
              label: 'PLAY',
              icon: Icons.play_arrow_rounded,
              onPressed: engine.startGame,
            ),
            if (engine.bestScore > 0) ...[
              const SizedBox(height: 18),
              Text(
                'BEST SCORE  ${engine.bestScore}',
                style: TextStyle(
                  color: GameColors.nexusGold.withValues(alpha: 0.9),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2.0,
                ),
              ),
            ],
            const SizedBox(height: 28),
            Text(
              'MOVE / DRAG OR ← → TO AIM SHIELD  •  SPACE / TAP BAR FOR PULSE',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: GameColors.steelSilver.withValues(alpha: 0.7),
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({required this.engine});

  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: GameColors.voidBlack.withValues(alpha: 0.62),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 30),
          decoration: BoxDecoration(
            color: GameColors.obsidian.withValues(alpha: 0.92),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: GameColors.doomEmerald.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'PAUSED',
                style: TextStyle(
                  color: GameColors.iceWhite,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 4.5,
                ),
              ),
              const SizedBox(height: 24),
              _PrimaryGlowButton(
                label: 'RESUME',
                icon: Icons.play_arrow_rounded,
                onPressed: engine.togglePause,
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: engine.returnToMenu,
                child: const Text(
                  'EXIT TO MENU',
                  style: TextStyle(
                    color: GameColors.steelSilver,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GameOverOverlay extends StatelessWidget {
  const _GameOverOverlay({required this.engine});

  final GameEngine engine;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: GameColors.voidBlack.withValues(alpha: 0.72),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          margin: const EdgeInsets.all(24),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 30),
          decoration: BoxDecoration(
            color: GameColors.obsidian.withValues(alpha: 0.94),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: GameColors.crimsonAlert.withValues(alpha: 0.45),
            ),
            boxShadow: [
              BoxShadow(
                color: GameColors.crimsonAlert.withValues(alpha: 0.16),
                blurRadius: 32,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'REALITY BREACHED',
                style: TextStyle(
                  color: GameColors.crimsonAlert,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3.2,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                '${engine.score}',
                style: const TextStyle(
                  color: GameColors.iceWhite,
                  fontSize: 48,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'BEST  ${engine.bestScore}',
                style: TextStyle(
                  color: GameColors.nexusGold.withValues(alpha: 0.9),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.8,
                ),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _StatPill(label: 'WAVE', value: '${engine.wave}'),
                  _StatPill(label: 'DEFLECTS', value: '${engine.deflectCount}'),
                  _StatPill(label: 'MAX COMBO', value: '${engine.maxCombo}×'),
                ],
              ),
              const SizedBox(height: 26),
              _PrimaryGlowButton(
                label: 'DEPLOY AGAIN',
                icon: Icons.refresh_rounded,
                onPressed: engine.startGame,
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: engine.returnToMenu,
                child: const Text(
                  'MAIN MENU',
                  style: TextStyle(
                    color: GameColors.steelSilver,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: GameColors.doomEmerald,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: GameColors.steelSilver.withValues(alpha: 0.72),
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }
}

class _PrimaryGlowButton extends StatelessWidget {
  const _PrimaryGlowButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: GameColors.doomEmerald.withValues(alpha: 0.36),
            blurRadius: 22,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 22),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: GameColors.doomEmerald,
          foregroundColor: GameColors.voidBlack,
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            letterSpacing: 2.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
          ),
          elevation: 0,
        ),
      ),
    );
  }
}
