import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

/// Answered by the app's own code: MainActivity.kt on Android and
/// AppDelegate.swift on iOS. `saveImage` takes `bytes` (a PNG) and `name`,
/// adds the image to the photo gallery, and returns the album it went to.
const galleryChannel = MethodChannel('com.psbskb.avatargenerator/gallery');

/// Saves [png] to the photo gallery on Android and iOS, and to the Downloads
/// folder elsewhere. Returns a sentence saying where.
///
/// Throws a [PlatformException] when the gallery refuses, for example with
/// the code `PERMISSION_DENIED`.
Future<String> saveAvatarImage(Uint8List png, String fileName) async {
  switch (defaultTargetPlatform) {
    case TargetPlatform.android || TargetPlatform.iOS:
      final album = await galleryChannel.invokeMethod<String>('saveImage', {
        'bytes': png,
        'name': fileName,
      });
      return 'Saved to ${album ?? 'your photos'}';
    case TargetPlatform.macOS ||
        TargetPlatform.windows ||
        TargetPlatform.linux ||
        TargetPlatform.fuchsia:
      final folder =
          await getDownloadsDirectory() ??
          await getApplicationDocumentsDirectory();
      final file = freeFile(folder, fileName);
      await file.writeAsBytes(png, flush: true);
      return 'Saved to ${file.path}';
  }
}

/// [fileName] in [folder], or "name (2).png" and so on when it is taken.
@visibleForTesting
File freeFile(Directory folder, String fileName) {
  final dot = fileName.lastIndexOf('.');
  final stem = dot > 0 ? fileName.substring(0, dot) : fileName;
  final extension = dot > 0 ? fileName.substring(dot) : '';
  var file = File('${folder.path}${Platform.pathSeparator}$fileName');
  for (var n = 2; file.existsSync(); n++) {
    file = File('${folder.path}${Platform.pathSeparator}$stem ($n)$extension');
  }
  return file;
}
