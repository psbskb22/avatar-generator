import 'dart:ui' as ui;

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/avatar/avatar_library.dart';
import 'package:avatar_generator/app/avatar/avatar_maker.dart';
import 'package:avatar_generator/app/di.dart';
import 'package:avatar_generator/app/export/avatar_exporter.dart';
import 'package:avatar_generator/app/gallery/gallery_view.dart';
import 'package:avatar_generator/app/rig/avatar_parts.dart';
import 'package:avatar_generator/app/rig/avatar_rig.dart';
import 'package:avatar_generator/app/rig/avatar_stage.dart';
import 'package:avatar_generator/app/rig/backdrop_painter.dart';
import 'package:avatar_generator/app/settings.dart';
import 'package:avatar_generator/app/studio/avatar_preview.dart';
import 'package:avatar_generator/app/studio/avatar_scene.dart';
import 'package:avatar_generator/app/studio/editor_panel.dart';
import 'package:avatar_generator/app/studio/export_dialog.dart';
import 'package:avatar_generator/app/studio/studio.dart';
import 'package:avatar_generator/app/studio/studio_view.dart';
import 'package:avatar_generator/app/widgets/avatar_picture.dart';
import 'package:avatar_generator/main.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoAlertDialog;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_di/just_di.dart';
import 'package:just_game_engine/just_game_engine.dart';
import 'package:material_ui/material_ui.dart';

import 'support/memory_storage.dart';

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

