import 'dart:js_interop';

@JS('localStorage.getItem')
external JSString? _localStorageGet(String key);

@JS('localStorage.setItem')
external void _localStorageSet(String key, String value);

int readInt(String key) {
  try {
    final raw = _localStorageGet(key)?.toDart;
    return int.tryParse(raw ?? '') ?? 0;
  } catch (_) {
    return 0;
  }
}

void writeInt(String key, int value) {
  try {
    _localStorageSet(key, value.toString());
  } catch (_) {
    // Gracefully ignore if storage is disabled in private mode.
  }
}
