import 'dart:convert';
import 'dart:math' as math;

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:avatar_generator/app/rig/avatar_parts.dart';
import 'package:just_game_engine/just_game_engine.dart';

/// What the avatar does.
enum AvatarMove {
  idle('Idle'),
  walk('Walk'),
  run('Run'),
  wave('Wave'),
  nod('Nod'),
  dance('Dance'),
  jump('Jump'),
  cheer('Cheer');

  const AvatarMove(this.label);
  final String label;

  /// How fast the ground goes by while it moves, units a second.
  double get groundSpeed => switch (this) {
    walk => 90,
    run => 260,
    _ => 0,
  };

  /// How long one loop of it lasts.
  double get seconds => avatarClips[name]!.duration;
}

/// What colours a slot's picture.
enum _Tint { none, skin, hair, eyes, top, bottom, shoes, accessory }

final class _Slot {
  const _Slot(
    this.name,
    this.bone,
    this.tint,
    this.parts, {
    this.mirror = false,
  });
  final String name;
  final String bone;
  final _Tint tint;
  final List<String> parts;

  /// Whether its pictures are flipped: the left side's hand and shoe.
  final bool mirror;
}

const _eyeStyles = ['round', 'happy', 'sleepy', 'wide', 'lashes'];

/// The slots, first drawn first: what is behind, then what is in front.
final List<_Slot> _slots = [
  const _Slot('shadow', 'shadow', _Tint.none, ['shadow']),
  const _Slot('hairBack', 'head', _Tint.hair, [
    'hair_back_long',
    'hair_back_bob',
    'hair_back_curly',
    'hair_back_ponytail',
    'hair_back_bun',
  ]),
  const _Slot('hood', 'chest', _Tint.top, ['hood_back']),
  for (final side in ['R', 'L']) ...[
    _Slot('thighSkin.$side', 'thigh.$side', _Tint.skin, const ['skin_thigh']),
    _Slot('shinSkin.$side', 'shin.$side', _Tint.skin, const ['skin_shin']),
  ],
  for (final side in ['R', 'L'])
    _Slot('shoe.$side', 'foot.$side', _Tint.shoes, const [
      'shoe_sneakers',
      'shoe_boots',
      'shoe_flats',
    ], mirror: side == 'L'),
  for (final side in ['R', 'L']) ...[
    _Slot('pantsShin.$side', 'shin.$side', _Tint.bottom, const ['pants_shin']),
    _Slot('pantsThigh.$side', 'thigh.$side', _Tint.bottom, const [
      'pants_thigh',
      'shorts_thigh',
    ]),
  ],
  const _Slot('bottom', 'hips', _Tint.bottom, ['pants_hips', 'skirt']),
  const _Slot('neck', 'neck', _Tint.skin, ['skin_neck']),
  const _Slot('body', 'chest', _Tint.skin, ['skin_torso']),
  _Slot('top', 'chest', _Tint.top, [
    for (final style in TopStyle.values) 'top_${style.name}',
  ]),
  for (final side in ['R', 'L']) ...[
    _Slot('upperArm.$side', 'upperArm.$side', _Tint.skin, const [
      'skin_upperarm',
    ]),
    _Slot('sleeveUpper.$side', 'upperArm.$side', _Tint.top, const [
      'sleeve_short',
      'sleeve_long_upper',
    ]),
    _Slot('foreArm.$side', 'foreArm.$side', _Tint.skin, const ['skin_forearm']),
    _Slot('sleeveLower.$side', 'foreArm.$side', _Tint.top, const [
      'sleeve_long_lower',
    ]),
    _Slot('hand.$side', 'hand.$side', _Tint.skin, const [
      'skin_hand',
    ], mirror: side == 'L'),
  ],
  const _Slot('head', 'head', _Tint.skin, ['skin_head']),
  const _Slot('facialHair', 'head', _Tint.hair, [
    'beard_beard',
    'beard_stubble',
    'beard_moustache',
  ]),
  _Slot('mouth', 'head', _Tint.none, [
    for (final style in MouthStyle.values) 'mouth_${style.name}',
  ]),
  _Slot('eyeWhites', 'head', _Tint.none, [
    for (final style in _eyeStyles)
      if (style != 'happy') 'eyes_${style}_white',
  ]),
  _Slot('irises', 'head', _Tint.eyes, [
    for (final style in _eyeStyles)
      if (style != 'happy') 'eyes_${style}_iris',
  ]),
  _Slot('eyeShine', 'head', _Tint.none, [
    for (final style in _eyeStyles) 'eyes_${style}_shine',
  ]),
  const _Slot('lids', 'head', _Tint.skin, ['lids']),
  _Slot('brows', 'head', _Tint.hair, [
    for (final style in BrowStyle.values)
      if (style != BrowStyle.none) 'brows_${style.name}',
  ]),
  _Slot('hairFront', 'head', _Tint.hair, [
    for (final style in HairStyle.values)
      if (style != HairStyle.bald) 'hair_front_${style.name}',
  ]),
  _Slot('accessory', 'head', _Tint.accessory, [
    for (final item in Accessory.values)
      if (item != Accessory.none) 'acc_${item.name}',
  ]),
];

