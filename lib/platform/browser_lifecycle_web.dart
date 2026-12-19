import 'dart:js_interop';

@JS('document.addEventListener')
external void _addDocumentListener(String type, JSFunction listener);

@JS('document.visibilityState')
external String get _visibilityState;

void attachBrowserLifecycleImpl({
  required void Function() onHidden,
  required void Function() onVisible,
}) {
  _addDocumentListener(
    'visibilitychange',
    (() {
      if (_visibilityState == 'hidden') {
        onHidden();
      } else if (_visibilityState == 'visible') {
        onVisible();
      }
    }).toJS,
  );
}
