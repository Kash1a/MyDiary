import 'browser_storage.dart';

class _StubBrowserStorage implements BrowserStorage {
  @override
  Future<bool> persist() async => false;

  @override
  Future<bool> persisted() async => false;

  @override
  Future<StorageEstimate> estimate() async =>
      const StorageEstimate(usage: 0, quota: 0);
}

BrowserStorage createBrowserStorageImpl() => _StubBrowserStorage();
