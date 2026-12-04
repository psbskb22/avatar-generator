import 'dart:ui' show Color;

/// A choice of one part of the avatar, shown in the editor by [label].
abstract interface class AvatarOption {
  String get label;
}

/// How the avatar is drawn: smooth, or in big square pixels.
enum ArtStyle implements AvatarOption {
  cartoon('Cartoon'),
  pixel('Pixel');

  const ArtStyle(this.label);
  @override
  final String label;
}

/// How wide the shoulders, waist and limbs are.
enum BodyShape implements AvatarOption {
  slim('Slim'),
  regular('Regular'),
  broad('Broad');

  const BodyShape(this.label);
  @override
  final String label;
}

enum EyeStyle implements AvatarOption {
  round('Round'),
  happy('Happy'),
  sleepy('Sleepy'),
  wide('Wide'),
  lashes('Lashes');

  const EyeStyle(this.label);
  @override
  final String label;
}

enum BrowStyle implements AvatarOption {
  soft('Soft'),
  straight('Straight'),
  arched('Arched'),
  thick('Thick'),
  none('None');

  const BrowStyle(this.label);
  @override
  final String label;
}

enum MouthStyle implements AvatarOption {
  smile('Smile'),
  grin('Grin'),
  open('Open'),
  flat('Calm'),
  smirk('Smirk');

  const MouthStyle(this.label);
  @override
  final String label;
}

enum HairStyle implements AvatarOption {
  short('Short'),
  buzz('Buzz'),
  swept('Swept'),
  curly('Curly'),
  bob('Bob'),
  long('Long'),
  ponytail('Ponytail'),
  bun('Bun'),
  mohawk('Mohawk'),
  bald('Bald');

  const HairStyle(this.label);
  @override
  final String label;
}

enum FacialHair implements AvatarOption {
  none('None'),
  stubble('Stubble'),
  moustache('Moustache'),
  beard('Beard');

  const FacialHair(this.label);
  @override
  final String label;
}

enum TopStyle implements AvatarOption {
  tshirt('T-shirt'),
  tank('Tank top'),
  longSleeve('Long sleeve'),
  hoodie('Hoodie');

  const TopStyle(this.label);
  @override
  final String label;
}

enum BottomStyle implements AvatarOption {
  trousers('Trousers'),
  shorts('Shorts'),
  skirt('Skirt');

  const BottomStyle(this.label);
  @override
  final String label;
}

enum ShoeStyle implements AvatarOption {
  sneakers('Sneakers'),
  boots('Boots'),
  flats('Flats');

  const ShoeStyle(this.label);
  @override
  final String label;
}

enum Accessory implements AvatarOption {
  none('None'),
  glasses('Glasses'),
  sunglasses('Sunglasses'),
  cap('Cap'),
  beanie('Beanie'),
  headphones('Headphones');

  const Accessory(this.label);
  @override
  final String label;

  /// Whether it sits on top of the head, hiding the hair's top.
  bool get isHat => this == cap || this == beanie;
}

/// What is behind the avatar.
enum Backdrop implements AvatarOption {
  none('None'),
  solid('Colour'),
  sunrise('Sunrise'),
  ocean('Ocean'),
  mint('Mint'),
  night('Night'),
  park('Park'),
  beach('Beach'),
  city('City');

  const Backdrop(this.label);
  @override
  final String label;
}

/// Skin tones, light to dark.
const skinTones = <Color>[
  Color(0xFFF8DCC8),
  Color(0xFFEFC3A0),
  Color(0xFFE0AC7A),
  Color(0xFFC98E5B),
  Color(0xFFA86B3C),
  Color(0xFF8A5530),
  Color(0xFF6B3E22),
  Color(0xFF4A2A17),
];

const hairColors = <Color>[
  Color(0xFF221B17),
  Color(0xFF3B2416),
  Color(0xFF6A4128),
  Color(0xFF8E3B1F),
  Color(0xFFC2582B),
  Color(0xFFE3BC6A),
  Color(0xFFEFE4CF),
  Color(0xFFA8A39D),
  Color(0xFFF28AB2),
  Color(0xFF4F7BE0),
  Color(0xFF3FA66B),
  Color(0xFF8A5CD6),
];

