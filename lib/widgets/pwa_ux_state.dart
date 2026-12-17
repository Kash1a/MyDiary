import 'package:material_ui/material_ui.dart';

import 'pwa_ux_bridge.dart'
    if (dart.library.js_interop) 'pwa_ux_bridge_web.dart';

/// Tracks PWA install prompt and online/offline status.
class PwaUxState extends ChangeNotifier {
  PwaUxState({this.onPrompt, bool attachBrowser = false}) {
    if (attachBrowser) {
      attachPwaUx(this);
    }
  }

  final Future<bool> Function()? onPrompt;

  bool online = true;
  bool canInstall = false;
  bool installed = false;

  void onBeforeInstallPrompt() {
    canInstall = true;
    notifyListeners();
  }

  void dismissInstall() {
    canInstall = false;
    notifyListeners();
  }

  Future<void> install() async {
    final prompt = onPrompt ?? promptPwaInstall;
    final accepted = await prompt();
    canInstall = false;
    if (accepted) installed = true;
    notifyListeners();
  }

  void setOnline(bool value) {
    if (online == value) return;
    online = value;
    notifyListeners();
  }
}