/// The slot names, in drawing order.
List<String> get avatarSlotNames => [for (final slot in _slots) slot.name];

/// Every part name a slot can show, by slot.
Map<String, List<String>> get avatarSlotParts => {
  for (final slot in _slots) slot.name: slot.parts,
};

/// The skeleton file for [shape]: the name the engine loads it by.
String skeletonPathFor(BodyShape shape) =>
    'avatar_${shape.name}.skeleton2d.json';

/// The body shape a [skeletonPathFor] path names.
BodyShape shapeOfSkeletonPath(String path) => BodyShape.values.firstWhere(
  (shape) => skeletonPathFor(shape) == path,
  orElse: () => BodyShape.regular,
);

/// The animator graph's name.
const avatarAnimatorPath = 'avatar.animator.json';

final class _Build {
  const _Build(this.shoulder, this.hip, this.torso, this.limb);

  /// Half the distance between the shoulders' and the hips' joints.
  final double shoulder, hip;

  /// How much wider than the regular body the torso and limbs are.
  final double torso, limb;
}

const _builds = {
  BodyShape.slim: _Build(42, 16, 0.88, 0.86),
  BodyShape.regular: _Build(47, 19, 1, 1),
  BodyShape.broad: _Build(54, 22, 1.15, 1.14),
};

/// Parts that get wider with the torso; the limbs' get wider with [_Build.limb].
const _torsoParts = {
  'skin_torso',
  'top_tshirt',
  'top_tank',
  'top_longSleeve',
  'top_hoodie',
  'pants_hips',
  'skirt',
  'hood_back',
};
const _limbParts = {
  'skin_upperarm',
  'skin_forearm',
  'skin_thigh',
  'skin_shin',
  'sleeve_short',
  'sleeve_long_upper',
  'sleeve_long_lower',
  'pants_thigh',
  'pants_shin',
  'shorts_thigh',
};

