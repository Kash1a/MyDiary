import 'browser_storage.dart';
import 'browser_storage_factory_stub.dart'
    if (dart.library.js_interop) 'browser_storage_factory_web.dart';

export 'browser_storage.dart';

BrowserStorage createBrowserStorage() => createBrowserStorageImpl();
