// Saving needs dart:io and native code on devices, and the DOM in browsers.
export 'avatar_saver_native.dart'
    if (dart.library.js_interop) 'avatar_saver_web.dart';