/// The avatar's skeleton for [shape]: bones in skeleton units (the avatar
/// is about 440 tall, its feet at y 0, +y down), every slot with every part
/// it can show, and its moves. Which parts show, and in what colours, is
/// the [AvatarLookSystem]'s to say.
Skeleton2DFile avatarSkeleton(BodyShape shape) {
  final build = _builds[shape]!;
  final parts = {for (final part in allAvatarParts) part.name: part};
  Bone2D bone(String name, String parent, double x, double y) =>
      Bone2D(name: name, parent: parent, x: x, y: y);
  final setup = avatarAttachments(const Avatar());
  return Skeleton2DFile(
    atlas: avatarAtlasPath,
    bones: [
      const Bone2D(name: 'base'),
      bone('shadow', 'base', 0, 0),
      bone('root', 'base', 0, 0),
      bone('hips', 'root', 0, -178),
      bone('spine', 'hips', 0, -15),
      bone('chest', 'spine', 0, -60),
      bone('neck', 'chest', 0, -50),
      bone('head', 'neck', 0, -12),
      for (final (side, x) in [('R', -1.0), ('L', 1.0)]) ...[
        bone('upperArm.$side', 'chest', x * build.shoulder, -40),
        bone('foreArm.$side', 'upperArm.$side', 0, 56),
        bone('hand.$side', 'foreArm.$side', 0, 52),
        bone('thigh.$side', 'hips', x * build.hip, 5),
        bone('shin.$side', 'thigh.$side', 0, 80),
        bone('foot.$side', 'shin.$side', 0, 76),
      ],
    ],
    slots: [
      for (final slot in _slots)
        Slot2D(
          name: slot.name,
          bone: slot.bone,
          attachment: setup[slot.name] ?? '',
        ),
    ],
    skins: [
      Skin2D(
        name: 'default',
        attachments: {
          for (final slot in _slots)
            slot.name: {
              for (final name in slot.parts)
                name: () {
                  final part = parts[name]!;
                  final widen = _torsoParts.contains(name)
                      ? build.torso
                      : _limbParts.contains(name)
                      ? build.limb
                      : 1.0;
                  return Attachment2D(
                    image: name,
                    x: part.center.dx,
                    y: part.center.dy,
                    width: part.size.width,
                    height: part.size.height,
                    scaleX: widen * (slot.mirror ? -1 : 1),
                  );
                }(),
            },
        },
      ),
    ],
    clips: avatarClips,
  );
}

/// What each slot shows for [avatar]: a part's name, or empty for nothing.
Map<String, String> avatarAttachments(Avatar avatar) {
  final hat = avatar.accessory.isHat;
  final eyes = avatar.eyes.name;
  final sleeves = switch (avatar.top) {
    TopStyle.tshirt => ('sleeve_short', ''),
    TopStyle.tank => ('', ''),
    TopStyle.longSleeve ||
    TopStyle.hoodie => ('sleeve_long_upper', 'sleeve_long_lower'),
  };
  final (thigh, shin, bottom) = switch (avatar.bottom) {
    BottomStyle.trousers => ('pants_thigh', 'pants_shin', 'pants_hips'),
    BottomStyle.shorts => ('shorts_thigh', '', 'pants_hips'),
    BottomStyle.skirt => ('', '', 'skirt'),
  };
  return {
    'shadow': 'shadow',
    'hairBack': switch (avatar.hair) {
      HairStyle.long => 'hair_back_long',
      HairStyle.bob => 'hair_back_bob',
      HairStyle.curly => 'hair_back_curly',
      HairStyle.ponytail => 'hair_back_ponytail',
      HairStyle.bun => hat ? '' : 'hair_back_bun',
      _ => '',
    },
    'hood': avatar.top == TopStyle.hoodie ? 'hood_back' : '',
    for (final side in ['R', 'L']) ...{
      'thighSkin.$side': 'skin_thigh',
      'shinSkin.$side': 'skin_shin',
      'shoe.$side': 'shoe_${avatar.shoes.name}',
      'pantsThigh.$side': thigh,
      'pantsShin.$side': shin,
      'upperArm.$side': 'skin_upperarm',
      'sleeveUpper.$side': sleeves.$1,
      'foreArm.$side': 'skin_forearm',
      'sleeveLower.$side': sleeves.$2,
      'hand.$side': 'skin_hand',
    },
    'bottom': bottom,
    'neck': 'skin_neck',
    'body': 'skin_torso',
    'top': 'top_${avatar.top.name}',
    'head': 'skin_head',
    'facialHair': avatar.facialHair == FacialHair.none
        ? ''
        : 'beard_${avatar.facialHair.name}',
    'mouth': 'mouth_${avatar.mouth.name}',
    'eyeWhites': eyes == 'happy' ? '' : 'eyes_${eyes}_white',
    'irises': eyes == 'happy' ? '' : 'eyes_${eyes}_iris',
    'eyeShine': 'eyes_${eyes}_shine',
    'lids': '',
    'brows': avatar.brows == BrowStyle.none ? '' : 'brows_${avatar.brows.name}',
    'hairFront': hat || avatar.hair == HairStyle.bald
        ? ''
        : 'hair_front_${avatar.hair.name}',
    'accessory': avatar.accessory == Accessory.none
        ? ''
        : 'acc_${avatar.accessory.name}',
  };
}

