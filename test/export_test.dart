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

Future<ui.Image> backdrop(
  Backdrop backdrop, {
  required double scroll,
  double? loop,
}) {
  const size = ui.Size(320, 240);
  final recorder = ui.PictureRecorder();
  final framing = AvatarFraming.fit(size);
  paintBackdrop(
    ui.Canvas(recorder),
    size,
    backdrop,
    color: const ui.Color(0xFFFFFFFF),
    groundY: framing.groundY,
    unit: framing.unit,
    scroll: scroll,
    loop: loop,
  );
  return recorder.endRecording().toImage(320, 240);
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

  test('the scenes look the same a whole loop on', () async {
    for (final scene in [Backdrop.park, Backdrop.beach, Backdrop.city]) {
      final at = await rgba(await backdrop(scene, scroll: 40, loop: 270));
      final after = await rgba(
        await backdrop(scene, scroll: 40 + 270, loop: 270),
      );
      expect(after, at, reason: scene.name);
      final elsewhere = await rgba(
        await backdrop(scene, scroll: 100, loop: 270),
      );
      expect(elsewhere, isNot(at), reason: '${scene.name} scrolls');
    }
  });

  test('animations last a whole number of loops, at 20 frames a second', () {
    for (final move in AvatarMove.values) {
      final timing = animationTiming(move);
      final loops = timing.seconds / move.seconds;
      expect(loops, closeTo(loops.roundToDouble(), 1e-9), reason: move.name);
      expect(timing.frames / timing.seconds, closeTo(20, 0.5));
      expect(
        timing.delayCs * timing.frames,
        closeTo(timing.seconds * 100, timing.frames / 2),
      );
      if (move.groundSpeed > 0) {
        expect(move.groundSpeed * timing.seconds, greaterThanOrEqualTo(270));
      }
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
