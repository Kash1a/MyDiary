class StorageEstimate {
  const StorageEstimate({required this.usage, required this.quota});

  final int usage;
  final int quota;
}

abstract class BrowserStorage {
  Future<bool> persist();
  Future<bool> persisted();
  Future<StorageEstimate> estimate();
}