/// Each slot's tint for [avatar], ARGB, in drawing order.
List<int> avatarSlotColors(Avatar avatar) => [
  for (final slot in _slots)
    switch (slot.tint) {
      _Tint.none => 0xFFFFFFFF,
      _Tint.skin => avatar.skin.toARGB32(),
      _Tint.hair => avatar.hairColor.toARGB32(),
      _Tint.eyes => avatar.eyeColor.toARGB32(),
      _Tint.top => avatar.topColor.toARGB32(),
      _Tint.bottom => avatar.bottomColor.toARGB32(),
      _Tint.shoes => avatar.shoeColor.toARGB32(),
      _Tint.accessory => avatar.accessoryColor.toARGB32(),
    },
];

/// Shows [avatar]'s parts on [instance], whatever its clips say.
void dressAvatar(Skeleton2DInstance instance, Avatar avatar) {
  for (final MapEntry(key: slot, value: part) in avatarAttachments(
    avatar,
  ).entries) {
    instance.setAttachment(slot, part);
  }
}

/// Colours [pose]'s slots from [colors] ([avatarSlotColors]).
void tintAvatar(Pose2D pose, List<int> colors) {
  final n = math.min(pose.colors.length, colors.length);
  for (var i = 0; i < n; i++) {
    pose.colors[i] = colors[i];
  }
}

// ── Moves ───────────────────────────────────────────────────────────────

/// Keys eased in and out, from (time, value) pairs.
List<Key2D> _k(List<(double, double)> points) => [
  for (final (t, v) in points)
    Key2D(t, v, curve: Key2DCurve.bezier, c1x: 0.42, c1y: 0, c2x: 0.58, c2y: 1),
];

/// The same keys with each value negated: the other side's.
List<(double, double)> _flip(List<(double, double)> points) => [
  for (final (t, v) in points) (t, -v),
];

/// Every key moved [by] seconds later, wrapping round a [length]-second
/// loop: the other leg's step.
List<(double, double)> _shift(
  List<(double, double)> points,
  double by,
  double length,
) {
  final moved =
      [
          for (final (t, v) in points)
            if (t < length) ((t + by) % length, v),
        ]
        ..removeWhere((p) => p.$1 == 0)
        ..sort((a, b) => a.$1.compareTo(b.$1));
  // A loop starts and ends on the same value.
  final edge = _valueAt(points, (length - by) % length);
  return [(0, edge), ...moved, (length, edge)];
}

double _valueAt(List<(double, double)> points, double t) {
  for (var i = 0; i < points.length - 1; i++) {
    final (t0, v0) = points[i];
    final (t1, v1) = points[i + 1];
    if (t >= t0 && t <= t1) {
      return t1 == t0 ? v1 : v0 + (v1 - v0) * (t - t0) / (t1 - t0);
    }
  }
  return points.last.$2;
}

Clip2D _clip(
  String name,
  double duration,
  Map<String, Map<String, List<(double, double)>>> bones,
) => Clip2D(
  name: name,
  duration: duration,
  bones: {
    for (final MapEntry(key: bone, value: channels) in bones.entries)
      bone: {
        for (final MapEntry(key: channel, value: points) in channels.entries)
          channel: _k(points),
      },
  },
);

