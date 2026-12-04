// Saving needs dart:io and native code on devices, and the DOM in browsers.
export 'file_saver_native.dart'
    if (dart.library.js_interop) 'file_saver_web.dart';
