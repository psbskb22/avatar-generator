import 'dart:async';

import 'package:avatar_generator/app/avatar/avatar_store.dart';
import 'package:avatar_generator/app/avatar/avatar_styles.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

void main() {
  late FakeDiceBearApi api;
  late AvatarStore store;

  setUp(() {
    api = FakeDiceBearApi();
    store = AvatarStore(api: api);
  });
  tearDown(() => store.dispose());

  test('starts loading, in the first style, with no name', () {
    expect(store.state.value, isA<AvatarLoading>());
    expect(store.style.value, avatarStyles.first);
    expect(store.name, '');
  });

  test('shows the avatar for the trimmed name and chosen style', () async {
    await store.generate(name: '  Ann Lee ', style: 'micah');

    expect(api.calls, [('micah', 'Ann Lee')]);
    final avatar = (store.state.value as AvatarReady).avatar;
    expect(avatar.name, 'Ann Lee');
    expect(avatar.style, 'micah');
    expect(
      avatar.credit.toString(),
      'Adventurer by Lisa Wischofsky, CC BY 4.0',
    );
  });

  test('keeps the name when only the style changes, and the reverse', () async {
    await store.generate(name: 'Ann');
    await store.generate(style: 'bottts');
    await store.generate(name: 'Bo');
    expect(api.calls, [
      (avatarStyles.first, 'Ann'),
      ('bottts', 'Ann'),
      ('bottts', 'Bo'),
    ]);
  });

  test('says what went wrong when the avatar does not load', () async {
    api.handler = (_, _) async => throw Exception('offline');
    await store.generate(name: 'Ann');
    expect(
      (store.state.value as AvatarFailed).message,
      contains('Could not load the avatar'),
    );

    api.handler = (_, _) async => sampleSvg();
    await store.generate();
    expect(store.state.value, isA<AvatarReady>());
  });

  test(
    'shows only the newest request when answers arrive out of order',
    () async {
      final slow = Completer<String>();
      api.handler = (style, _) => style == 'micah'
          ? slow.future
          : Future.value(sampleSvg(fill: '#000'));

      final first = store.generate(style: 'micah');
      await store.generate(style: 'bottts');
      slow.complete(sampleSvg(fill: '#fff'));
      await first;

      final avatar = (store.state.value as AvatarReady).avatar;
      expect(avatar.style, 'bottts');
      expect(avatar.svg, contains('#000'));
    },
  );

  test('ignores an answer that arrives after dispose', () async {
    final slow = Completer<String>();
    final api = FakeDiceBearApi((_, _) => slow.future);
    final store = AvatarStore(api: api);
    final pending = store.generate();
    store.dispose();
    slow.complete(sampleSvg());
    await pending; // Would throw if it set a disposed signal.
  });

  group('Avatar.fileName', () {
    Avatar named(String name) =>
        Avatar(name: name, style: 'pixel-art', svg: '');

    test('is made from the name', () {
      expect(named('Tom & Jerry!').fileName, 'avatar-tom-jerry.png');
    });

    test('uses the style when there is no name', () {
      expect(named('').fileName, 'avatar-pixel-art.png');
    });

    test('falls back to "avatar" for names with no letters or digits', () {
      expect(named('🙂 ✨').fileName, 'avatar.png');
    });

    test('is at most 40 characters before the extension', () {
      expect(named('a' * 100).fileName, 'avatar-${'a' * 40}.png');
    });
  });
}
