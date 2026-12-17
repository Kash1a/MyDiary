import 'dart:js_interop';

import 'pwa_ux_state.dart';

@JS('window.addEventListener')
external void _addEventListener(String type, JSFunction listener);

@JS('navigator.onLine')
external bool get _navigatorOnLine;

extension type _BeforeInstallPromptEvent(JSObject _) implements JSObject {
  external void preventDefault();
  external JSPromise<JSAny?> prompt();
}

_BeforeInstallPromptEvent? _deferredPrompt;

void attachPwaUx(PwaUxState state) {
  try {
    state.setOnline(_navigatorOnLine);
  } catch (_) {}
  _addEventListener(
    'beforeinstallprompt',
    ((JSObject event) {
      final promptEvent = _BeforeInstallPromptEvent(event);
      promptEvent.preventDefault();
      _deferredPrompt = promptEvent;
      state.onBeforeInstallPrompt();
    }).toJS,
  );
  _addEventListener(
    'online',
    (() {
      state.setOnline(true);
    }).toJS,
  );
  _addEventListener(
    'offline',
    (() {
      state.setOnline(false);
    }).toJS,
  );
}

Future<bool> promptPwaInstall() async {
  final prompt = _deferredPrompt;
  if (prompt == null) return false;
  try {
    await prompt.prompt().toDart;
    _deferredPrompt = null;
    return true;
  } catch (_) {
    _deferredPrompt = null;
    return false;
  }
}
