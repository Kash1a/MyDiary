import 'browser_chrome_stub.dart'
    if (dart.library.js_interop) 'browser_chrome_web.dart';

void setBrowserThemeColor(String hexColor) => setBrowserThemeColorImpl(hexColor);

bool isIosSafari() => isIosSafariImpl();

bool isStandaloneDisplay() => isStandaloneDisplayImpl();
