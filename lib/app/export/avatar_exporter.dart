import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/export/file_saver.dart';
import 'package:avatar_generator/app/export/gif_encoder.dart';
import 'package:avatar_generator/app/rig/avatar_rig.dart';
import 'package:avatar_generator/app/rig/avatar_stage.dart';
import 'package:avatar_generator/app/rig/backdrop_painter.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

/// What kind of file to make.
enum ExportFormat implements AvatarOption {
  png('Picture (PNG)'),
  gif('Animation (GIF)');

  const ExportFormat(this.label);
  @override
  final String label;
}

/// How much of the avatar the picture shows.
enum ExportFraming implements AvatarOption {
  fullBody('Full body'),
  portrait('Head and shoulders');

  const ExportFraming(this.label);
  @override
  final String label;

  AvatarFraming Function(ui.Size size) get layout => switch (this) {
    fullBody => AvatarFraming.fit,
    portrait => AvatarFraming.portrait,
  };
}

/// How to make an image of an avatar.
final class ExportOptions {
  const ExportOptions({
    this.format = ExportFormat.png,
    this.framing = ExportFraming.fullBody,
    this.backdrop = true,
    this.move = AvatarMove.idle,
  });

  final ExportFormat format;
  final ExportFraming framing;

  /// Whether the backdrop is in the picture; without it, the picture is
  /// clear around the avatar.
  final bool backdrop;

  /// What an animation shows the avatar doing.
  final AvatarMove move;

  ExportOptions copyWith({
    ExportFormat? format,
    ExportFraming? framing,
    bool? backdrop,
    AvatarMove? move,
  }) => ExportOptions(
    format: format ?? this.format,
    framing: framing ?? this.framing,
    backdrop: backdrop ?? this.backdrop,
    move: move ?? this.move,
  );

  /// The picture's size in pixels.
  (int, int) get size => switch ((format, framing)) {
    (ExportFormat.png, ExportFraming.fullBody) => (960, 1280),
    (ExportFormat.png, ExportFraming.portrait) => (1024, 1024),
    (ExportFormat.gif, ExportFraming.fullBody) => (360, 480),
    (ExportFormat.gif, ExportFraming.portrait) => (400, 400),
  };
}

/// An image made for saving or sharing.
final class ExportFile {
  const ExportFile(this.bytes, this.name, this.mimeType);

  final Uint8List bytes;
  final String name;
  final String mimeType;
}

/// How an animation of [move] is timed: long enough for the ground to go
/// by in a way that loops, at 20 frames a second. Previews play it too.
({double seconds, int frames, int delayCs}) animationTiming(AvatarMove move) {
  var loops = 1;
  if (move.groundSpeed > 0) {
    // At least about 270 units of ground, so its stripes loop smoothly.
    loops = math.max(1, (270 / (move.groundSpeed * move.seconds)).ceil());
  }
  final seconds = move.seconds * loops;
  final frames = math.max(1, (seconds * 20).round());
  return (
    seconds: seconds,
    frames: frames,
    delayCs: math.max(2, (seconds * 100 / frames).round()),
  );
}

/// Makes PNG pictures and animated GIFs of avatars, and saves and shares
/// them. Tests register a fake.
class AvatarExporter {
  AvatarExporter(this._renderer);

  final AvatarRenderer _renderer;

  /// Linux has no way to share files.
  bool get canShare => kIsWeb || defaultTargetPlatform != TargetPlatform.linux;

  /// Makes the file [options] asks for. [onProgress] hears how far along it
  /// is, from 0 to 1.
  Future<ExportFile> make(
    Avatar avatar,
    ExportOptions options, {
    void Function(double done)? onProgress,
  }) => switch (options.format) {
    ExportFormat.png => _png(avatar, options),
    ExportFormat.gif => _gif(avatar, options, onProgress),
  };

  Future<ExportFile> _png(Avatar avatar, ExportOptions options) async {
    final (width, height) = options.size;
    final image = await _renderer.image(
      avatar,
      width: width,
      height: height,
      backdrop: options.backdrop,
      framing: options.framing.layout,
    );
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Could not encode the picture');
      return ExportFile(
        data.buffer.asUint8List(),
        avatar.fileName('png'),
        'image/png',
      );
    } finally {
      image.dispose();
    }
  }

  Future<ExportFile> _gif(
    Avatar avatar,
    ExportOptions options,
    void Function(double done)? onProgress,
  ) async {
    final (width, height) = options.size;
    final move = options.move;
    final timing = animationTiming(move);
    final blinkAt = timing.seconds >= 2 ? timing.seconds * 0.55 : null;
    final frames = <Uint8List>[];
    for (var i = 0; i < timing.frames; i++) {
      final time = timing.seconds * i / timing.frames;
      final image = await _renderer.image(
        avatar,
        width: width,
        height: height,
        move: move,
        time: time,
        backdrop: options.backdrop,
        framing: options.framing.layout,
        loop: timing.seconds,
        blink: blinkAt != null && time >= blinkAt && time < blinkAt + 0.15,
      );
      try {
        final data = await image.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba,
        );
        if (data == null) throw StateError('Could not read a frame');
        frames.add(data.buffer.asUint8List());
      } finally {
        image.dispose();
      }
      // Encoding takes the last part of the time.
      onProgress?.call(0.8 * (i + 1) / timing.frames);
    }
    final transparent = !options.backdrop || avatar.backdrop == Backdrop.none;
    final bytes = await compute(
      _encode,
      _GifJob(frames, width, height, timing.delayCs, transparent),
    );
    onProgress?.call(1);
    final name = avatar
        .fileName('gif')
        .replaceFirst(RegExp(r'\.gif$'), '-${move.name}.gif');
    return ExportFile(bytes, name, 'image/gif');
  }

  /// Opens the system share sheet. [origin] is where the share button is,
  /// for the popover on iPads and Macs.
  Future<void> share(ExportFile file, {String? title, ui.Rect? origin}) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(file.bytes, mimeType: file.mimeType)],
        fileNameOverrides: [file.name],
        title: title,
        sharePositionOrigin: origin,
      ),
    );
  }

  /// Saves to the photo gallery on Android and iOS, to the Downloads folder
  /// on desktop, and as a browser download on the web. Returns a sentence
  /// saying where, for the person.
  Future<String> save(ExportFile file) =>
      saveImageFile(file.bytes, file.name, file.mimeType);
}

final class _GifJob {
  const _GifJob(
    this.frames,
    this.width,
    this.height,
    this.delayCs,
    this.transparent,
  );
  final List<Uint8List> frames;
  final int width, height, delayCs;
  final bool transparent;
}

Uint8List _encode(_GifJob job) => encodeGif(
  job.frames,
  width: job.width,
  height: job.height,
  delayCs: job.delayCs,
  transparent: job.transparent,
);
