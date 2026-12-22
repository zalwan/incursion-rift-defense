import 'score_storage_stub.dart'
    if (dart.library.js_interop) 'score_storage_web.dart' as impl;

/// Lightweight, zero-dependency best-score persistence.
///
/// Uses `localStorage` on Web and safely falls back to in-memory storage on
/// non-web platforms so the repository requires no native plugin setup.
class ScoreStorage {
  static const String _key = 'incursion_best_score_v1';

  int loadBestScore() => impl.readInt(_key);

  void saveBestScore(int value) {
    if (value <= 0) return;
    impl.writeInt(_key, value);
  }
}
