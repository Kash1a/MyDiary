import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AndroidManifest disables backup and sets networkSecurityConfig', () {
    final xml = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(xml, contains('android:allowBackup="false"'));
    expect(
      xml,
      contains('android:networkSecurityConfig="@xml/network_security_config"'),
    );
    expect(xml, contains('android:dataExtractionRules'));
    expect(xml, isNot(contains('android.permission.READ_CONTACTS')));
  });

  test('data_extraction_rules disables cloud backup', () {
    final xml = File('android/app/src/main/res/xml/data_extraction_rules.xml')
        .readAsStringSync();
    expect(xml, contains('cloud-backup'));
    expect(xml, contains('device-transfer'));
  });

  test('network_security_config forbids cleartext', () {
    final xml = File('android/app/src/main/res/xml/network_security_config.xml')
        .readAsStringSync();
    expect(xml, contains('cleartextTrafficPermitted="false"'));
  });

  test('Info.plist has usage descriptions and disables file sharing', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(plist, contains('NSFaceIDUsageDescription'));
    expect(plist, contains('NSCameraUsageDescription'));
    expect(plist, contains('NSPhotoLibraryUsageDescription'));
    expect(plist, contains('NSLocationWhenInUseUsageDescription'));
    expect(plist, isNot(contains('NSContactsUsageDescription')));
    expect(plist, contains('UIFileSharingEnabled'));
    expect(plist, contains('LSSupportsOpeningDocumentsInPlace'));
  });
}
