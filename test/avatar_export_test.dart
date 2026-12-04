import 'dart:io';
import 'dart:ui' as ui;

import 'package:avatar_generator/app/avatar/avatar_export.dart';
import 'package:avatar_generator/app/avatar/avatar_saver_native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('renders the SVG as a sharp square PNG', (tester) async {
    final png = await tester.runAsync(() => renderAvatarPng(sampleSvg()));
    expect(png!.sublist(1, 4), 'PNG'.codeUnits);

    final image = await tester.runAsync(() async {
      final codec = await ui.instantiateImageCodec(png);
      return (await codec.getNextFrame()).image;
    });
    expect(image!.width, 1024);
    expect(image.height, 1024);
    // The 100-unit SVG fills the whole image: its orange reaches the corner.
    final pixels = await tester.runAsync(
      () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
    );
    final last = pixels!.lengthInBytes - 4;
    expect(pixels.getUint8(last), 0xff);
    expect(pixels.getUint8(last + 1), 0x88);
    image.dispose();
  });

  group('saveAvatarImage', () {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final png = Uint8List.fromList([1, 2, 3]);

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(galleryChannel, null);
    });

    for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
      test('hands the PNG to the gallery on ${platform.name}', () async {
        debugDefaultTargetPlatformOverride = platform;
        MethodCall? received;
        messenger.setMockMethodCallHandler(galleryChannel, (call) async {
          received = call;
          return 'Pictures/Avatar Generator';
        });

        final message = await saveAvatarImage(png, 'avatar-ann.png');

        expect(received!.method, 'saveImage');
        expect(received!.arguments, {'bytes': png, 'name': 'avatar-ann.png'});
        expect(message, 'Saved to Pictures/Avatar Generator');
      });
    }

    test('passes on a refusal from the gallery', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      messenger.setMockMethodCallHandler(galleryChannel, (call) async {
        throw PlatformException(
          code: 'PERMISSION_DENIED',
          message: 'Allow storage access',
        );
      });
      await expectLater(
        saveAvatarImage(png, 'avatar.png'),
        throwsA(
          isA<PlatformException>().having(
            (e) => e.code,
            'code',
            'PERMISSION_DENIED',
          ),
        ),
      );
    });
  });

  group('freeFile', () {
    late Directory folder;
    setUp(() => folder = Directory.systemTemp.createTempSync('avatar_test'));
    tearDown(() => folder.deleteSync(recursive: true));

    test('numbers the name when it is taken', () {
      String name() => freeFile(folder, 'avatar-ann.png').uri.pathSegments.last;

      expect(name(), 'avatar-ann.png');
      File('${folder.path}/avatar-ann.png').writeAsStringSync('');
      expect(name(), 'avatar-ann (2).png');
      File('${folder.path}/avatar-ann (2).png').writeAsStringSync('');
      expect(name(), 'avatar-ann (3).png');
    });
  });

  test('cannot share on Linux, can elsewhere', () {
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(const AvatarExporter().canShare, isFalse);
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(const AvatarExporter().canShare, isTrue);
  });
}
