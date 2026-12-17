import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/services/draft_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('save get clear draft per topic', () async {
    SharedPreferences.setMockInitialValues({});
    final d = DraftService();
    await d.init();
    await d.saveDraft('t1', '{"title":"a"}');
    expect(await d.getDraft('t1'), '{"title":"a"}');
    await d.clearDraft('t1');
    expect(await d.getDraft('t1'), isNull);
  });
}
