import 'dart:js_interop';

import 'web_storage_service.dart';

@JS('navigator.storage')
external JSStorageManager? get _storageManager;

extension type JSStorageManager(JSObject _) implements JSObject {
  external JSPromise<JSBoolean> persist();
  external JSPromise<JSBoolean> persisted();
  external JSPromise<JSStorageEstimate> estimate();
}

extension type JSStorageEstimate(JSObject _) implements JSObject {
  @JS('usage')
  external JSNumber? get usage;
  @JS('quota')
  external JSNumber? get quota;
}

class _WebBrowserStorage implements BrowserStorage {
  @override
  Future<bool> persist() async {
    final manager = _storageManager;
    if (manager == null) return false;
    final result = await manager.persist().toDart;
    return result.toDart;
  }

  @override
  Future<bool> persisted() async {
    final manager = _storageManager;
    if (manager == null) return false;
    final result = await manager.persisted().toDart;
    return result.toDart;
  }

  @override
  Future<StorageEstimate> estimate() async {
    final manager = _storageManager;
    if (manager == null) {
      return const StorageEstimate(usage: 0, quota: 0);
    }
    final result = await manager.estimate().toDart;
    return StorageEstimate(
      usage: result.usage?.toDartDouble.toInt() ?? 0,
      quota: result.quota?.toDartDouble.toInt() ?? 0,
    );
  }
}

BrowserStorage createBrowserStorage() => _WebBrowserStorage();
