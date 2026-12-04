import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Has the browser download [png] as [fileName]. Returns a sentence saying so.
Future<String> saveAvatarImage(Uint8List png, String fileName) async {
  final blob = web.Blob(
    [png.toJS].toJS,
    web.BlobPropertyBag(type: 'image/png'),
  );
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
