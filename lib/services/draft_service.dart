import 'package:shared_preferences/shared_preferences.dart';

/// Draft auto-save service per topic. Writes to SharedPreferences.
class DraftService {
  static const _keyPrefix = 'draft_';

  Future<void> init() async {
    final sp = await SharedPreferences.getInstance();
    // Ensure key namespace exists
    await sp.reload();
  }

  Future<void> saveDraft(String topicId, String json) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setString('$_keyPrefix$topicId', json);
  }

  Future<String?> getDraft(String topicId) async {
    final sp = await SharedPreferences.getInstance();
    return sp.getString('$_keyPrefix$topicId');
  }

  Future<void> clearDraft(String topicId) async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove('$_keyPrefix$topicId');
  }
}
