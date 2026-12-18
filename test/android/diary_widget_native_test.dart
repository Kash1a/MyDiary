import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AndroidManifest registers widget receiver and new-entry deep link', () {
    final xml = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(xml, contains('DiaryWidgetProvider'));
    expect(xml, contains('android.appwidget.action.APPWIDGET_UPDATE'));
    expect(xml, contains('mydiary'));
    expect(xml, contains('new-entry'));
  });

  test('widget info xml is 2x2 or 4x2 with 30 minute update', () {
    final xml = File('android/app/src/main/res/xml/diary_widget_info.xml')
        .readAsStringSync();
    expect(xml, contains('minWidth'));
    expect(xml, contains('1800000'));
    expect(xml, contains('android:previewLayout'));
    expect(xml, contains('horizontal|vertical'));
  });

  test('widget layout shows latest fields and new entry button', () {
    final xml = File('android/app/src/main/res/layout/widget_diary.xml')
        .readAsStringSync();
    expect(xml, contains('widget_title'));
    expect(xml, contains('widget_snippet'));
    expect(xml, contains('widget_new_entry'));
    expect(xml, contains('widget_card_bg'));
    expect(xml, contains('widget_action_bg'));
    expect(xml, contains('widget_book'));
  });

  test('DiaryWidgetProvider tints custom colors via rounded bitmaps', () {
    final kt = File(
      'android/app/src/main/kotlin/com/mydiary/my_diary/DiaryWidgetProvider.kt',
    ).readAsStringSync();
    expect(kt, contains('GradientDrawable'));
    expect(kt, contains('widgetAccentColor'));
    expect(kt, contains('widgetOnAccentColor'));
    expect(kt, contains('widgetBgColor'));
    expect(kt, contains('widgetTextColor'));
    expect(kt, contains('widgetSubtextColor'));
    expect(kt, contains('widget_bg_start'));
    expect(kt, contains('setImageViewBitmap'));
    expect(kt, contains('setColorFilter'));
    expect(kt, isNot(contains('setBackgroundColor')));
  });

  test('DiaryWidgetProvider.kt exists', () {
    expect(
      File(
        'android/app/src/main/kotlin/com/mydiary/my_diary/DiaryWidgetProvider.kt',
      ).existsSync(),
      isTrue,
    );
  });
}