/// A front-on step cycle: each knee lifting in turn (the thigh shortened,
/// as seen from in front), the arms swinging the other way.
Clip2D _stride(
  String name,
  double length, {
  required double bob,
  required double lift,
  required double swing,
  required double bend,
}) {
  final h = length / 2, q = length / 4;
  final thigh = [(0.0, 1.0), (q, lift), (h, 1.0), (length, 1.0)];
  final foot = [(0.0, 1.0), (q, 1 / lift), (h, 1.0), (length, 1.0)];
  final turn = [(0.0, 0.0), (q, 5.0), (h, 0.0), (length, 0.0)];
  final knee = [(0.0, 0.0), (q, -8.0), (h, 0.0), (length, 0.0)];
  final arm = [(0.0, 1.0), (q, 1.0), (h, 1.0), (3 * q, swing), (length, 1.0)];
  final elbow = [
    (0.0, -bend * 0.4),
    (q, -bend * 0.2),
    (h, -bend * 0.4),
    (3 * q, -bend),
    (length, -bend * 0.4),
  ];
  return _clip(name, length, {
    'hips': {
      'y': [(0, 0), (q, bob), (h, 0), (3 * q, bob), (length, 0)],
    },
    'spine': {
      'rotate': [(0, 0), (q, -2), (h, 0), (3 * q, 2), (length, 0)],
    },
    'head': {
      'rotate': [(0, 0), (q, 1.5), (h, 0), (3 * q, -1.5), (length, 0)],
    },
    'thigh.R': {'scaleY': thigh, 'rotate': turn},
    'shin.R': {'rotate': knee},
    'foot.R': {'scaleY': foot},
    'thigh.L': {
      'scaleY': _shift(thigh, h, length),
      'rotate': _flip(_shift(turn, h, length)),
    },
    'shin.L': {'rotate': _flip(_shift(knee, h, length))},
    'foot.L': {'scaleY': _shift(foot, h, length)},
    'upperArm.R': {
      'scaleY': arm,
      'rotate': [(0, 6), (length, 6)],
    },
    'foreArm.R': {'rotate': elbow},
    'upperArm.L': {
      'scaleY': _shift(arm, h, length),
      'rotate': [(0, -6), (length, -6)],
    },
    'foreArm.L': {'rotate': _flip(_shift(elbow, h, length))},
  });
}

/// Arms both raised in a V, by [angle] degrees from hanging down.
Map<String, Map<String, List<(double, double)>>> _armsUp(
  List<(double, double)> angle,
  List<(double, double)> elbow,
) => {
  'upperArm.R': {'rotate': angle},
  'foreArm.R': {'rotate': elbow},
  'upperArm.L': {'rotate': _flip(angle)},
  'foreArm.L': {'rotate': _flip(elbow)},
};

