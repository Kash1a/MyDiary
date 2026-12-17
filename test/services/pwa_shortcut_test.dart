import 'package:flutter_test/flutter_test.dart';
import 'package:my_diary/services/pwa_shortcut.dart';

void main() {
  test('recognizes shortcuts under a subpath', () {
    expect(
      pwaShortcut(Uri.parse('https://example.com/MyDiary/?shortcut=new')),
      PwaShortcut.newEntry,
    );
    expect(
      pwaShortcut(Uri.parse('https://example.com/MyDiary/?shortcut=search')),
      PwaShortcut.search,
    );
    expect(
      pwaShortcut(Uri.parse('https://example.com/MyDiary/?shortcut=other')),
      isNull,
    );
  });
}
