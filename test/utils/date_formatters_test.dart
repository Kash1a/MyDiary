import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/l10n.dart';
import 'package:my_diary/utils/date_formatters.dart';

void main() {
  final friday = DateTime(2026, 12, 11);

  Future<void> pumpLocale(
    WidgetTester tester,
    Locale locale,
    void Function(BuildContext) onContext,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: Builder(
          builder: (context) {
            onContext(context);
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  testWidgets('weekday abbrev is locale-native', (tester) async {
    String? vi;
    String? ja;
    String? en;
    await pumpLocale(tester, const Locale('vi'), (c) {
      vi = DateFormatters.weekdayAbbrev(c, friday);
    });
    await pumpLocale(tester, const Locale('ja'), (c) {
      ja = DateFormatters.weekdayAbbrev(c, friday);
    });
    await pumpLocale(tester, const Locale('en'), (c) {
      en = DateFormatters.weekdayAbbrev(c, friday);
    });
    expect(vi, 'T6');
    expect(ja, '金');
    expect(en, 'FRI');
  });
}
