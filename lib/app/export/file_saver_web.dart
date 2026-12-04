import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Has the browser download [bytes] as [fileName]. Returns a sentence
/// saying so.
Future<String> saveImageFile(
  Uint8List bytes,
  String fileName,
  String mimeType,
) async {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mimeType));
  final url = web.URL.createObjectURL(blob);
  final link = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName
    ..style.display = 'none';
  web.document.body!.append(link);
  link.click();
  link.remove();
  // Some browsers start the download after click() returns.
  Timer(const Duration(minutes: 1), () => web.URL.revokeObjectURL(url));
  return 'Downloaded $fileName';
}
