import 'idb_kv_stub.dart' if (dart.library.js_interop) 'idb_kv_web.dart';

abstract class IdbKv {
  Future<String?> getString(String key);
  Future<void> setString(String key, String value);
  Future<void> remove(String key);
  Future<List<String>> keys({String prefix = ''});
}

IdbKv createIdbKv() => createIdbKvImpl();