/// The avatar's moves, by [AvatarMove] name. Every one loops.
final Map<String, Clip2D> avatarClips = {
  'idle': _clip('idle', 2.4, {
    'chest': {
      'scaleY': [(0, 1), (1.2, 1.025), (2.4, 1)],
      'scaleX': [(0, 1), (1.2, 1.01), (2.4, 1)],
    },
    'hips': {
      'y': [(0, 0), (1.2, 1.5), (2.4, 0)],
    },
    'head': {
      'rotate': [(0, 0), (0.6, 1.5), (1.8, -1.5), (2.4, 0)],
    },
    'upperArm.R': {
      'rotate': [(0, 3), (1.2, 6), (2.4, 3)],
    },
    'foreArm.R': {
      'rotate': [(0, -4), (1.2, -8), (2.4, -4)],
    },
    'upperArm.L': {
      'rotate': [(0, -3), (1.2, -6), (2.4, -3)],
    },
    'foreArm.L': {
      'rotate': [(0, 4), (1.2, 8), (2.4, 4)],
    },
  }),
  'walk': _stride('walk', 1.0, bob: -6, lift: 0.8, swing: 0.88, bend: 22),
  'run': _stride('run', 0.6, bob: -14, lift: 0.62, swing: 0.78, bend: 55),
  'wave': _clip('wave', 1.6, {
    'upperArm.R': {
      'rotate': [(0, 140), (1.6, 140)],
    },
    'foreArm.R': {
      'rotate': [
        for (var i = 0; i <= 8; i++) (i * 0.2, i.isEven ? -12.0 : 26.0),
      ],
    },
    'hand.R': {
      'rotate': [
        for (var i = 0; i <= 8; i++) (i * 0.2, i.isEven ? -6.0 : 10.0),
      ],
    },
    'upperArm.L': {
      'rotate': [(0, -4), (0.8, -6), (1.6, -4)],
    },
    'head': {
      'rotate': [(0, 0), (0.8, -5), (1.6, 0)],
    },
    'chest': {
      'scaleY': [(0, 1), (0.8, 1.015), (1.6, 1)],
    },
  }),
  'nod': _clip('nod', 1.6, {
    'head': {
      'y': [(0, 0), (0.3, 5), (0.6, 0), (0.9, 5), (1.2, 0), (1.6, 0)],
      'scaleY': [
        (0, 1),
        (0.3, 0.93),
        (0.6, 1),
        (0.9, 0.93),
        (1.2, 1),
        (1.6, 1),
      ],
    },
    'chest': {
      'scaleY': [
        (0, 1),
        (0.3, 0.985),
        (0.6, 1),
        (0.9, 0.985),
        (1.2, 1),
        (1.6, 1),
      ],
    },
    'upperArm.R': {
      'rotate': [(0, 4), (1.6, 4)],
    },
    'upperArm.L': {
      'rotate': [(0, -4), (1.6, -4)],
    },
  }),
  'dance': _clip('dance', 1.6, {
    'hips': {
      'rotate': [(0, 0), (0.4, 6), (0.8, 0), (1.2, -6), (1.6, 0)],
      'y': [for (var i = 0; i <= 8; i++) (i * 0.2, i.isEven ? 0.0 : -8.0)],
    },
    'spine': {
      'rotate': [(0, 0), (0.4, -10), (0.8, 0), (1.2, 10), (1.6, 0)],
    },
    for (final side in ['R', 'L'])
      'thigh.$side': {
        'rotate': [(0, 0), (0.4, -6), (0.8, 0), (1.2, 6), (1.6, 0)],
        'scaleY': [
          for (var i = 0; i <= 8; i++) (i * 0.2, i.isEven ? 1.0 : 0.92),
        ],
      },
    'head': {
      'rotate': [
        for (var i = 0; i <= 8; i++) (i * 0.2, [0.0, 8.0, 0.0, -8.0][i % 4]),
      ],
    },
    'upperArm.R': {
      'rotate': [(0, 30), (0.4, 150), (0.8, 30), (1.2, 60), (1.6, 30)],
    },
    'foreArm.R': {
      'rotate': [(0, -40), (0.4, 30), (0.8, -40), (1.2, -60), (1.6, -40)],
    },
    'upperArm.L': {
      'rotate': [(0, -60), (0.4, -30), (0.8, -60), (1.2, -150), (1.6, -60)],
    },
    'foreArm.L': {
      'rotate': [(0, 60), (0.4, 40), (0.8, 60), (1.2, -30), (1.6, 60)],
    },
  }),
  'jump': _clip('jump', 1.2, {
    'root': {
      'y': [(0, 0), (0.28, 0), (0.5, -90), (0.72, 0), (1.2, 0)],
    },
    'shadow': {
      'scaleX': [(0, 1), (0.28, 1), (0.5, 0.6), (0.72, 1), (1.2, 1)],
      'scaleY': [(0, 1), (0.28, 1), (0.5, 0.6), (0.72, 1), (1.2, 1)],
    },
    'hips': {
      'y': [
        (0, 0),
        (0.2, 14),
        (0.3, 0),
        (0.7, 0),
        (0.8, 12),
        (1.0, 0),
        (1.2, 0),
      ],
    },
    for (final side in ['R', 'L'])
      'thigh.$side': {
        'scaleY': [
          (0, 1),
          (0.2, 0.85),
          (0.3, 1),
          (0.5, 0.82),
          (0.7, 1),
          (0.8, 0.87),
          (1.0, 1),
          (1.2, 1),
        ],
      },
    ..._armsUp(
      [(0, 5), (0.2, 20), (0.38, 165), (0.6, 150), (0.85, 10), (1.2, 5)],
      [(0, -5), (0.38, 10), (0.6, 0), (0.85, -10), (1.2, -5)],
    ),
  }),
  'cheer': _clip('cheer', 1.4, {
    ..._armsUp(
      [(0, 150), (0.35, 165), (0.7, 150), (1.05, 165), (1.4, 150)],
      [(0, -15), (0.35, 10), (0.7, -15), (1.05, 10), (1.4, -15)],
    ),
    'root': {
      'y': [
        (0, 0),
        (0.2, -24),
        (0.35, 0),
        (0.7, 0),
        (0.9, -24),
        (1.05, 0),
        (1.4, 0),
      ],
    },
    'shadow': {
      'scaleX': [
        (0, 1),
        (0.2, 0.85),
        (0.35, 1),
        (0.7, 1),
        (0.9, 0.85),
        (1.05, 1),
        (1.4, 1),
      ],
    },
    'head': {
      'y': [(0, -2), (0.7, 0), (1.4, -2)],
    },
  }),
};

