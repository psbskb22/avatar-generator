import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/avatar/avatar_maker.dart';
import 'package:avatar_generator/app/export/avatar_exporter.dart';
import 'package:avatar_generator/app/rig/avatar_parts.dart';
import 'package:avatar_generator/app/rig/avatar_rig.dart';
import 'package:avatar_generator/app/rig/avatar_stage.dart';
import 'package:avatar_generator/app/rig/backdrop_painter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_game_engine/just_game_engine.dart';

Future<Uint8List> rgba(ui.Image image) async {
  final data = await image.toByteData(
    format: ui.ImageByteFormat.rawStraightRgba,
  );
  return data!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SpriteAtlas atlas;
  late AvatarRenderer renderer;

  setUpAll(() async {
    atlas = await buildAvatarAtlas();
    renderer = AvatarRenderer(atlas);
  });

  test('every part is in the atlas', () {
    for (final part in allAvatarParts) {
      expect(atlas.getRegion(part.name), isNotNull, reason: part.name);
    }
  });

  test('every part fits its space in the atlas, so none is cut off', () async {
    // Each part painted without the atlas's clip, with room round it: any
    // paint in that room would be cut off in the atlas.
    const margin = 24.0;
    final cut = <String>[];
    for (final part in allAvatarParts) {
      final width = ((part.size.width + margin * 2) * partResolution).ceil();
      final height = ((part.size.height + margin * 2) * partResolution).ceil();
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder)
        ..scale(partResolution)
        ..translate(margin, margin);
      part.paint(canvas);
      final image = await recorder.endRecording().toImage(width, height);
      final pixels = await rgba(image);
      final inside = ui.Rect.fromLTWH(
        margin * partResolution,
        margin * partResolution,
        part.size.width * partResolution,
        part.size.height * partResolution,
      );
      var outside = 0;
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          if (pixels[(y * width + x) * 4 + 3] > 0 &&
              !inside.contains(ui.Offset(x + 0.5, y + 0.5))) {
            outside++;
          }
        }
      }
      if (outside > 0) cut.add('${part.name} ($outside pixels)');
    }
    expect(cut, isEmpty);
  });

  test(
    'draws the avatar in the middle, and nothing around it without a backdrop',
    () async {
      for (final move in AvatarMove.values) {
        final image = await renderer.image(
          presetAvatars[2],
          width: 120,
          height: 160,
          move: move,
          backdrop: false,
        );
        final pixels = await rgba(image);
        int alphaAt(int x, int y) => pixels[(y * 120 + x) * 4 + 3];
        expect(alphaAt(0, 0), 0, reason: move.name);
        expect(alphaAt(119, 159), 0, reason: move.name);
        // The chest.
        expect(alphaAt(60, 80), 255, reason: move.name);
      }
    },
  );

  group('the pixel style', () {
    final pixel = presetAvatars[2].copyWith(style: ArtStyle.pixel);
    const size = ui.Size(360, 480);

    test('is drawn in squares, each one colour, lined up with the avatar’s '
        'middle and feet', () async {
      final frame = AvatarFraming.fit(size);
      final square = (pixelArtUnits * frame.unit).round();
      expect(square, greaterThan(2));
      final left = frame.centerX.round() % square - square;
      final top = frame.groundY.round() % square - square;
      for (final backdrop in [true, false]) {
        final pixels = await rgba(
          await renderer.image(
            pixel,
            width: 360,
            height: 480,
            backdrop: backdrop,
          ),
        );
        int colour(int x, int y) =>
            pixels.buffer.asUint32List()[y * size.width.toInt() + x];
        var differ = 0;
        for (var y = 0; y < size.height; y++) {
          for (var x = 0; x < size.width; x++) {
            final cornerX = math.max(0, left + (x - left) ~/ square * square);
            final cornerY = math.max(0, top + (y - top) ~/ square * square);
            if (colour(x, y) != colour(cornerX, cornerY)) differ++;
          }
        }
        expect(differ, 0, reason: backdrop ? 'with a backdrop' : 'clear');
      }
    });

    test('has hard edges and a see-through shadow', () async {
      Future<Set<int>> alphas(Avatar avatar) async {
        final pixels = await rgba(
          await renderer.image(
            avatar,
            width: 360,
            height: 480,
            backdrop: false,
          ),
        );
        return {for (var p = 3; p < pixels.length; p += 4) pixels[p]};
      }

      final pixelAlphas = await alphas(pixel);
      expect(
        pixelAlphas.every((a) => a == 0 || a == 255 || (a - 0x30).abs() <= 1),
        isTrue,
        reason: '$pixelAlphas',
      );
      expect(pixelAlphas, containsAll([0, 255]));
      expect(pixelAlphas.any((a) => (a - 0x30).abs() <= 1), isTrue);
      // The cartoon's edges are smooth.
      final cartoonAlphas = await alphas(
        pixel.copyWith(style: ArtStyle.cartoon),
      );
      expect(cartoonAlphas.where((a) => a > 64 && a < 192), isNotEmpty);
    });

    test('makes animated GIFs', () async {
      final file = await AvatarExporter(renderer).make(
        pixel,
        const ExportOptions(format: ExportFormat.gif, move: AvatarMove.nod),
      );
      final codec = await ui.instantiateImageCodec(file.bytes);
      expect(codec.frameCount, animationTiming(AvatarMove.nod).frames);
    });
  });

  test('a backdrop fills the picture', () async {
    final image = await renderer.image(
      presetAvatars.first,
      width: 90,
      height: 120,
    );
    final pixels = await rgba(image);
    for (var p = 3; p < pixels.length; p += 4) {
      expect(pixels[p], 255);
    }
  });

  test('animations last one loop of the move, at 20 frames a second', () {
    for (final move in AvatarMove.values) {
      final timing = animationTiming(move);
      expect(timing.seconds, move.seconds, reason: move.name);
      expect(timing.frames / timing.seconds, closeTo(20, 0.5));
      expect(
        timing.delayCs * timing.frames,
        closeTo(timing.seconds * 100, timing.frames / 2),
      );
    }
  });

  group('the exporter makes', () {
    late AvatarExporter exporter;
    setUp(() => exporter = AvatarExporter(renderer));

    test('PNG pictures', () async {
      final avatar = avatarFromName('Ann Lee');
      for (final framing in ExportFraming.values) {
        final options = ExportOptions(framing: framing);
        final file = await exporter.make(avatar, options);
        expect(file.name, 'avatar-ann-lee.png');
        expect(file.mimeType, 'image/png');
        final codec = await ui.instantiateImageCodec(file.bytes);
        final image = (await codec.getNextFrame()).image;
        expect((image.width, image.height), options.size);
      }
    });

    test('animated GIFs of a whole loop', () async {
      final avatar = avatarFromName('Ann Lee');
      const options = ExportOptions(
        format: ExportFormat.gif,
        move: AvatarMove.wave,
        backdrop: false,
      );
      final progress = <double>[];
      final file = await exporter.make(
        avatar,
        options,
        onProgress: progress.add,
      );
      expect(file.name, 'avatar-ann-lee-wave.gif');
      expect(file.mimeType, 'image/gif');
      expect(progress.last, 1);
      final codec = await ui.instantiateImageCodec(file.bytes);
      expect(codec.frameCount, animationTiming(AvatarMove.wave).frames);
      final first = await codec.getNextFrame();
      expect((first.image.width, first.image.height), options.size);
      expect(first.duration, const Duration(milliseconds: 50));
      final pixels = await rgba(first.image);
      expect(pixels[3], 0, reason: 'clear without a backdrop');
    });
  });
}
