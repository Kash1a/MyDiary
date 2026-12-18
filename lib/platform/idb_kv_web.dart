import 'dart:async';
import 'dart:js_interop';

import 'idb_kv.dart';

@JS('indexedDB')
external JSObject? get _indexedDB;

extension type _IDBFactory(JSObject _) implements JSObject {
  external JSObject open(String name, int version);
}

extension type _IDBOpenDBRequest(JSObject _) implements JSObject {
  external set onsuccess(JSFunction? f);
  external set onerror(JSFunction? f);
  external set onupgradeneeded(JSFunction? f);
  external JSObject get result;
}

extension type _IDBDatabase(JSObject _) implements JSObject {
  external JSObject transaction(JSAny storeNames, String mode);
  external _IDBObjectStoreList get objectStoreNames;
  external JSObject createObjectStore(String name);
}

extension type _IDBObjectStoreList(JSObject _) implements JSObject {
  external bool contains(String name);
}

extension type _IDBTransaction(JSObject _) implements JSObject {
  external JSObject objectStore(String name);
}

extension type _IDBObjectStore(JSObject _) implements JSObject {
  external JSObject get(JSAny key);
  external JSObject put(JSAny value, JSAny key);
  external JSObject delete(JSAny key);
  external JSObject getAllKeys();
}

extension type _IDBRequest(JSObject _) implements JSObject {
  external set onsuccess(JSFunction? f);
  external set onerror(JSFunction? f);
  external JSAny? get result;
}

class _WebIdbKv implements IdbKv {
  static const _dbName = 'mydiary_kv';
  static const _store = 'kv';
  JSObject? _db;

  Future<JSObject> _open() async {
    if (_db != null) return _db!;
    final factory = _indexedDB;
    if (factory == null) {
      throw StateError('IndexedDB unavailable');
    }
    final completer = Completer<JSObject>();
    final req = _IDBOpenDBRequest(_IDBFactory(factory).open(_dbName, 1));
    req.onupgradeneeded = (JSAny _) {
      final db = _IDBDatabase(req.result);
      if (!db.objectStoreNames.contains(_store)) {
        db.createObjectStore(_store);
      }
    }.toJS;
    req.onsuccess = (JSAny _) {
      _db = req.result;
      completer.complete(_db!);
    }.toJS;
    req.onerror = (JSAny _) {
      completer.completeError(StateError('IndexedDB open failed'));
    }.toJS;
    return completer.future;
  }

  Future<JSObject> _storeTx(String mode) async {
    final db = _IDBDatabase(await _open());
    final tx = _IDBTransaction(db.transaction(_store.toJS, mode));
    return tx.objectStore(_store);
  }

  Future<JSAny?> _req(JSObject raw) {
    final completer = Completer<JSAny?>();
    final req = _IDBRequest(raw);
    req.onsuccess = (JSAny _) {
      completer.complete(req.result);
    }.toJS;
    req.onerror = (JSAny _) {
      completer.completeError(StateError('IndexedDB request failed'));
    }.toJS;
    return completer.future;
  }

  @override
  Future<String?> getString(String key) async {
    try {
      final store = _IDBObjectStore(await _storeTx('readonly'));
      final result = await _req(store.get(key.toJS));
      if (result == null) return null;
      return (result as JSString).toDart;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> setString(String key, String value) async {
    final store = _IDBObjectStore(await _storeTx('readwrite'));
    await _req(store.put(value.toJS, key.toJS));
  }

  @override
  Future<void> remove(String key) async {
    final store = _IDBObjectStore(await _storeTx('readwrite'));
    await _req(store.delete(key.toJS));
  }

  @override
  Future<List<String>> keys({String prefix = ''}) async {
    try {
      final store = _IDBObjectStore(await _storeTx('readonly'));
      final result = await _req(store.getAllKeys());
      if (result == null) return [];
      final list = (result as JSArray<JSString>).toDart;
      return [
        for (final item in list) item.toDart,
      ].where((k) => k.startsWith(prefix)).toList();
    } catch (_) {
      return [];
    }
  }
}

IdbKv createIdbKvImpl() => _WebIdbKv();
