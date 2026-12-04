import 'dart:async';
import 'dart:ui' as ui;

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/avatar/avatar_library.dart';
import 'package:avatar_generator/app/avatar/avatar_maker.dart';
import 'package:avatar_generator/app/di.dart';
import 'package:avatar_generator/app/export/avatar_exporter.dart';
import 'package:avatar_generator/app/gallery/gallery_view.dart';
import 'package:avatar_generator/app/rig/avatar_parts.dart';
import 'package:avatar_generator/app/rig/avatar_stage.dart';
import 'package:avatar_generator/app/studio/avatar_preview.dart';
import 'package:avatar_generator/app/studio/avatar_scene.dart';
import 'package:avatar_generator/app/studio/editor_panel.dart';
import 'package:avatar_generator/app/studio/studio.dart';
import 'package:avatar_generator/app/studio/studio_view.dart';
import 'package:avatar_generator/app/theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_di/just_di.dart';
import 'package:just_game_engine/just_game_engine.dart';
import 'package:just_storage/just_storage.dart';
import 'package:material_ui/material_ui.dart';

/// Records what it is asked to make and save, and makes nothing.
class FakeExporter extends AvatarExporter {
  FakeExporter(super.renderer);

  final made = <(Avatar, ExportOptions)>[];
  final saved = <ExportFile>[];

  @override
  bool get canShare => true;

  @override
  Future<ExportFile> make(
    Avatar avatar,
    ExportOptions options, {
    void Function(double done)? onProgress,
  }) async {
    made.add((avatar, options));
    onProgress?.call(1);
    return ExportFile(Uint8List(4), 'fake.png', 'image/png');
  }

  @override
  Future<String> save(ExportFile file) async {
    saved.add(file);
    return 'Saved to the test';
  }
}

/// Keeps values in memory: real files never finish in widget tests' fake
/// time.
class MemoryStorage extends JustKeyValueStorage {
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);

  @override
  Future<void> clear() async => values.clear();

  @override
  Future<bool> containsKey(String key) async => values.containsKey(key);

  @override
  Future<Map<String, String>> readAll() async => Map.of(values);

  @override
  Stream<String?> watch(String key) => const Stream.empty();

  @override
  Stream<StorageChange> get changes => const Stream.empty();
}

