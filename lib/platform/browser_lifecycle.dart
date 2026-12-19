import 'browser_lifecycle_stub.dart'
    if (dart.library.js_interop) 'browser_lifecycle_web.dart' as impl;

void attachBrowserLifecycle({
  required void Function() onHidden,
  required void Function() onVisible,
}) => impl.attachBrowserLifecycleImpl(
  onHidden: onHidden,
  onVisible: onVisible,
);
