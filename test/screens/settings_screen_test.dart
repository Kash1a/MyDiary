import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/l10n/l10n.dart';
import 'package:my_diary/models/diary_entry.dart';
import 'package:my_diary/widgets/mood_weather_bar.dart';
import 'package:my_diary/screens/settings_screen.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrap() => ChangeNotifierProvider<AppTheme>.value(
    value: AppTheme(),
    child: Consumer<AppTheme>(
      builder: (context, theme, _) => MaterialApp(
        locale: theme.locale,
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: const SettingsScreen(),
      ),
    ),
  );

  test('AppBar theme uses readable surface foreground and status icons', () {
    final appTheme = AppTheme();
    for (final theme in [appTheme.lightTheme, appTheme.darkTheme]) {
      expect(theme.appBarTheme.foregroundColor, theme.colorScheme.onSurface);
      expect(
        theme.appBarTheme.titleTextStyle?.color,
        theme.colorScheme.onSurface,
      );
      expect(
        theme.appBarTheme.systemOverlayStyle?.statusBarIconBrightness,
        theme.brightness == Brightness.light
            ? Brightness.dark
            : Brightness.light,
      );
      expect(
        theme.appBarTheme.systemOverlayStyle,
        theme.brightness == Brightness.light
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
      );
    }
  });

  testWidgets('location state and GPS button stay in sync', (tester) async {
    var location = const Location(name: '');
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: L10n.localizationsDelegates,
        supportedLocales: L10n.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: StatefulBuilder(
              builder: (context, setState) => MoodWeatherBar(
                mood: Mood.neutral,
                weather: const Weather(
                  condition: WeatherCondition.sunny,
                  source: WeatherSource.manual,
                ),
                location: location,
                weatherAutoEnabled: false,
                locationDetailedEnabled: false,
                onMoodChanged: (_) {},
                onWeatherChanged: (_) {},
                onLocationToggle: (enabled) => setState(
                  () => location = enabled
                      ? const Location(name: '', latitude: 10, longitude: 20)
                      : const Location(name: ''),
                ),
                onEditLocation: () {},
                onDetailedChanged: (_) {},
                onRefreshGps: () {},
              ),
            ),
          ),
        ),
      ),
    );
    final toggle = find.byKey(const Key('location_toggle'));
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    expect(
      find.descendant(of: toggle, matching: find.text('Tắt')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('refresh_gps')), findsNothing);
    await tester.ensureVisible(toggle);
    await tester.tap(toggle);
    await tester.pump();
    expect(tester.widget<SwitchListTile>(toggle).value, isTrue);
    expect(
      find.descendant(of: toggle, matching: find.text('Bật')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('refresh_gps')), findsOneWidget);
    await tester.tap(toggle);
    await tester.pump();
    expect(tester.widget<SwitchListTile>(toggle).value, isFalse);
    expect(
      find.descendant(of: toggle, matching: find.text('Tắt')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('refresh_gps')), findsNothing);
  });

  testWidgets('Settings shows theme radios', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();
    expect(find.text('Bầu trời'), findsOneWidget);
    expect(find.text('San hô'), findsOneWidget);
    expect(find.text('Tùy chọn'), findsOneWidget);
  });

  testWidgets('background controls update preview and reset', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nền'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Màu dịu'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('appearance_background_solid')),
      findsOneWidget,
    );
    await tester.tap(find.text('Đặt lại nền'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('appearance_background_solid')), findsNothing);
  });

  testWidgets('Settings language sheet updates AppTheme', (tester) async {
    await tester.pumpWidget(wrap());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ngôn ngữ'));
    await tester.tap(find.text('Ngôn ngữ'));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
  });
}
