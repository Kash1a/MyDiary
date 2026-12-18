import 'package:shared_preferences/shared_preferences.dart';

import 'idb_kv.dart';

/// VM/Android: prefs-backed KV so tests keep working; not used for Android diaries.
class _PrefsIdbKv implements IdbKv {
  SharedPreferences? _prefs;

  Future<SharedPreferences> _p() async =>
      _prefs ??= await SharedPreferences.getInstance();

  @override
  Future<String?> getString(String key) async => (await _p()).getString(key);

  @override
  Future<void> setString(String key, String value) async {
    await (await _p()).setString(key, value);
  }

  @override
  Future<void> remove(String key) async {
    await (await _p()).remove(key);
  }

  @override
  Future<List<String>> keys({String prefix = ''}) async {
    return (await _p()).getKeys().where((k) => k.startsWith(prefix)).toList();
  }
}

IdbKv createIdbKvImpl() => _PrefsIdbKv();
