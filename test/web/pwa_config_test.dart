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
    expect(indexHtml, contains('content="My Diary"'));
    expect(indexHtml, contains('apple-touch-icon'));
    expect(indexHtml, contains('sizes="180x180"'));
    expect(indexHtml, contains('icons/apple-touch-icon.png?v=2'));
    expect(indexHtml, contains('favicon.png?v=2'));
    expect(File('web/icons/apple-touch-icon.png').existsSync(), isTrue);
    expect(File('web/favicon.png').existsSync(), isTrue);
    expect(indexHtml, contains('apple-mobile-web-app-status-bar-style'));
  });

  test('index.html viewport is non-scalable with viewport-fit cover', () {
    expect(
      indexHtml,
      contains(
        'width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no, viewport-fit=cover',
      ),
    );
  });

  test('index.html blocks web-like overscroll and tap highlight', () {
    expect(indexHtml, contains('overscroll-behavior: none'));
    expect(indexHtml, contains('-webkit-tap-highlight-color: transparent'));
    expect(indexHtml, contains('user-select: none'));
    expect(indexHtml, contains('user-select: text'));
    expect(indexHtml, contains('safe-area-inset-top'));
    expect(indexHtml, contains('safe-area-inset-bottom'));
  });

  test('index.html splash hides on flutter-first-frame', () {
    expect(indexHtml, contains('id="splash"'));
    expect(indexHtml, contains('M Y  D I A R Y'));
    expect(indexHtml, contains('flutter-first-frame'));
  });

  test('manifest is portrait standalone with app background', () {
    expect(manifest['display'], 'standalone');
    expect(manifest['orientation'], 'portrait-primary');
    expect(manifest['background_color'], '#F4F7FA');
    expect(manifest['theme_color'], '#4A90E2');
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

  test('shared Dart sources do not import package:web or dart:js_interop', () {
    final lib = Directory('lib');
    for (final file in lib.listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final name = file.uri.pathSegments.last;
      if (name.endsWith('_web.dart')) continue;
      final body = file.readAsStringSync();
      expect(body.contains("package:web"), isFalse, reason: file.path);
      expect(body.contains("dart:js_interop"), isFalse, reason: file.path);
    }
  });
}