const eyeColors = <Color>[
  Color(0xFF5B3A1E),
  Color(0xFF8A6A2E),
  Color(0xFF3E8E4E),
  Color(0xFF3D7CC9),
  Color(0xFF7C8A96),
  Color(0xFFB7791F),
  Color(0xFF7B55C7),
];

/// Colours for clothes, shoes, accessories and plain backdrops.
const clothColors = <Color>[
  Color(0xFFE53935),
  Color(0xFFFB8C00),
  Color(0xFFFDD835),
  Color(0xFF43A047),
  Color(0xFF00897B),
  Color(0xFF1E88E5),
  Color(0xFF1565C0),
  Color(0xFF3949AB),
  Color(0xFF8E24AA),
  Color(0xFFD81B60),
  Color(0xFF6D4C41),
  Color(0xFFF5DEB3),
  Color(0xFF546E7A),
  Color(0xFF9E9E9E),
  Color(0xFFFAFAFA),
  Color(0xFF212121),
];

/// A full-body avatar: its body, face, hair, clothes and backdrop, and the
/// [style] it is drawn in.
///
/// Immutable; [copyWith] makes a changed one. [toJson] and [Avatar.fromJson]
/// keep it on the device.
final class Avatar {
  const Avatar({
    this.id = '',
    this.name = '',
    this.style = ArtStyle.cartoon,
    this.body = BodyShape.regular,
    this.skin = const Color(0xFFE0AC7A),
    this.eyes = EyeStyle.round,
    this.eyeColor = const Color(0xFF5B3A1E),
    this.brows = BrowStyle.soft,
    this.mouth = MouthStyle.smile,
    this.hair = HairStyle.short,
    this.hairColor = const Color(0xFF3B2416),
    this.facialHair = FacialHair.none,
    this.top = TopStyle.tshirt,
    this.topColor = const Color(0xFF1E88E5),
    this.bottom = BottomStyle.trousers,
    this.bottomColor = const Color(0xFF1565C0),
    this.shoes = ShoeStyle.sneakers,
    this.shoeColor = const Color(0xFFFAFAFA),
    this.accessory = Accessory.none,
    this.accessoryColor = const Color(0xFF212121),
    this.backdrop = Backdrop.sunrise,
    this.backdropColor = const Color(0xFFFFE0B2),
  });

  /// Where it is kept; empty until it is saved.
  final String id;

  /// What it is called; may be empty.
  final String name;

  final ArtStyle style;
  final BodyShape body;
  final Color skin;
  final EyeStyle eyes;
  final Color eyeColor;
  final BrowStyle brows;
  final MouthStyle mouth;
  final HairStyle hair;
  final Color hairColor;
  final FacialHair facialHair;
  final TopStyle top;
  final Color topColor;
  final BottomStyle bottom;
  final Color bottomColor;
  final ShoeStyle shoes;
  final Color shoeColor;
  final Accessory accessory;
  final Color accessoryColor;
  final Backdrop backdrop;
  final Color backdropColor;

  /// A file name for an image of it, such as `avatar-ann-lee.png`.
  String fileName(String extension) {
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final short = slug.length > 40 ? slug.substring(0, 40) : slug;
    return short.isEmpty ? 'avatar.$extension' : 'avatar-$short.$extension';
  }

  Avatar copyWith({
    String? id,
    String? name,
    ArtStyle? style,
    BodyShape? body,
    Color? skin,
    EyeStyle? eyes,
    Color? eyeColor,
    BrowStyle? brows,
    MouthStyle? mouth,
    HairStyle? hair,
    Color? hairColor,
    FacialHair? facialHair,
    TopStyle? top,
    Color? topColor,
    BottomStyle? bottom,
    Color? bottomColor,
    ShoeStyle? shoes,
    Color? shoeColor,
    Accessory? accessory,
    Color? accessoryColor,
    Backdrop? backdrop,
    Color? backdropColor,
  }) => Avatar(
    id: id ?? this.id,
    name: name ?? this.name,
    style: style ?? this.style,
    body: body ?? this.body,
    skin: skin ?? this.skin,
    eyes: eyes ?? this.eyes,
    eyeColor: eyeColor ?? this.eyeColor,
    brows: brows ?? this.brows,
    mouth: mouth ?? this.mouth,
    hair: hair ?? this.hair,
    hairColor: hairColor ?? this.hairColor,
    facialHair: facialHair ?? this.facialHair,
    top: top ?? this.top,
    topColor: topColor ?? this.topColor,
    bottom: bottom ?? this.bottom,
    bottomColor: bottomColor ?? this.bottomColor,
    shoes: shoes ?? this.shoes,
    shoeColor: shoeColor ?? this.shoeColor,
    accessory: accessory ?? this.accessory,
    accessoryColor: accessoryColor ?? this.accessoryColor,
    backdrop: backdrop ?? this.backdrop,
    backdropColor: backdropColor ?? this.backdropColor,
  );

