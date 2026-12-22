final Map<String, int> _memoryStore = {};

int readInt(String key) => _memoryStore[key] ?? 0;

void writeInt(String key, int value) {
  _memoryStore[key] = value;
}
