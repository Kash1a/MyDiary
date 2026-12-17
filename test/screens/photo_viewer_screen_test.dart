import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/screens/photo_viewer_screen.dart';

void main() {
  testWidgets('PhotoViewerScreen shows delete action', (tester) async {
    var deleted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: PhotoViewerScreen(
          imageBytes: Uint8List.fromList([1, 2, 3]),
          onDelete: () => deleted = true,
        ),
      ),
    );
    expect(find.byKey(const Key('delete_photo')), findsOneWidget);
    await tester.tap(find.byKey(const Key('delete_photo')));
    expect(deleted, isTrue);
  });
}
