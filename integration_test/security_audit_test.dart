import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'source audit detects sensitive logging and unapproved HTTP imports',
    (tester) async {
      final files = Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.dart'));
      final sensitiveLog = RegExp(
        r'\b(?:print|debugPrint)\s*\([^;]*(?:content|title|phone|address|latitude|longitude|password|pin|token|secret)',
        caseSensitive: false,
        dotAll: true,
      );
      final violations = <String>[];
      for (final file in files) {
        final source = await file.readAsString();
        if (sensitiveLog.hasMatch(source)) {
          violations.add('${file.path}: sensitive log');
        }
        if (source.contains("package:http/") &&
            !file.path
                .replaceAll('\\', '/')
                .endsWith('/context_service.dart') &&
            !file.path.replaceAll('\\', '/').endsWith('/backup_service.dart')) {
          violations.add('${file.path}: HTTP import outside approved services');
        }
      }
      expect(violations, isEmpty);
    },
  );
}
