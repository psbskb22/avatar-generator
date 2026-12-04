import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:share_plus/share_plus.dart';

import 'avatar_saver.dart';
import 'avatar_store.dart';

/// Draws [svg] onto a transparent [size]-pixel square and encodes it as PNG.
///
/// Rendered from the SVG itself, so the image is sharp whatever size the
/// avatar has on screen.
Future<Uint8List> renderAvatarPng(String svg, {int size = 1024}) async {
  final info = await vg.loadPicture(SvgStringLoader(svg), null);
  try {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final longest = math.max(info.size.width, info.size.height);
    if (longest > 0) canvas.scale(size / longest);
    canvas.drawPicture(info.picture);
    final image = await recorder.endRecording().toImage(size, size);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Could not encode the avatar');
      return data.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  } finally {
    info.picture.dispose();
  }
}

/// Shares and saves avatars as PNG images. Tests register a fake.
class AvatarExporter {
  const AvatarExporter();

  /// Linux has no way to share files.
  bool get canShare => kIsWeb || defaultTargetPlatform != TargetPlatform.linux;

  /// Opens the system share sheet. [origin] is where the share button is,
  /// for the popover on iPads and Macs.
  Future<void> share(Avatar avatar, {ui.Rect? origin}) async {
    final png = await renderAvatarPng(avatar.svg);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(png, mimeType: 'image/png')],
        fileNameOverrides: [avatar.fileName],
        title: avatar.name.isEmpty ? 'Avatar' : 'Avatar of ${avatar.name}',
        sharePositionOrigin: origin,
      ),
    );
  }

  /// Saves to the photo gallery on Android and iOS, to the Downloads folder
  /// on desktop, and as a browser download on the web. Returns a sentence
  /// saying where, for the person.
  Future<String> save(Avatar avatar) async =>
      saveAvatarImage(await renderAvatarPng(avatar.svg), avatar.fileName);
}
