import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:avatar_generator/app/export/gif_encoder.dart';
import 'package:flutter_test/flutter_test.dart';

/// Decodes [gif] with the engine's own decoder: every frame, as RGBA.
Future<List<Uint8List>> decode(Uint8List gif) async {
  final codec = await ui.instantiateImageCodec(gif);
  final frames = <Uint8List>[];
  try {
    for (var i = 0; i < codec.frameCount; i++) {
      final frame = await codec.getNextFrame();
      final data = await frame.image.toByteData(
        format: ui.ImageByteFormat.rawStraightRgba,
      );
      frames.add(data!.buffer.asUint8List());
      frame.image.dispose();
    }
  } finally {
    codec.dispose();
  }
  return frames;
}

/// A [width] × [height] frame coloured by [color] at each pixel.
Uint8List frame(int width, int height, int Function(int x, int y) color) {
  final bytes = Uint8List(width * height * 4);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final c = color(x, y);
      final p = (y * width + x) * 4;
      bytes
        ..[p] = (c >> 16) & 0xFF
        ..[p + 1] = (c >> 8) & 0xFF
        ..[p + 2] = c & 0xFF
        ..[p + 3] = (c >>> 24) & 0xFF;
    }
  }
  return bytes;
}

void main() {
  test('writes a looping GIF89a', () {
    final gif = encodeGif(
      [frame(4, 3, (x, y) => 0xFFFF0000)],
      width: 4,
      height: 3,
      delayCs: 5,
    );
    expect(String.fromCharCodes(gif.sublist(0, 6)), 'GIF89a');
    expect(gif[6] | gif[7] << 8, 4);
    expect(gif[8] | gif[9] << 8, 3);
    expect(String.fromCharCodes(gif), contains('NETSCAPE2.0'));
    expect(gif.last, 0x3B);
  });

  test('keeps up to 256 colours exactly, frame by frame', () async {
    // 256 colours, each channel a multiple of 8, in a pattern long enough
    // to fill the LZW table and start it again.
    const width = 160, height = 120;
    int colour(int i) =>
        0xFF000000 |
        ((i * 8) & 0xF8) << 16 |
        ((i * 40) & 0xF8) << 8 |
        ((255 - i) & 0xF8);
    final random = math.Random(7);
    final picks = List.generate(width * height, (_) => random.nextInt(256));
    final frames = [
      frame(width, height, (x, y) => colour(picks[y * width + x])),
      frame(width, height, (x, y) => colour((x ~/ 10 + y ~/ 10) % 256)),
      frame(width, height, (x, y) => colour(0)),
    ];
    final gif = encodeGif(frames, width: width, height: height, delayCs: 4);
    final decoded = await decode(gif);
    expect(decoded, hasLength(3));
    for (var i = 0; i < frames.length; i++) {
      expect(decoded[i], frames[i], reason: 'frame $i');
    }
  });

  test('brings many colours down to a close palette', () async {
    const width = 64, height = 64;
    final gradient = frame(
      width,
      height,
      (x, y) => 0xFF000000 | (x * 4) << 16 | (y * 4) << 8 | ((x + y) * 2),
    );
    final decoded = await decode(
      encodeGif([gradient], width: width, height: height, delayCs: 5),
    );
    var worst = 0;
    for (var p = 0; p < gradient.length; p += 4) {
      for (var c = 0; c < 3; c++) {
        worst = math.max(
          worst,
          (decoded.single[p + c] - gradient[p + c]).abs(),
        );
      }
    }
    expect(worst, lessThan(24));
  });

  test('leaves clear pixels clear', () async {
    final frames = [
      frame(8, 8, (x, y) => x < 4 ? 0xFF2050F0 : 0x00000000),
      frame(8, 8, (x, y) => x >= 4 ? 0xFF2050F0 : 0x10FFFFFF),
    ];
    final decoded = await decode(
      encodeGif(frames, width: 8, height: 8, delayCs: 10, transparent: true),
    );
    for (var i = 0; i < 2; i++) {
      for (var x = 0; x < 8; x++) {
        final p = x * 4;
        final opaque = i == 0 ? x < 4 : x >= 4;
        // Each frame is cleared before the next, so nothing shows through.
        expect(decoded[i][p + 3], opaque ? 255 : 0, reason: 'frame $i, x $x');
        if (opaque) expect(decoded[i].sublist(p, p + 3), [0x20, 0x50, 0xF0]);
      }
    }
  });

  test('refuses frames of the wrong size', () {
    expect(
      () => encodeGif([Uint8List(10)], width: 2, height: 2, delayCs: 5),
      throwsArgumentError,
    );
    expect(
      () => encodeGif(const [], width: 2, height: 2, delayCs: 5),
      throwsArgumentError,
    );
  });
}