void main() {
  late SpriteAtlas atlas;
  late MemoryStorage storage;
  late AvatarLibrary library;
  late AppSettings settings;
  late Studio studio;
  late FakeExporter exporter;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    atlas = await buildAvatarAtlas();
  });

  setUp(() {
    storage = MemoryStorage();
    library = AvatarLibrary(storage: storage);
    settings = AppSettings(storage: storage);
    studio = Studio(library: library, avatar: presetAvatars.first);
    final renderer = AvatarRenderer(atlas);
    exporter = FakeExporter(renderer);
    registerDependencies(
      renderer: renderer,
      library: library,
      studio: studio,
      scene: const StillAvatarScene(),
      settings: settings,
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
    await tester.pumpWidget(const AvatarGeneratorApp());
    await tester.pumpAndSettle();
  }

  Future<void> press(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    bool control = false,
    bool shift = false,
  }) async {
    if (control) await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(key);
    if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    if (control) await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
  }

  group('layout', () {
    testWidgets('puts the editor beside the avatar on wide screens, its '
        'parts down the side', (tester) async {
      await show(tester, const Size(1280, 800));
      final preview = tester.getRect(find.byType(AvatarPreview));
      final editor = tester.getRect(find.byType(EditorPanel));
      expect(editor.left, greaterThan(preview.right));
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(find.text('Cheer'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('puts the editor under the avatar on phones, its parts in '
        'tabs', (tester) async {
      await show(tester, const Size(390, 844));
      final preview = tester.getRect(find.byType(AvatarPreview));
      final editor = tester.getRect(find.byType(EditorPanel));
      expect(editor.top, greaterThan(preview.bottom));
      expect(find.byType(TabBar), findsOneWidget);
      expect(find.byType(NavigationRail), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('fits a small phone with large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await show(tester, const Size(360, 640));
      expect(tester.takeException(), isNull);
    });

    testWidgets('keeps the side-by-side layout on a phone on its side, with '
        'tabs where a rail would not fit', (tester) async {
      await show(tester, const Size(844, 390));
      final preview = tester.getRect(find.byType(AvatarPreview));
      final editor = tester.getRect(find.byType(EditorPanel));
      expect(editor.left, greaterThan(preview.right));
      expect(find.byType(TabBar), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('stacks on a tablet held upright', (tester) async {
      await show(tester, const Size(768, 1024));
      final preview = tester.getRect(find.byType(AvatarPreview));
      final editor = tester.getRect(find.byType(EditorPanel));
      expect(editor.top, greaterThan(preview.bottom));
      expect(tester.takeException(), isNull);
    });

    testWidgets('fills a big desktop window', (tester) async {
      await show(tester, const Size(1920, 1080));
      final editor = tester.getRect(find.byType(EditorPanel));
      expect(editor.width, 540);
      expect(tester.takeException(), isNull);
    });
  });

  group('editing', () {
    testWidgets('changes the avatar from a picture of each choice, and '
        'undoes it', (tester) async {
      await show(tester, const Size(1280, 800));
      final before = studio.avatar.value;

      await tester.tap(find.text('Hair'));
      await tester.pumpAndSettle();
      // Each choice is a picture of the avatar wearing it.
      expect(
        find.descendant(
          of: find.byType(EditorPanel),
          matching: find.byType(AvatarPicture),
        ),
        findsNWidgets(HairStyle.values.length),
      );
      await tester.tap(find.text('Mohawk'));
      await tester.pump();
      expect(studio.avatar.value.hair, HairStyle.mohawk);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Hairstyle: Mohawk')),
        isSemantics(isSelected: true, isButton: true),
      );

      await tester.tap(find.byTooltip('Undo'));
      await tester.pump();
      expect(studio.avatar.value, before);

      await tester.tap(find.byTooltip('Surprise me'));
      await tester.pump();
      expect(studio.avatar.value.name, before.name);
      expect(studio.canUndo.value, isTrue);
      await finish(tester);
    });

    testWidgets('switches parts with the tabs on phones', (tester) async {
      await show(tester, const Size(390, 844));
      await tester.tap(find.text('Outfit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hoodie'));
      await tester.pump();
      expect(studio.avatar.value.top, TopStyle.hoodie);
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

    testWidgets('starts from a preset, keeping the name', (tester) async {
      await show(tester, const Size(1280, 800));
      final name = studio.avatar.value.name;
      await tester.tap(find.bySemanticsLabel('Start from Bjorn'));
      await tester.pump();
      expect(studio.avatar.value.name, name);
      expect(studio.avatar.value.body, presetAvatars[3].body);
      await finish(tester);
    });

    testWidgets('draws the avatar in pixels, the style kept for new looks', (
      tester,
    ) async {
      await show(tester, const Size(1280, 800));
      Finder backdropPainter() => find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is BackdropPainter,
      );
      expect(backdropPainter(), findsOneWidget);

      await tester.tap(find.bySemanticsLabel('Style: Pixel'));
      await tester.pump();
      expect(studio.avatar.value.style, ArtStyle.pixel);
      // The backdrop is drawn with the avatar, in the same squares.
      expect(backdropPainter(), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.tap(find.bySemanticsLabel('Start from Bjorn'));
      await tester.pump();
      expect(studio.avatar.value.style, ArtStyle.pixel);
      expect(studio.avatar.value.hair, presetAvatars[3].hair);

      await press(tester, LogicalKeyboardKey.keyP);
      expect(studio.avatar.value.style, ArtStyle.cartoon);
      expect(backdropPainter(), findsOneWidget);
      await finish(tester);
    });

    testWidgets('plays the move picked', (tester) async {
      await show(tester, const Size(1280, 800));
      await tester.tap(find.text('Dance'));
      await tester.pump();
      expect(studio.move.value.name, 'dance');
    });
  });

  group('keyboard', () {
    testWidgets('undoes and redoes, but not while typing', (tester) async {
      await show(tester, const Size(1280, 800));

      // In the name field, Ctrl+Z is the field's own.
      await tester.tap(find.byTooltip('Surprise me'));
      await tester.pump();
      final surprise = studio.avatar.value;
      await tester.showKeyboard(find.byType(TextField));
      await press(tester, LogicalKeyboardKey.keyZ, control: true);
      expect(studio.avatar.value, surprise);
      // Nor do keys of their own do anything while typing.
      await press(tester, LogicalKeyboardKey.keyR);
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

      await press(tester, LogicalKeyboardKey.keyZ, control: true);
      expect(studio.avatar.value, surprise);
      await press(tester, LogicalKeyboardKey.keyZ, control: true, shift: true);
      expect(studio.avatar.value.hair, hair);
      await press(tester, LogicalKeyboardKey.keyZ, control: true);
      await press(tester, LogicalKeyboardKey.keyY, control: true);
      expect(studio.avatar.value.hair, hair);

      // Not with a dialog open.
      await tester.tap(find.text('Export'));
      await tester.pumpAndSettle();
      await press(tester, LogicalKeyboardKey.keyZ, control: true);
      expect(studio.avatar.value.hair, hair);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await finish(tester);
    });

    testWidgets('saves, plays moves, surprises and opens the saved avatars', (
      tester,
    ) async {
      await show(tester, const Size(1280, 800));
      await press(tester, LogicalKeyboardKey.digit2);
      expect(studio.move.value, AvatarMove.wave);
      // Six moves: 7 is none of them.
      await press(tester, LogicalKeyboardKey.digit7);
      expect(studio.move.value, AvatarMove.wave);

      final before = studio.avatar.value;
      await press(tester, LogicalKeyboardKey.keyR);
      expect(studio.avatar.value, isNot(before));
      expect(studio.avatar.value.name, before.name);

      await press(tester, LogicalKeyboardKey.keyS, control: true);
      await tester.pumpAndSettle();
      expect(library.avatars.value, hasLength(1));
      expect(find.text('Saved to your avatars'), findsOneWidget);

      await press(tester, LogicalKeyboardKey.keyO, control: true);
      await tester.pumpAndSettle();
      expect(find.byType(GalleryView), findsOneWidget);
      // Not the studio's on another page.
      await press(tester, LogicalKeyboardKey.digit1);
      expect(studio.move.value, AvatarMove.wave);
      await finish(tester);
    });

    testWidgets('shows the shortcuts on a computer', (tester) async {
      await show(tester, const Size(1280, 800));
      expect(find.byTooltip('Undo (Ctrl+Z)'), findsOneWidget);
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keyboard shortcuts'));
      await tester.pumpAndSettle();
      expect(find.text('Save the avatar'), findsOneWidget);
      expect(find.text('Ctrl+S'), findsOneWidget);
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

    testWidgets('uses ⌘ on a Mac', (tester) async {
      await show(tester, const Size(1280, 800));
      expect(find.byTooltip('Undo (⌘Z)'), findsOneWidget);
      expect(find.byTooltip('Redo (⇧⌘Z)'), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));
  });

  group('appearance', () {
    testWidgets('switches to the dark theme, and remembers it', (tester) async {
      await show(tester, const Size(1280, 800));
      Brightness brightness() =>
          Theme.of(tester.element(find.byType(StudioView))).brightness;
      expect(brightness(), Brightness.light);

      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark theme'));
      await tester.pumpAndSettle();
      expect(brightness(), Brightness.dark);
      expect(storage.values[AppSettings.themeModeKey], 'dark');

      final again = AppSettings(storage: storage);
      await again.load();
      expect(again.themeMode.value, ThemeMode.dark);
    });

    testWidgets('says what the app is', (tester) async {
      await show(tester, const Size(1280, 800));
      await tester.tap(find.byTooltip('More'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('About'));
      await tester.pumpAndSettle();
      expect(find.text(appVersion), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
    });
  });

  group('saving and exporting', () {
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
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('Animation (GIF)'));
      // The preview plays, so it never settles.
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Head and shoulders'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      final (avatar, options) = exporter.made.single;
      expect(avatar, studio.avatar.value);
      expect(options.format, ExportFormat.gif);
      expect(options.framing, ExportFraming.portrait);
      expect(exporter.saved, hasLength(1));
      expect(find.text('Saved to the test'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      await finish(tester);
    });

    testWidgets('plays the animation it will make', (tester) async {
      await show(tester, const Size(1280, 800));
      await tester.tap(find.text('Export'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Animation (GIF)'));
      await tester.pump();

      double time() => tester
          .widget<AvatarPicture>(
            find.descendant(
              of: find.byType(ExportDialog),
              matching: find.byType(AvatarPicture),
            ),
          )
          .time;
      final first = time();
      await tester.pump(const Duration(milliseconds: 250));
      expect(time(), isNot(first));

      await tester.tap(find.text('Cancel'));
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('exports from a sheet on phones', (tester) async {
      await show(tester, const Size(390, 844));
      await tester.tap(find.text('Export'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      await tester.tap(find.widgetWithText(FilledButton, 'Save').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(exporter.saved, hasLength(1));
      expect(find.text('Saved to the test'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  });

  group('saved avatars', () {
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
      expect(find.text('Saved avatars (2)'), findsOneWidget);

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

    testWidgets('asks the way Apple’s systems do on an iPhone', (tester) async {
      await library.save(avatarFromName('Ann'));
      await show(tester, const Size(390, 844));
      await tester.tap(find.byTooltip('Saved avatars'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('More for Ann'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      await tester.tap(find.text('Delete').last);
      await tester.pumpAndSettle();
      expect(library.avatars.value, isEmpty);
      expect(find.text('No saved avatars yet'), findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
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
