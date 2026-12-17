import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/l10n.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/widgets/location_picker.dart';

void main() {
  testWidgets('manual location change clears old coordinates', (tester) async {
    Location? result;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await showDialog<Location>(
              context: context,
              builder: (_) => const LocationPicker(
                initial: Location(name: 'Old', latitude: 1, longitude: 2),
                detailedEnabled: false,
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('location_name_field')), 'New');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(result!.name, 'New');
    expect(result!.latitude, isNull);
    expect(result!.longitude, isNull);
  });
}