  /// [other]'s look with this one's [id], [name] and [style]: a new look
  /// that keeps what the person chose.
  Avatar newLook(Avatar other) =>
      other.copyWith(id: id, name: name, style: style);

  Map<String, Object> toJson() => {
    'v': 1,
    'id': id,
    'name': name,
    'style': style.name,
    'body': body.name,
    'skin': skin.toARGB32(),
    'eyes': eyes.name,
    'eyeColor': eyeColor.toARGB32(),
    'brows': brows.name,
    'mouth': mouth.name,
    'hair': hair.name,
    'hairColor': hairColor.toARGB32(),
    'facialHair': facialHair.name,
    'top': top.name,
    'topColor': topColor.toARGB32(),
    'bottom': bottom.name,
    'bottomColor': bottomColor.toARGB32(),
    'shoes': shoes.name,
    'shoeColor': shoeColor.toARGB32(),
    'accessory': accessory.name,
    'accessoryColor': accessoryColor.toARGB32(),
    'backdrop': backdrop.name,
    'backdropColor': backdropColor.toARGB32(),
  };

  /// Reads [toJson]'s shape. A value missing or not understood (from a
  /// newer app, say) keeps the default look's.
  factory Avatar.fromJson(Map<String, Object?> json) {
    const d = Avatar();
    T pick<T extends Enum>(List<T> values, String key, T fallback) {
      final name = json[key];
      for (final value in values) {
        if (value.name == name) return value;
      }
      return fallback;
    }

    Color color(String key, Color fallback) {
      final value = json[key];
      return value is int ? Color(value) : fallback;
    }

    String text(String key) => json[key] is String ? json[key] as String : '';

    return Avatar(
      id: text('id'),
      name: text('name'),
      style: pick(ArtStyle.values, 'style', d.style),
      body: pick(BodyShape.values, 'body', d.body),
      skin: color('skin', d.skin),
      eyes: pick(EyeStyle.values, 'eyes', d.eyes),
      eyeColor: color('eyeColor', d.eyeColor),
      brows: pick(BrowStyle.values, 'brows', d.brows),
      mouth: pick(MouthStyle.values, 'mouth', d.mouth),
      hair: pick(HairStyle.values, 'hair', d.hair),
      hairColor: color('hairColor', d.hairColor),
      facialHair: pick(FacialHair.values, 'facialHair', d.facialHair),
      top: pick(TopStyle.values, 'top', d.top),
      topColor: color('topColor', d.topColor),
      bottom: pick(BottomStyle.values, 'bottom', d.bottom),
      bottomColor: color('bottomColor', d.bottomColor),
      shoes: pick(ShoeStyle.values, 'shoes', d.shoes),
      shoeColor: color('shoeColor', d.shoeColor),
      accessory: pick(Accessory.values, 'accessory', d.accessory),
      accessoryColor: color('accessoryColor', d.accessoryColor),
      backdrop: pick(Backdrop.values, 'backdrop', d.backdrop),
      backdropColor: color('backdropColor', d.backdropColor),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is Avatar && _mapEquals(other.toJson(), toJson());

  @override
  int get hashCode => Object.hashAll(toJson().values);
}

bool _mapEquals(Map<String, Object> a, Map<String, Object> b) {
  if (a.length != b.length) return false;
  for (final entry in a.entries) {
    if (b[entry.key] != entry.value) return false;
  }
  return true;
}
