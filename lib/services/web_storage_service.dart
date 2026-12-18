import '../platform/browser_storage_factory.dart';

export '../platform/browser_storage.dart';

/// Requests persistent storage on web (`navigator.storage.persist()`).
class WebStorageService {
  WebStorageService({BrowserStorage? storage})
    : _storage = storage ?? createBrowserStorage();

  final BrowserStorage _storage;

  bool? lastPersistGranted;
  StorageEstimate? lastEstimate;

  Future<void> requestPersistence() async {
    try {
      lastPersistGranted = await _storage.persist();
    } catch (_) {
      lastPersistGranted = false;
    }
  }

  Future<bool> isPersisted() async {
    try {
      return await _storage.persisted();
    } catch (_) {
      return false;
    }
  }

  Future<void> estimateQuota() async {
    try {
      lastEstimate = await _storage.estimate();
    } catch (_) {
      lastEstimate = const StorageEstimate(usage: 0, quota: 0);
    }
  }
}
