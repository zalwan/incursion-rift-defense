import 'dart:js_interop';

@JS('incursionPlaySound')
external void _jsPlaySound(String id);

void playSound(String id) {
  try {
    _jsPlaySound(id);
  } catch (_) {
    // Gracefully ignore if Web Audio is blocked before first gesture.
  }
}
