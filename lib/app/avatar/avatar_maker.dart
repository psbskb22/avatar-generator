import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:avatar_generator/app/avatar/avatar.dart';

/// A small random number generator (mulberry32) that gives the same
/// numbers from the same seed on every platform, the web included, so a
/// name makes the same avatar everywhere.
final class SeededRandom {
  SeededRandom(int seed) : _state = seed & 0xFFFFFFFF;

  /// Seeded from the clock and `dart:math`: different each time.
  factory SeededRandom.fresh() =>
      SeededRandom(math.Random().nextInt(0xFFFFFFFF));

  int _state;

  /// The next number, 0 to 2³² − 1.
  int nextUint32() {
    _state = (_state + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _state;
    t = imul32(t ^ (t >>> 15), t | 1);
    t ^= (t + imul32(t ^ (t >>> 7), t | 61)) & 0xFFFFFFFF;
    return (t ^ (t >>> 14)) & 0xFFFFFFFF;
  }

  /// A number from 0 up to, not including, [max].
  int nextInt(int max) => nextUint32() % max;

  /// Whether a [chance] in 1 comes up.
  bool chance(double chance) => nextUint32() / 0x100000000 < chance;

  /// One of [items].
  T pick<T>(List<T> items) => items[nextInt(items.length)];

  /// One of [weights]' keys, each as likely as its weight.
  T weighted<T>(Map<T, int> weights) {
    final total = weights.values.fold(0, (sum, w) => sum + w);
    var roll = nextInt(total);
    for (final MapEntry(:key, :value) in weights.entries) {
      if (roll < value) return key;
      roll -= value;
    }
    return weights.keys.last;
  }
}

/// `a × b` as 32-bit integers do it, exact on the web too (where Dart's
/// numbers are doubles and lose bits past 2⁵³).
int imul32(int a, int b) {
  final aHi = (a >>> 16) & 0xFFFF, aLo = a & 0xFFFF;
  final bHi = (b >>> 16) & 0xFFFF, bLo = b & 0xFFFF;
  final high = ((aHi * bLo + aLo * bHi) & 0xFFFF) << 16;
  return (aLo * bLo + high) & 0xFFFFFFFF;
}

/// The 32-bit FNV-1a hash of [name], trimmed, in lower case and with its
/// spaces collapsed, so "Ann  Lee " and "ann lee" are the same person.
int nameSeed(String name) {
  final normal = name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  var hash = 0x811C9DC5;
  for (final unit in normal.codeUnits) {
    hash = imul32(hash ^ unit, 0x01000193);
  }
  return hash;
}

/// A whole random avatar, its clothes in colours that are not all the same.
Avatar randomAvatar(SeededRandom random, {String name = ''}) {
  final topColor = random.pick(clothColors);
  var bottomColor = random.pick(clothColors);
  while (bottomColor == topColor) {
    bottomColor = random.pick(clothColors);
  }
  final hair = random.weighted({
    for (final style in HairStyle.values)
      style: style == HairStyle.bald ? 1 : 4,
  });
  return Avatar(
    name: name,
    body: random.pick(BodyShape.values),
    skin: random.pick(skinTones),
    eyes: random.pick(EyeStyle.values),
    eyeColor: random.pick(eyeColors),
    brows: random.weighted({
      for (final style in BrowStyle.values)
        style: style == BrowStyle.none ? 1 : 4,
    }),
    mouth: random.pick(MouthStyle.values),
    hair: hair,
    hairColor: random.weighted({
      // Natural colours more often than dyed ones.
      for (final (i, color) in hairColors.indexed) color: i < 8 ? 4 : 1,
    }),
    facialHair: random.chance(0.25)
        ? random.pick(FacialHair.values.sublist(1))
        : FacialHair.none,
    top: random.pick(TopStyle.values),
    topColor: topColor,
    bottom: random.pick(BottomStyle.values),
    bottomColor: bottomColor,
    shoes: random.pick(ShoeStyle.values),
    shoeColor: random.pick(clothColors),
    accessory: random.chance(0.5)
        ? random.pick(Accessory.values.sublist(1))
        : Accessory.none,
    accessoryColor: random.pick(clothColors),
    backdrop: random.pick(
      Backdrop.values.where((b) => b != Backdrop.none).toList(),
    ),
    backdropColor: random.pick(clothColors),
  );
}

/// The avatar [name] always makes, worked out on the device.
Avatar avatarFromName(String name) =>
    randomAvatar(SeededRandom(nameSeed(name)), name: name.trim());

/// Ready-made characters to start from.
const presetAvatars = <Avatar>[
  Avatar(
    name: 'Sunny',
    skin: Color(0xFFEFC3A0),
    eyes: EyeStyle.happy,
    eyeColor: Color(0xFF3D7CC9),
    mouth: MouthStyle.grin,
    hair: HairStyle.ponytail,
    hairColor: Color(0xFFE3BC6A),
    top: TopStyle.tshirt,
    topColor: Color(0xFFFDD835),
    bottom: BottomStyle.shorts,
    bottomColor: Color(0xFF1565C0),
    shoes: ShoeStyle.sneakers,
    shoeColor: Color(0xFFFAFAFA),
    accessory: Accessory.sunglasses,
    accessoryColor: Color(0xFF212121),
    backdrop: Backdrop.beach,
  ),
  Avatar(
    name: 'Kai',
    body: BodyShape.slim,
    skin: Color(0xFFC98E5B),
    eyes: EyeStyle.round,
    eyeColor: Color(0xFF5B3A1E),
    brows: BrowStyle.straight,
    mouth: MouthStyle.smirk,
    hair: HairStyle.swept,
    hairColor: Color(0xFF221B17),
    top: TopStyle.hoodie,
    topColor: Color(0xFF00897B),
    bottom: BottomStyle.trousers,
    bottomColor: Color(0xFF212121),
    shoes: ShoeStyle.sneakers,
    shoeColor: Color(0xFFE53935),
    accessory: Accessory.headphones,
    accessoryColor: Color(0xFFFAFAFA),
    backdrop: Backdrop.city,
  ),
  Avatar(
    name: 'Amara',
    skin: Color(0xFF6B3E22),
    eyes: EyeStyle.lashes,
    eyeColor: Color(0xFF5B3A1E),
    brows: BrowStyle.arched,
    mouth: MouthStyle.smile,
    hair: HairStyle.curly,
    hairColor: Color(0xFF221B17),
    top: TopStyle.tank,
    topColor: Color(0xFFD81B60),
    bottom: BottomStyle.skirt,
    bottomColor: Color(0xFFFDD835),
    shoes: ShoeStyle.flats,
    shoeColor: Color(0xFFD81B60),
    accessory: Accessory.glasses,
    accessoryColor: Color(0xFF6D4C41),
    backdrop: Backdrop.sunrise,
  ),
  Avatar(
    name: 'Bjorn',
    body: BodyShape.broad,
    skin: Color(0xFFF8DCC8),
    eyes: EyeStyle.sleepy,
    eyeColor: Color(0xFF7C8A96),
    brows: BrowStyle.thick,
    mouth: MouthStyle.flat,
    hair: HairStyle.bun,
    hairColor: Color(0xFFC2582B),
    facialHair: FacialHair.beard,
    top: TopStyle.longSleeve,
    topColor: Color(0xFF6D4C41),
    bottom: BottomStyle.trousers,
    bottomColor: Color(0xFF546E7A),
    shoes: ShoeStyle.boots,
    shoeColor: Color(0xFF6D4C41),
    accessory: Accessory.beanie,
    accessoryColor: Color(0xFFE53935),
    backdrop: Backdrop.park,
  ),
  Avatar(
    name: 'Mei',
    body: BodyShape.slim,
    skin: Color(0xFFEFC3A0),
    eyes: EyeStyle.wide,
    eyeColor: Color(0xFF5B3A1E),
    brows: BrowStyle.soft,
    mouth: MouthStyle.open,
    hair: HairStyle.bob,
    hairColor: Color(0xFF8A5CD6),
    top: TopStyle.longSleeve,
    topColor: Color(0xFFFAFAFA),
    bottom: BottomStyle.skirt,
    bottomColor: Color(0xFF3949AB),
    shoes: ShoeStyle.boots,
    shoeColor: Color(0xFF212121),
    accessory: Accessory.cap,
    accessoryColor: Color(0xFF3949AB),
    backdrop: Backdrop.night,
  ),
  Avatar(
    name: 'Omar',
    skin: Color(0xFFA86B3C),
    eyes: EyeStyle.happy,
    eyeColor: Color(0xFF8A6A2E),
    brows: BrowStyle.straight,
    mouth: MouthStyle.grin,
    hair: HairStyle.buzz,
    hairColor: Color(0xFF221B17),
    facialHair: FacialHair.stubble,
    top: TopStyle.tshirt,
    topColor: Color(0xFF43A047),
    bottom: BottomStyle.shorts,
    bottomColor: Color(0xFFF5DEB3),
    shoes: ShoeStyle.sneakers,
    shoeColor: Color(0xFF1E88E5),
    backdrop: Backdrop.ocean,
  ),
];
