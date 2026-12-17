import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/services/web_storage_service.dart';

class FakeBrowserStorage implements BrowserStorage {
  FakeBrowserStorage({
    this.persistResult = true,
    this.persistedResult = false,
    this.usage = 1024,
    this.quota = 50 * 1024 * 1024,
    this.throwOnPersist = false,
    this.throwOnEstimate = false,
    this.throwOnPersisted = false,
  });

  bool persistResult;
  bool persistedResult;
  int usage;
  int quota;
  bool throwOnPersist;
  bool throwOnEstimate;
  bool throwOnPersisted;
  int persistCalls = 0;

  @override
  Future<bool> persist() async {
    persistCalls++;
    if (throwOnPersist) throw StateError('denied');
    persistedResult = persistResult;
    return persistResult;
  }

  @override
  Future<bool> persisted() async {
    if (throwOnPersisted) throw StateError('unsupported');
    return persistedResult;
  }

  @override
  Future<StorageEstimate> estimate() async {
    if (throwOnEstimate) throw StateError('unsupported');
    return StorageEstimate(usage: usage, quota: quota);
  }
}

void main() {
  test('requestPersistence records granted when persist() is true', () async {
    final fake = FakeBrowserStorage(persistResult: true);
    final svc = WebStorageService(storage: fake);
    await svc.requestPersistence();
    expect(svc.lastPersistGranted, isTrue);
    expect(await svc.isPersisted(), isTrue);
    expect(fake.persistCalls, 1);
  });

  test('requestPersistence records denied when persist() is false', () async {
    final fake = FakeBrowserStorage(persistResult: false);
    final svc = WebStorageService(storage: fake);
    await svc.requestPersistence();
    expect(svc.lastPersistGranted, isFalse);
    expect(await svc.isPersisted(), isFalse);
  });

  test('requestPersistence treats thrown persist as denied', () async {
    final fake = FakeBrowserStorage(throwOnPersist: true);
    final svc = WebStorageService(storage: fake);
    await svc.requestPersistence();
    expect(svc.lastPersistGranted, isFalse);
  });

  test('estimateQuota stores usage and quota', () async {
    final fake = FakeBrowserStorage(usage: 2048, quota: 4096);
    final svc = WebStorageService(storage: fake);
    await svc.estimateQuota();
    expect(svc.lastEstimate?.usage, 2048);
    expect(svc.lastEstimate?.quota, 4096);
  });

  test('estimateQuota treats thrown estimate as empty', () async {
    final fake = FakeBrowserStorage(throwOnEstimate: true);
    final svc = WebStorageService(storage: fake);
    await svc.estimateQuota();
    expect(svc.lastEstimate?.usage, 0);
    expect(svc.lastEstimate?.quota, 0);
  });

  test('isPersisted treats thrown persisted() as false', () async {
    final fake = FakeBrowserStorage(throwOnPersisted: true);
    final svc = WebStorageService(storage: fake);
    expect(await svc.isPersisted(), isFalse);
  });

  test('web/ contains sqlite3.wasm and drift_worker.js for IndexedDB', () {
    expect(File('web/sqlite3.wasm').existsSync(), isTrue);
    expect(File('web/drift_worker.js').existsSync(), isTrue);
  });
}
