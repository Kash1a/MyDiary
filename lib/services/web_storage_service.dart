import 'web_storage_impl.dart'
    if (dart.library.js_interop) 'web_storage_impl_web.dart';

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
