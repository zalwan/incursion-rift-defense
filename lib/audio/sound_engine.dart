import 'package:flutter/services.dart';

import 'sound_engine_stub.dart'
    if (dart.library.js_interop) 'sound_engine_web.dart' as impl;

/// Cross-platform synthesized sound & haptic feedback controller.
///
/// On Web, delegates to the zero-asset Web Audio API synthesizer defined in
/// `web/index.html`. On mobile/desktop, triggers tactile Flutter haptics.
class SoundEngine {
  SoundEngine({this.enabled = true});

  bool enabled;

  void toggleMute() {
    enabled = !enabled;
    if (enabled) {
      HapticFeedback.selectionClick();
      impl.playSound('ui');
    }
  }

  void playStart() {
    if (!enabled) return;
    HapticFeedback.mediumImpact();
    impl.playSound('start');
  }

  void playDeflect() {
    if (!enabled) return;
    HapticFeedback.lightImpact();
    impl.playSound('deflect');
  }

  void playPerfectParry() {
    if (!enabled) return;
    HapticFeedback.mediumImpact();
    impl.playSound('parry');
  }

  void playChain() {
    if (!enabled) return;
    HapticFeedback.selectionClick();
    impl.playSound('chain');
  }

  void playNexus() {
    if (!enabled) return;
    HapticFeedback.mediumImpact();
    impl.playSound('nexus');
  }

  void playPulseCannon() {
    if (!enabled) return;
    HapticFeedback.heavyImpact();
    impl.playSound('pulse');
  }

  void playBreach() {
    if (!enabled) return;
    HapticFeedback.heavyImpact();
    impl.playSound('breach');
  }

  void playWaveUp() {
    if (!enabled) return;
    impl.playSound('wave');
  }

  void playGameOver() {
    if (!enabled) return;
    HapticFeedback.heavyImpact();
    impl.playSound('gameover');
  }
}
