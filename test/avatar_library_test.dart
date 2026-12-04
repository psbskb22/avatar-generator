import 'dart:io';

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/avatar/avatar_library.dart';
import 'package:avatar_generator/app/avatar/avatar_maker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_storage/just_storage.dart';

void main() {
  late Directory folder;
  late FileStorage storage;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('avatar_library_');
    storage = FileStorage(folder);
  });

  tearDown(() async {
    await storage.dispose();
    folder.deleteSync(recursive: true);
  });

  test('saves, newest first, and reads them back', () async {
    final library = AvatarLibrary(storage: storage);
    final ann = await library.save(avatarFromName('Ann'));
    final bob = await library.save(avatarFromName('Bob'));
    expect(ann.id, isNotEmpty);
    expect(bob.id, isNot(ann.id));
    expect(library.avatars.value, [bob, ann]);

    final again = AvatarLibrary(storage: storage);
    await again.load();
    expect(again.avatars.value, [bob, ann]);
    expect(again.find(ann.id), ann);
  });

  test('saving one it has replaces it and moves it to the front', () async {
    final library = AvatarLibrary(storage: storage);
    final ann = await library.save(avatarFromName('Ann'));
    await library.save(avatarFromName('Bob'));
    final changed = await library.save(ann.copyWith(hair: HairStyle.mohawk));
    expect(changed.id, ann.id);
    expect(library.avatars.value, hasLength(2));
    expect(library.avatars.value.first.hair, HairStyle.mohawk);
  });

  test('deletes', () async {
    final library = AvatarLibrary(storage: storage);
    final ann = await library.save(avatarFromName('Ann'));
    final bob = await library.save(avatarFromName('Bob'));
    await library.delete(ann.id);
    expect(library.avatars.value, [bob]);
    final again = AvatarLibrary(storage: storage);
    await again.load();
    expect(again.avatars.value, [bob]);
  });

  test('remembers the avatar in the editor', () async {
    final library = AvatarLibrary(storage: storage);
    expect(await library.readCurrent(), isNull);
    final avatar = avatarFromName('Cy');
    await library.writeCurrent(avatar);
    expect(await AvatarLibrary(storage: storage).readCurrent(), avatar);
  });

  test('starts empty when what is kept cannot be read', () async {
    await storage.write(AvatarLibrary.avatarsKey, '{not json');
    await storage.write(AvatarLibrary.currentKey, '[1, 2]');
    final library = AvatarLibrary(storage: storage);
    await library.load();
    expect(library.avatars.value, isEmpty);
    expect(await library.readCurrent(), isNull);
  });
}
