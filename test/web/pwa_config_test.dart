import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late Map<String, dynamic> manifest;
  late String indexHtml;

  setUpAll(() {
    final manifestFile = File('web/manifest.json');
    expect(manifestFile.existsSync(), isTrue, reason: 'web/manifest.json');
    manifest =
        jsonDecode(manifestFile.readAsStringSync()) as Map<String, dynamic>;
    indexHtml = File('web/index.html').readAsStringSync();
  });

  test('manifest identifies My Diary as installable standalone PWA', () {
    expect(manifest['name'], 'My Diary');
    expect(manifest['short_name'], 'Diary');
    expect(manifest['start_url'], './');
    expect(manifest['display'], 'standalone');
    expect(manifest['background_color'], '#F4F7FA');
    expect(manifest['theme_color'], '#4A90E2');
  });

  test('manifest includes 192, 512 and maskable icons that exist on disk', () {
    final icons = (manifest['icons'] as List).cast<Map<String, dynamic>>();
    expect(icons.any((i) => i['sizes'] == '192x192'), isTrue);
    expect(icons.any((i) => i['sizes'] == '512x512'), isTrue);
    expect(
      icons.any(
        (i) =>
            (i['purpose']?.toString().contains('maskable') ?? false) &&
            i['sizes'] == '512x512',
      ),
      isTrue,
    );
    for (final icon in icons) {
      final src = icon['src'] as String;
      expect(File('web/$src').existsSync(), isTrue, reason: src);
    }
  });

  test('manifest shortcuts include New Entry and Search', () {
    final shortcuts = (manifest['shortcuts'] as List)
        .cast<Map<String, dynamic>>();
    final names = shortcuts.map((s) => s['name']).toSet();
    expect(names, containsAll(['New Entry', 'Search']));
  });

  test('index.html links manifest, theme-color and iOS PWA meta', () {
    expect(indexHtml, contains('rel="manifest"'));
    expect(indexHtml, contains('href="manifest.json"'));
    expect(indexHtml, contains('name="theme-color"'));
    expect(indexHtml, contains('#4A90E2'));
    expect(indexHtml, contains('apple-mobile-web-app-capable'));
    expect(indexHtml, contains('apple-mobile-web-app-title'));
  });

  test(
    'custom service worker precaches shell and uses stale-while-revalidate',
    () {
      final sw = File('web/sw.js');
      expect(sw.existsSync(), isTrue);
      final body = sw.readAsStringSync();
      expect(body, contains('precache'));
      expect(body, contains('stale-while-revalidate'));
      expect(indexHtml, contains('sw.js'));
    },
  );

  test('service worker skips non-GET and cross-origin fetches', () {
    final body = File('web/sw.js').readAsStringSync();
    expect(body, contains("event.request.method !== 'GET'"));
    expect(body, contains('url.origin !== self.location.origin'));
  });

  test('pubspec does not depend on deprecated pwa package', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec.contains('\n  pwa:'), isFalse);
  });
}
