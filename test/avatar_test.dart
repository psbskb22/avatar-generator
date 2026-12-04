import 'dart:convert';
import 'dart:ui';

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/avatar/avatar_maker.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Avatar', () {
    test('comes back the same from JSON', () {
      for (var seed = 0; seed < 50; seed++) {
        final avatar = randomAvatar(SeededRandom(seed), name: 'Person $seed')
            .copyWith(
              id: 'id-$seed',
              style: ArtStyle.values[seed % ArtStyle.values.length],
            );
        final json = jsonDecode(jsonEncode(avatar.toJson()));
        expect(Avatar.fromJson(json as Map<String, Object?>), avatar);
      }
    });

    test('keeps the default for what it cannot read', () {
      final avatar = Avatar.fromJson({
        'name': 'Zed',
        'hair': 'antennae',
        'skin': 'pink',
        'top': 'hoodie',
        'topColor': 0xFF00FF00,
      });
      const d = Avatar();
      expect(avatar.name, 'Zed');
      expect(avatar.hair, d.hair);
      expect(avatar.skin, d.skin);
      expect(avatar.top, TopStyle.hoodie);
      expect(avatar.topColor, const Color(0xFF00FF00));
      expect(avatar.id, '');
    });

    test('names its files after its name', () {
      expect(
        const Avatar(name: 'Ann Lee!').fileName('png'),
        'avatar-ann-lee.png',
      );
      expect(const Avatar(name: '  ').fileName('gif'), 'avatar.gif');
      expect(Avatar(name: 'x' * 60).fileName('png'), 'avatar-${'x' * 40}.png');
    });

    test('a new look keeps its own id, name and style', () {
      const mine = Avatar(id: 'a', name: 'Mine', style: ArtStyle.pixel);
      final look = presetAvatars.last;
      final result = mine.newLook(look);
      expect(result.id, 'a');
      expect(result.name, 'Mine');
      expect(result.style, ArtStyle.pixel);
      expect(
        result.copyWith(id: look.id, name: look.name, style: look.style),
        look,
      );
    });

    test('is drawn as a cartoon unless it says otherwise', () {
      expect(Avatar.fromJson(const {'name': 'Old'}).style, ArtStyle.cartoon);
      const pixel = Avatar(style: ArtStyle.pixel);
      expect(Avatar.fromJson(pixel.toJson()).style, ArtStyle.pixel);
      expect(pixel, isNot(const Avatar()));
    });
  });

  group('SeededRandom', () {
    test('gives mulberry32’s numbers', () {
      final one = SeededRandom(1);
      expect(
        [one.nextUint32(), one.nextUint32(), one.nextUint32()],
        [2693262067, 11749833, 2265367787],
      );
      final big = SeededRandom(0xDEADBEEF);
      expect(
        [big.nextUint32(), big.nextUint32(), big.nextUint32()],
        [4043151706, 1147597007, 3315858022],
      );
    });

    test('multiplies as 32-bit integers do', () {
      expect(imul32(0xFFFFFFFF, 0xFFFFFFFF), 1);
      expect(
        imul32(0x12345678, 0x9ABCDEF0),
        (0x12345678 * 0x9ABCDEF0) & 0xFFFFFFFF,
      );
    });
  });

  group('names', () {
    test('hash with FNV-1a, ignoring case and extra spaces', () {
      expect(nameSeed(''), 0x811C9DC5);
      expect(nameSeed('a'), 0xE40C292C);
      expect(nameSeed('ann lee'), 3721018986);
      expect(nameSeed('  Ann   LEE '), nameSeed('ann lee'));
    });

    test('always make the same avatar', () {
      final first = avatarFromName('Ada Lovelace');
      expect(
        avatarFromName('ada  lovelace'),
        first.copyWith(name: 'ada  lovelace'),
      );
      expect(first.name, 'Ada Lovelace');
      expect(
        avatarFromName('Grace Hopper'),
        isNot(first.copyWith(name: 'Grace Hopper')),
      );
    });
  });

  test('random avatars wear two colours and have a backdrop', () {
    for (var seed = 0; seed < 200; seed++) {
      final avatar = randomAvatar(SeededRandom(seed));
      expect(avatar.topColor, isNot(avatar.bottomColor));
      expect(avatar.backdrop, isNot(Backdrop.none));
    }
  });

  test('presets have names and look different', () {
    expect(presetAvatars.map((a) => a.name), everyElement(isNotEmpty));
    final looks = {
      for (final preset in presetAvatars)
        jsonEncode(preset.copyWith(name: '').toJson()),
    };
    expect(looks, hasLength(presetAvatars.length));
  });
}
