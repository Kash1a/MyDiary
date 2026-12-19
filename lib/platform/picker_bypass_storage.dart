import 'picker_bypass_storage_stub.dart'
    if (dart.library.io) 'picker_bypass_storage_io.dart'
    if (dart.library.js_interop) 'picker_bypass_storage_web.dart'
    as impl;

Future<String?> readPickerBypassUntil() => impl.readPickerBypassUntilImpl();

Future<bool> writePickerBypassUntil(DateTime until) =>
    impl.writePickerBypassUntilImpl(until.millisecondsSinceEpoch.toString());

Future<void> clearPickerBypassUntil() => impl.clearPickerBypassUntilImpl();
