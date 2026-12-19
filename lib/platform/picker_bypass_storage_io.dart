import 'package:shared_preferences/shared_preferences.dart';

const _key = 'pin_picker_bypass_until';

Future<String?> readPickerBypassUntilImpl() async {
  try {
    final prefs = await SharedPreferences.getInstance().timeout(
      const Duration(milliseconds: 250),
    );
    return prefs.getString(_key);
  } catch (_) {
    return null;
  }
}

Future<bool> writePickerBypassUntilImpl(String value) async {
  try {
    final prefs = await SharedPreferences.getInstance().timeout(
      const Duration(milliseconds: 250),
    );
    return await prefs.setString(_key, value);
  } catch (_) {
    return false;
  }
}

Future<void> clearPickerBypassUntilImpl() async {
  try {
    final prefs = await SharedPreferences.getInstance().timeout(
      const Duration(milliseconds: 250),
    );
    await prefs.remove(_key);
  } catch (_) {}
}
