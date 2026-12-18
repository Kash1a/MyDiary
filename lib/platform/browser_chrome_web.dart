import 'dart:js_interop';

@JS('navigator.userAgent')
external String get _userAgent;

@JS('navigator.standalone')
external bool? get _navigatorStandalone;

@JS('window.matchMedia')
external JSObject _matchMedia(String query);

@JS('document.querySelector')
external JSObject? _querySelector(String selector);

extension type _MediaQueryList(JSObject _) implements JSObject {
  external bool get matches;
}

extension type _MetaElement(JSObject _) implements JSObject {
  external set content(String value);
}

void setBrowserThemeColorImpl(String hexColor) {
  final el = _querySelector('meta[name="theme-color"]');
  if (el == null) return;
  _MetaElement(el).content = hexColor;
}

bool isIosSafariImpl() {
  final ua = _userAgent;
  final ios =
      ua.contains('iPhone') || ua.contains('iPad') || ua.contains('iPod');
  if (!ios) return false;
  final safari = ua.contains('Safari');
  final other =
      ua.contains('CriOS') || ua.contains('FxiOS') || ua.contains('EdgiOS');
  return safari && !other;
}

bool isStandaloneDisplayImpl() {
  try {
    if (_navigatorStandalone == true) return true;
  } catch (_) {}
  try {
    return _MediaQueryList(_matchMedia('(display-mode: standalone)')).matches;
  } catch (_) {
    return false;
  }
}
