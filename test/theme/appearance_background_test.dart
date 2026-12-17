import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:my_diary/models/appearance_config.dart';
import 'package:my_diary/theme/app_theme.dart';
import 'package:my_diary/widgets/appearance_background.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('renders a solid preset behind its child', (tester) async {
    final theme = AppTheme();
    theme.appearance = const AppearanceConfig(
      background: BackgroundConfig(type: BackgroundType.solid, preset: 1),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: theme,
        child: const MaterialApp(
          home: AppearanceBackground(child: Text('Diary')),
        ),
      ),
    );
    expect(find.text('Diary'), findsOneWidget);
    expect(
      find.byKey(const Key('appearance_background_solid')),
      findsOneWidget,
    );
  });
}
