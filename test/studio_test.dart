import 'dart:io';

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/avatar/avatar_library.dart';
import 'package:avatar_generator/app/avatar/avatar_maker.dart';
import 'package:avatar_generator/app/studio/studio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_storage/just_storage.dart';

void main() {
  late Directory folder;
  late FileStorage storage;
  late AvatarLibrary library;
  late Studio studio;
  final start = presetAvatars.first.copyWith(name: '');

  setUp(() {
    folder = Directory.systemTemp.createTempSync('studio_');
    storage = FileStorage(folder);
    library = AvatarLibrary(storage: storage);
    studio = Studio(library: library, avatar: start);
  });

  tearDown(() async {
    studio.dispose();
    library.dispose();
    await storage.dispose();
    folder.deleteSync(recursive: true);
  });

  test('undoes and redoes edits', () {
    expect(studio.canUndo.value, isFalse);
    studio.edit(start.copyWith(hair: HairStyle.bun));
    studio.edit(studio.avatar.value.copyWith(top: TopStyle.hoodie));
    expect(studio.canUndo.value, isTrue);

    studio.undo();
    expect(studio.avatar.value.top, start.top);
    expect(studio.avatar.value.hair, HairStyle.bun);
    expect(studio.canRedo.value, isTrue);
    studio.undo();
    expect(studio.avatar.value, start);
    expect(studio.canUndo.value, isFalse);

    studio.redo();
    studio.redo();
    expect(studio.avatar.value.top, TopStyle.hoodie);
    expect(studio.canRedo.value, isFalse);

    studio.undo();
    studio.edit(start.copyWith(eyes: EyeStyle.wide));
    expect(studio.canRedo.value, isFalse, reason: 'a new edit forgets redo');
  });

  test('takes back a whole typed name in one undo', () {
    for (final name in ['A', 'Ad', 'Ada']) {
      studio.rename(name);
    }
    expect(studio.avatar.value.name, 'Ada');
    studio.undo();
    expect(studio.avatar.value.name, '');
    expect(studio.canUndo.value, isFalse);
  });

  test('makes the look a name gives, with that name', () {
    studio.fromName('  Ada Lovelace ');
    final expected = avatarFromName('Ada Lovelace');
    expect(studio.avatar.value, expected);
    studio.fromName('   ');
    expect(studio.avatar.value, expected);
  });

  test('keeps the style for new looks, and switches it', () {
    studio.switchStyle();
    expect(studio.avatar.value.style, ArtStyle.pixel);
    studio.randomise();
    expect(studio.avatar.value.style, ArtStyle.pixel);
    studio.fromName('Ada');
    expect(studio.avatar.value.style, ArtStyle.pixel);
    studio.usePreset(presetAvatars[2]);
    expect(studio.avatar.value.style, ArtStyle.pixel);
    expect(studio.avatar.value.hair, presetAvatars[2].hair);
    studio.switchStyle();
    expect(studio.avatar.value.style, ArtStyle.cartoon);
    studio.undo();
    expect(studio.avatar.value.style, ArtStyle.pixel);
  });

  test('randomises the look, keeping the name', () {
    studio.rename('Kim');
    studio.randomise();
    expect(studio.avatar.value.name, 'Kim');
  });

  test('takes a preset’s look, and its name when there is none', () {
    final kai = presetAvatars[1];
    studio.usePreset(kai);
    expect(studio.avatar.value, kai);
    studio.rename('Mine');
    studio.usePreset(presetAvatars[2]);
    expect(studio.avatar.value.name, 'Mine');
  });

  test('saves into the library, and knows when it is saved', () async {
    expect(studio.isSaved.value, isFalse);
    expect(studio.hasUnsavedWork, isTrue);
    final kept = await studio.save();
    expect(kept.id, isNotEmpty);
    expect(studio.avatar.value.id, kept.id);
    expect(studio.isSaved.value, isTrue);
    expect(studio.hasUnsavedWork, isFalse);

    studio.edit(studio.avatar.value.copyWith(hair: HairStyle.mohawk));
    expect(studio.isSaved.value, isFalse);
    expect(studio.hasUnsavedWork, isTrue);

    // Undoing to before the first save and saving again changes the same
    // saved avatar.
    studio.undo();
    await studio.save();
    expect(library.avatars.value, hasLength(1));
  });

  test('opening or starting one forgets the edits', () async {
    studio.edit(start.copyWith(hair: HairStyle.bob));
    final other = await library.save(avatarFromName('Other'));
    studio.open(other);
    expect(studio.avatar.value, other);
    expect(studio.canUndo.value, isFalse);
    expect(studio.hasUnsavedWork, isFalse);

    studio.startNew();
    expect(studio.avatar.value.id, isEmpty);
    expect(studio.hasUnsavedWork, isFalse, reason: 'nothing done to it yet');
  });

  test('remembers the avatar for next time', () async {
    studio.edit(start.copyWith(hair: HairStyle.curly));
    studio.dispose();
    expect((await library.readCurrent())?.hair, HairStyle.curly);
    // The tear-down disposes it again.
    studio = Studio(library: library, avatar: start);
  });
}