/// The animator graph: a state for each move, and a crossfade from every
/// move to every other when the `move` parameter names it.
String avatarAnimatorGraph() => jsonEncode({
  'version': 2,
  'entry': AvatarMove.idle.name,
  'parameters': [
    {'name': 'move', 'type': 'int', 'default': 0},
  ],
  'states': [
    for (final move in AvatarMove.values) {'name': move.name},
  ],
  'transitions': [
    for (final from in AvatarMove.values)
      for (final to in AvatarMove.values)
        if (from != to)
          {
            'from': from.name,
            'to': to.name,
            'duration': 0.25,
            'conditions': [
              {'param': 'move', 'op': '==', 'value': to.index},
            ],
          },
  ],
});

// ── The look, in the world ──────────────────────────────────────────────

/// Which avatar an entity's skeleton wears. Change [avatar] and the
/// [AvatarLookSystem] dresses it again.
final class AvatarLookComponent extends Component {
  AvatarLookComponent(Avatar avatar) : _avatar = avatar;

  Avatar _avatar;
  Avatar get avatar => _avatar;
  set avatar(Avatar value) {
    if (value == _avatar) return;
    _avatar = value;
    colors = avatarSlotColors(value);
    version++;
  }

  /// Bumped with each new look.
  int version = 0;

  /// [avatar]'s slot colours.
  late List<int> colors = avatarSlotColors(_avatar);

  /// Seconds to the next blink.
  double blinkIn = 2;

  /// Seconds left of the blink now; 0 when the eyes are open.
  double blinking = 0;
}

/// Dresses each avatar skeleton in its [AvatarLookComponent]'s parts and
/// colours, after the skeleton system has posed it, and blinks its eyes.
final class AvatarLookSystem extends System {
  AvatarLookSystem({math.Random? random}) : _random = random ?? math.Random() {
    priority = SystemPriorities.skeleton2D - 1;
  }

  final math.Random _random;
  final Map<Entity, (Skeleton2DInstance, int)> _dressed = {};

  @override
  List<Type> get requiredComponents => const [
    Skeleton2DComponent,
    AvatarLookComponent,
  ];

  @override
  void update(double deltaTime) {
    for (final entity in entities) {
      final instance = entity.getComponent<Skeleton2DComponent>()!.instance;
      if (instance == null) continue;
      final look = entity.getComponent<AvatarLookComponent>()!;
      final dressed = _dressed[entity];
      if (dressed == null ||
          !identical(dressed.$1, instance) ||
          dressed.$2 != look.version) {
        dressAvatar(instance, look.avatar);
        instance.applyAttachmentOverrides();
        _dressed[entity] = (instance, look.version);
      }
      _blink(instance, look, deltaTime);
      tintAvatar(instance.pose, look.colors);
    }
  }

  void _blink(
    Skeleton2DInstance instance,
    AvatarLookComponent look,
    double dt,
  ) {
    final wasClosed = look.blinking > 0;
    if (wasClosed) {
      look.blinking = math.max(0, look.blinking - dt);
    } else {
      look.blinkIn -= dt;
      if (look.blinkIn <= 0) {
        look.blinking = 0.13;
        look.blinkIn = 2.5 + _random.nextDouble() * 3;
      }
    }
    final closed = look.blinking > 0;
    if (closed == wasClosed) return;
    instance.setAttachment('lids', closed ? 'lids' : '');
    final lids = instance.data.slotIndex('lids');
    if (lids >= 0) instance.pose.attachments[lids] = closed ? 'lids' : '';
  }
}
