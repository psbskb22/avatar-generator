import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class Utils {
  static Future capture(GlobalKey key) async {
    RenderRepaintBoundary? boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary?;
    final image = await boundary!.toImage(pixelRatio: 3);
    final byteData = await image.toByteData(format: ImageByteFormat.png);
    final pngByte = byteData!.buffer.asUint8List();

    return pngByte;
  }

  static Image buildImage(Uint8List bytes) => Image.memory(bytes);

  static Future<String?> saveUint8ListImage(
      Uint8List bytes, String fileName) async {
    bool permission = await requestPermission(Permission.storage);
    print('permission $permission');
    String dir = (await getExternalStorageDirectory())!.path;
    print('path $dir');
    File file = File("$dir/$fileName.png");
    await file.writeAsBytes(bytes);
    return (file.path);
  }

  static Future<bool> requestPermission(Permission permission) async {
    if (await permission.isGranted) {
      return true;
    } else {
      var result = await permission.request();
      if (result == PermissionStatus.granted) {
        return true;
      } else if (result == PermissionStatus.denied) {
        print('denied');
      } else {
        print('rejected');
      }
    }
    return false;
  }
}