void main() {
  late SpriteAtlas atlas;
  late MemoryStorage storage;
  late AvatarLibrary library;
  late Studio studio;
  late FakeExporter exporter;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    atlas = await buildAvatarAtlas();
  });

  setUp(() {
    storage = MemoryStorage();
    library = AvatarLibrary(storage: storage);
    studio = Studio(library: library, avatar: presetAvatars.first);
    final renderer = AvatarRenderer(atlas);
    exporter = FakeExporter(renderer);
    registerDependencies(
      renderer: renderer,
      library: library,
      studio: studio,
      scene: const StillAvatarScene(),
      exporter: exporter,
    );
  });

  tearDown(JustDi.reset);

  /// Lets the editor write down the open avatar, which it does a moment
  /// after a change.
  Future<void> finish(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 1));

  Future<void> show(WidgetTester tester, Size size) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const StudioView(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('puts the editor beside the avatar on wide screens', (
    tester,
  ) async {
    await show(tester, const Size(1280, 800));
    final preview = tester.getRect(find.byType(AvatarPreview));
    final editor = tester.getRect(find.byType(EditorPanel));
    expect(editor.left, greaterThan(preview.right));
    expect(find.text('Cheer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('puts the editor under the avatar on phones', (tester) async {
    await show(tester, const Size(390, 844));
    final preview = tester.getRect(find.byType(AvatarPreview));
    final editor = tester.getRect(find.byType(EditorPanel));
    expect(editor.top, greaterThan(preview.bottom));
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the side-by-side layout on a phone on its side', (
    tester,
  ) async {
    await show(tester, const Size(844, 390));
    final preview = tester.getRect(find.byType(AvatarPreview));
    final editor = tester.getRect(find.byType(EditorPanel));
    expect(editor.left, greaterThan(preview.right));
    expect(tester.takeException(), isNull);
  });

  testWidgets('changes the avatar, and undoes it', (tester) async {
    await show(tester, const Size(1280, 800));
    final before = studio.avatar.value;

    await tester.tap(find.text('Hair'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mohawk'));
    await tester.pump();
    expect(studio.avatar.value.hair, HairStyle.mohawk);

    await tester.tap(find.byTooltip('Undo'));
    await tester.pump();
    expect(studio.avatar.value, before);

    await tester.tap(find.byTooltip('Surprise me'));
    await tester.pump();
    expect(studio.avatar.value.name, before.name);
    expect(studio.canUndo.value, isTrue);
    await finish(tester);
  });

  testWidgets('undoes and redoes from the keyboard, but not while typing', (
    tester,
  ) async {
    await show(tester, const Size(1280, 800));

    Future<void> press(LogicalKeyboardKey key, {bool shift = false}) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(key);
      if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pump();
    }

    // In the name field, Ctrl+Z is the field's own.
    await tester.tap(find.byTooltip('Surprise me'));
    await tester.pump();
    final surprise = studio.avatar.value;
    await tester.showKeyboard(find.byType(TextField));
    await press(LogicalKeyboardKey.keyZ);
    expect(studio.avatar.value, surprise);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();

    await tester.tap(find.text('Hair'));
    await tester.pumpAndSettle();
    final hair = surprise.hair == HairStyle.mohawk
        ? HairStyle.bun
        : HairStyle.mohawk;
    await tester.tap(find.text(hair.label));
    await tester.pump();

    await press(LogicalKeyboardKey.keyZ);
    expect(studio.avatar.value, surprise);
    await press(LogicalKeyboardKey.keyZ, shift: true);
    expect(studio.avatar.value.hair, hair);
    await press(LogicalKeyboardKey.keyZ);
    await press(LogicalKeyboardKey.keyY);
    expect(studio.avatar.value.hair, hair);

    // Not with a dialog open.
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    await press(LogicalKeyboardKey.keyZ);
    expect(studio.avatar.value.hair, hair);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await finish(tester);
  });

  testWidgets('makes an avatar from a name', (tester) async {
    await show(tester, const Size(1280, 800));
    await tester.enterText(find.byType(TextField), 'Grace Hopper');
    await tester.tap(find.text('Make from name'));
    await tester.pump();
    expect(studio.avatar.value, avatarFromName('Grace Hopper'));
    expect(find.text('Grace Hopper'), findsWidgets);
    await finish(tester);
  });

  testWidgets('plays the move picked', (tester) async {
    await show(tester, const Size(1280, 800));
    await tester.tap(find.text('Dance'));
    await tester.pump();
    expect(studio.move.value.name, 'dance');
  });

  testWidgets('saves to the library', (tester) async {
    await show(tester, const Size(1280, 800));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(library.avatars.value, hasLength(1));
    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('Saved to your avatars'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('exports what the dialog asks for', (tester) async {
    await show(tester, const Size(1280, 800));
    await tester.tap(find.text('Export'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Animation (GIF)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Head and shoulders'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
    await tester.pumpAndSettle();

    final (avatar, options) = exporter.made.single;
    expect(avatar, studio.avatar.value);
    expect(options.format, ExportFormat.gif);
    expect(options.framing, ExportFraming.portrait);
    expect(exporter.saved, hasLength(1));
    expect(find.text('Saved to the test'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    await finish(tester);
  });

  testWidgets('opens, duplicates and deletes saved avatars', (tester) async {
    final kept = await library.save(avatarFromName('Ann'));
    await show(tester, const Size(1280, 800));
    await tester.tap(find.byTooltip('Saved avatars'));
    await tester.pumpAndSettle();
    expect(find.byType(GalleryView), findsOneWidget);
    expect(find.text('Ann'), findsOneWidget);

    await tester.tap(find.byTooltip('More for Ann'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Duplicate'));
    await tester.pumpAndSettle();
    expect(find.text('Ann (copy)'), findsOneWidget);

    await tester.tap(find.byTooltip('More for Ann (copy)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Ann (copy)'), findsNothing);

    // The open avatar was never changed, so opening another asks nothing.
    studio.open(studio.avatar.value);
    await tester.tap(find.text('Ann'));
    await tester.pumpAndSettle();
    expect(find.byType(GalleryView), findsNothing);
    expect(studio.avatar.value, kept);
    await finish(tester);
  });

  testWidgets('asks before leaving changes unsaved', (tester) async {
    await library.save(avatarFromName('Ann'));
    await show(tester, const Size(1280, 800));
    await tester.tap(find.byTooltip('Surprise me'));
    await tester.pump();
    await tester.tap(find.byTooltip('Saved avatars'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New avatar'));
    await tester.pumpAndSettle();
    expect(find.text('Save this avatar first?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(GalleryView), findsOneWidget);

    await tester.tap(find.text('New avatar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(GalleryView), findsNothing);
    expect(studio.avatar.value.id, isEmpty);
    expect(studio.canUndo.value, isFalse);
    await finish(tester);
  });

  test('the still scene draws the avatar', () async {
    // What tests show in place of the engine is a real picture.
    final recorder = ui.PictureRecorder();
    AvatarRenderer(atlas)
        .paint(Canvas(recorder), const Size(100, 150), presetAvatars.first);
    final image = await recorder.endRecording().toImage(100, 150);
    expect(image.width, 100);
  });
}
