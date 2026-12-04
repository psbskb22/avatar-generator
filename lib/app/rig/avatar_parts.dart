import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:just_game_engine/just_game_engine.dart';
import 'package:material_ui/material_ui.dart';

/// One picture of the avatar: a body part, a piece of clothing, a face
/// feature. Painted in code into the atlas, [size] units big, and hung
/// with its middle at [center] in its bone.
///
/// Parts that take a colour (skin, hair, clothes) are painted in greys and
/// tinted by their slot, so one picture serves every colour: white shows
/// the colour, greys shade it, [ink] outlines it in a darker tone of it.
final class AvatarPart {
  const AvatarPart(this.name, this.size, this.center, this.paint);

  final String name;
  final Size size;
  final Offset center;
  final void Function(Canvas canvas) paint;
}

/// A part [paint]ed in a [size] space with [room] units more all round, for
/// parts that reach past their space (curls, a headband's thickness), so
/// the atlas doesn't cut them off. Its middle stays at [center].
AvatarPart _roomy(
  String name,
  Size size,
  Offset center,
  double room,
  void Function(Canvas canvas) paint,
) => AvatarPart(
  name,
  Size(size.width + room * 2, size.height + room * 2),
  center,
  (c) {
    c
      ..save()
      ..translate(room, room);
    paint(c);
    c.restore();
  },
);

/// Pixels painted per skeleton unit, so parts stay sharp on big screens.
const partResolution = 2.0;

/// The atlas's name, which the skeleton files point at.
const avatarAtlasPath = 'avatar.atlas';

const _base = Color(0xFFFFFFFF);
const _shade = Color(0xFFE2E2E2);
const _deep = Color(0xFFC2C2C2);

/// The outline colour: a dark grey that the tint turns into a darker tone
/// of the part's own colour.
const ink = Color(0xFF4D4D4D);
const _line = 3.0;

Paint _fill(Color color) => Paint()
  ..color = color
  ..isAntiAlias = true;

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..isAntiAlias = true;

/// Fills [path], shades its right side, and outlines it.
void _shape(
  Canvas canvas,
  Path path, {
  Color fill = _base,
  double shadeFrom = 0,
  double outline = _line,
}) {
  canvas.drawPath(path, _fill(fill));
  if (shadeFrom > 0) {
    final bounds = path.getBounds();
    canvas
      ..save()
      ..clipPath(path)
      ..drawRect(
        Rect.fromLTRB(
          bounds.left + bounds.width * shadeFrom,
          bounds.top,
          bounds.right,
          bounds.bottom,
        ),
        _fill(_shade),
      )
      ..restore();
  }
  if (outline > 0) canvas.drawPath(path, _stroke(ink, outline));
}

void _line2(
  Canvas canvas,
  Path path, {
  Color color = ink,
  double width = 2.5,
}) => canvas.drawPath(path, _stroke(color, width));

Path _rrect(double l, double t, double r, double b, double radius) =>
    Path()..addRRect(RRect.fromLTRBR(l, t, r, b, Radius.circular(radius)));

Path _oval(Offset center, double rx, double ry) =>
    Path()
      ..addOval(Rect.fromCenter(center: center, width: rx * 2, height: ry * 2));

/// A path from a compact list of commands: `M x y`, `L x y`,
/// `Q cx cy x y`, `C c1x c1y c2x c2y x y` and `Z`.
Path _svg(String commands) {
  final tokens = commands
      .replaceAll(',', ' ')
      .split(RegExp(r'\s+'))
      .where((t) => t.isNotEmpty)
      .toList();
  final path = Path();
  var i = 0;
  double n() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    switch (tokens[i++]) {
      case 'M':
        path.moveTo(n(), n());
      case 'L':
        path.lineTo(n(), n());
      case 'Q':
        path.quadraticBezierTo(n(), n(), n(), n());
      case 'C':
        path.cubicTo(n(), n(), n(), n(), n(), n());
      case 'Z':
        path.close();
    }
  }
  return path;
}

Path _union(Iterable<Path> paths) =>
    paths.reduce((a, b) => Path.combine(PathOperation.union, a, b));

// ── Body ────────────────────────────────────────────────────────────────

/// The torso's outline, shared by the bare body and every top.
Path _torso({bool neckline = true, double neckDepth = 10}) => _svg(
  'M 24 12 L 40 12 '
  '${neckline ? 'Q 52 ${12 + neckDepth * 2} 64 12' : 'L 64 12'} '
  'L 80 12 Q 94 14 95 30 L 88 104 Q 86 116 74 116 L 30 116 '
  'Q 18 116 16 104 L 9 30 Q 10 14 24 12 Z',
);

final bodyParts = <AvatarPart>[
  AvatarPart('shadow', const Size(150, 28), Offset.zero, (c) {
    c.drawOval(
      const Rect.fromLTWH(6, 4, 138, 20),
      _fill(const Color(0x30000000)),
    );
  }),
  AvatarPart('skin_torso', const Size(104, 120), const Offset(0, -4), (c) {
    _shape(c, _torso(neckline: false), shadeFrom: 0.78);
  }),
  AvatarPart('skin_neck', const Size(34, 36), const Offset(0, -8), (c) {
    _shape(c, _rrect(6, 2, 28, 34, 6), shadeFrom: 0.7);
  }),
  AvatarPart('skin_upperarm', const Size(36, 74), const Offset(0, 27), (c) {
    _shape(c, _rrect(5, 4, 31, 70, 13), shadeFrom: 0.7);
  }),
  AvatarPart('skin_forearm', const Size(34, 66), const Offset(0, 25), (c) {
    _shape(c, _rrect(5, 4, 29, 62, 12), shadeFrom: 0.7);
  }),
  AvatarPart('skin_hand', const Size(40, 44), const Offset(0, 15), (c) {
    final palm = _rrect(8, 4, 32, 37, 12);
    final thumb = _oval(const Offset(30, 17), 6, 10);
    _shape(c, _union([palm, thumb]));
    _line2(c, _svg('M 16 28 L 16 34'), width: 2);
    _line2(c, _svg('M 23 29 L 23 35'), width: 2);
  }),
  AvatarPart('skin_thigh', const Size(50, 96), const Offset(0, 40), (c) {
    _shape(c, _rrect(5, 4, 45, 92, 18), shadeFrom: 0.72);
  }),
  AvatarPart('skin_shin', const Size(40, 86), const Offset(0, 37), (c) {
    _shape(c, _rrect(5, 4, 35, 82, 14), shadeFrom: 0.72);
  }),
];

// ── Head and face ───────────────────────────────────────────────────────

final headParts = <AvatarPart>[
  AvatarPart('skin_head', const Size(132, 136), const Offset(0, -62), (c) {
    for (final x in [16.0, 116.0]) {
      _shape(c, _oval(Offset(x, 72), 12, 13));
      _line2(c, _svg('M ${x - 3} 66 Q $x 72 ${x - 3} 78'), width: 2);
    }
    final face = Path()
      ..addRRect(
        RRect.fromLTRBR(16, 8, 116, 128, const Radius.elliptical(50, 56)),
      );
    _shape(c, face);
    // Cheeks, and a small nose.
    for (final x in [38.0, 94.0]) {
      c.drawOval(
        Rect.fromCenter(center: Offset(x, 98), width: 18, height: 10),
        _fill(const Color(0x40FF8A80)),
      );
    }
    _line2(c, _svg('M 62 84 Q 66 90 70 84'), width: 2.5);
  }),
  AvatarPart('lids', const Size(80, 34), const Offset(0, -60), (c) {
    for (final x in [18.0, 62.0]) {
      c.drawOval(
        Rect.fromCenter(center: Offset(x, 16), width: 24, height: 26),
        _fill(_base),
      );
      _line2(c, _svg('M ${x - 9} 18 Q $x 24 ${x + 9} 18'), width: 3);
    }
  }),
  ..._eyes(),
  ..._brows(),
  ..._mouths(),
  ..._facialHair(),
];

/// Every eye style as three layers: the whites, the iris (tinted by the
/// eye colour) and the pupils with their shine.
List<AvatarPart> _eyes() {
  const size = Size(80, 34);
  const center = Offset(0, -60);
  const pupil = Color(0xFF1B1B1F);
  const xs = [18.0, 62.0];
  const white = Color(0xFFFFFFFF);
  AvatarPart part(String name, void Function(Canvas c, double x) each) =>
      AvatarPart(name, size, center, (c) {
        for (final x in xs) {
          each(c, x);
        }
      });

  List<AvatarPart> open(String style, double rx, double ry, double iris) => [
    part('eyes_${style}_white', (c, x) {
      final eye = _oval(Offset(x, 17), rx, ry);
      c.drawPath(eye, _fill(white));
      c.drawPath(eye, _stroke(const Color(0xFF3A2A28), 2));
    }),
    part('eyes_${style}_iris', (c, x) {
      c.drawCircle(Offset(x, 18), iris, _fill(_base));
    }),
    part('eyes_${style}_shine', (c, x) {
      c.drawCircle(Offset(x, 18), iris * 0.55, _fill(pupil));
      c.drawCircle(Offset(x - iris * 0.35, 18 - iris * 0.4), 2, _fill(white));
      if (style == 'lashes') {
        _line2(
          c,
          _svg('M ${x - rx - 1} 13 Q $x ${17 - ry - 4} ${x + rx + 1} 13'),
          color: pupil,
          width: 3,
        );
        final out = x < 40 ? -1.0 : 1.0;
        final cx = x + out * rx * 0.85;
        _line2(
          c,
          _svg('M $cx 11 L ${cx + out * 6} 6'),
          color: pupil,
          width: 2.5,
        );
        _line2(
          c,
          _svg('M ${cx - out * 4} 8 L ${cx - out * 2} 3'),
          color: pupil,
          width: 2.5,
        );
      }
    }),
  ];

  return [
    ...open('round', 9, 10.5, 6.5),
    ...open('wide', 11, 12.5, 7.5),
    ...open('lashes', 9.5, 10.5, 6.5),
    // Sleepy: the top half hidden under a heavy lid.
    part('eyes_sleepy_white', (c, x) {
      final eye = Path()
        ..addArc(
          Rect.fromCenter(center: Offset(x, 16), width: 20, height: 20),
          0,
          math.pi,
        )
        ..close();
      c.drawPath(eye, _fill(white));
    }),
    part('eyes_sleepy_iris', (c, x) {
      c
        ..save()
        ..clipRect(Rect.fromLTRB(x - 12, 16, x + 12, 30))
        ..drawCircle(Offset(x, 18), 6.5, _fill(_base))
        ..restore();
    }),
    part('eyes_sleepy_shine', (c, x) {
      c
        ..save()
        ..clipRect(Rect.fromLTRB(x - 12, 16, x + 12, 30))
        ..drawCircle(Offset(x, 18), 3.6, _fill(pupil))
        ..restore();
      _line2(c, _svg('M ${x - 11} 16 L ${x + 11} 16'), color: pupil, width: 3);
      _line2(
        c,
        _svg('M ${x - 10} 16 Q $x 27 ${x + 10} 16'),
        color: const Color(0xFF3A2A28),
        width: 1.8,
      );
    }),
    // Happy: closed, smiling arcs.
    part('eyes_happy_shine', (c, x) {
      _line2(
        c,
        _svg('M ${x - 9} 21 Q $x 7 ${x + 9} 21'),
        color: pupil,
        width: 3.5,
      );
    }),
  ];
}

List<AvatarPart> _brows() {
  const size = Size(84, 22);
  const center = Offset(0, -84);
  AvatarPart brow(
    String style,
    void Function(Canvas c, double x, double side) each,
  ) => AvatarPart('brows_$style', size, center, (c) {
    each(c, 20, -1);
    each(c, 64, 1);
  });
  const color = Color(0xFF8A8A8A);
  return [
    brow(
      'soft',
      (c, x, s) => _line2(
        c,
        _svg('M ${x - 9} 13 Q $x 6 ${x + 9} 12'),
        color: color,
        width: 4,
      ),
    ),
    brow(
      'straight',
      (c, x, s) => _line2(
        c,
        _svg('M ${x - 9} 11 L ${x + 9} 11'),
        color: color,
        width: 4.5,
      ),
    ),
    brow(
      'arched',
      (c, x, s) => _line2(
        c,
        _svg('M ${x - 10} 15 Q ${x + s * 2} 3 ${x + 10} 13'),
        color: color,
        width: 3.5,
      ),
    ),
    brow(
      'thick',
      (c, x, s) => _line2(
        c,
        _svg('M ${x - 10} 13 Q $x 7 ${x + 10} 11'),
        color: color,
        width: 7,
      ),
    ),
  ];
}

List<AvatarPart> _mouths() {
  const size = Size(48, 30);
  const center = Offset(0, -28);
  const lip = Color(0xFF5C2A2A);
  const inside = Color(0xFF7A2E33);
  const tongue = Color(0xFFE57373);
  const teeth = Color(0xFFFFFFFF);
  return [
    AvatarPart('mouth_smile', size, center, (c) {
      _line2(c, _svg('M 12 10 Q 24 22 36 10'), color: lip, width: 3.5);
    }),
    AvatarPart('mouth_grin', size, center, (c) {
      final mouth = _svg('M 9 8 L 39 8 Q 38 25 24 25 Q 10 25 9 8 Z');
      c
        ..drawPath(mouth, _fill(inside))
        ..save()
        ..clipPath(mouth)
        ..drawRect(const Rect.fromLTRB(8, 7, 40, 13), _fill(teeth))
        ..drawOval(const Rect.fromLTRB(15, 18, 33, 30), _fill(tongue))
        ..restore()
        ..drawPath(mouth, _stroke(lip, 2.5));
    }),
    AvatarPart('mouth_open', size, center, (c) {
      final mouth = _oval(const Offset(24, 15), 8, 10);
      c
        ..drawPath(mouth, _fill(inside))
        ..save()
        ..clipPath(mouth)
        ..drawOval(const Rect.fromLTRB(16, 15, 32, 28), _fill(tongue))
        ..restore()
        ..drawPath(mouth, _stroke(lip, 2.5));
    }),
    AvatarPart('mouth_flat', size, center, (c) {
      _line2(c, _svg('M 15 14 Q 24 16 33 14'), color: lip, width: 3.5);
    }),
    AvatarPart('mouth_smirk', size, center, (c) {
      _line2(c, _svg('M 13 15 Q 26 18 35 8'), color: lip, width: 3.5);
    }),
  ];
}

List<AvatarPart> _facialHair() {
  const size = Size(108, 70);
  const center = Offset(0, -26);
  final beard = _svg(
    'M 6 4 Q 4 50 54 66 Q 104 50 102 4 Q 96 30 80 36 Q 66 22 54 24 '
    'Q 42 22 28 36 Q 12 30 6 4 Z',
  );
  return [
    AvatarPart('beard_beard', size, center, (c) => _shape(c, beard)),
    AvatarPart('beard_stubble', size, center, (c) {
      c.drawPath(beard, _fill(const Color(0x55FFFFFF)));
    }),
    AvatarPart('beard_moustache', size, center, (c) {
      _shape(
        c,
        _svg(
          'M 30 30 Q 38 16 54 22 Q 70 16 78 30 Q 66 27 54 29 '
          'Q 42 27 30 30 Z',
        ),
        outline: 2.5,
      );
    }),
  ];
}

// ── Hair ────────────────────────────────────────────────────────────────

/// Hair in front of the face: a 150-unit square over the head, the top of
/// the head at y 25, the face from x 25 to 125, and room round it for the
/// top curl and the mohawk's tip.
List<AvatarPart> _hairFront() {
  const size = Size(150, 152);
  const center = Offset(0, -72);
  const room = 4.0;
  AvatarPart part(String name, void Function(Canvas c) paint) =>
      _roomy(name, size, center, room, paint);
  AvatarPart hair(String style, Path path, {double shade = 0.74}) =>
      part('hair_front_$style', (c) => _shape(c, path, shadeFrom: shade));
  final curls = _union([
    Path()..addOval(const Rect.fromLTRB(22, 14, 128, 76)),
    for (var a = 0; a <= 8; a++)
      _oval(
        Offset(
          75 + 54 * math.cos(math.pi + a * math.pi / 8),
          66 + 50 * math.sin(math.pi + a * math.pi / 8),
        ),
        15,
        15,
      ),
    for (final x in [36.0, 54.0, 75.0, 96.0, 114.0])
      _oval(Offset(x, 60), 11, 11),
  ]);
  return [
    hair(
      'short',
      _svg(
        'M 22 82 Q 16 22 75 18 Q 134 22 128 82 Q 120 60 108 56 '
        'Q 90 64 70 55 Q 52 64 36 57 Q 28 64 22 82 Z',
      ),
    ),
    hair(
      'buzz',
      _svg(
        'M 26 64 Q 26 24 75 22 Q 124 24 124 64 Q 100 46 75 46 Q 50 46 26 64 Z',
      ),
      shade: 0,
    ),
    hair(
      'swept',
      _svg(
        'M 20 86 Q 12 20 78 16 Q 136 20 130 78 Q 118 52 96 48 '
        'Q 64 52 44 76 Q 34 72 20 86 Z',
      ),
    ),
    hair('curly', curls),
    hair(
      'bob',
      _svg(
        'M 16 132 L 17 72 Q 18 18 75 16 Q 132 18 133 72 L 134 132 '
        'Q 124 138 116 130 L 116 62 Q 75 68 34 62 L 34 130 Q 26 138 16 132 Z',
      ),
    ),
    hair(
      'long',
      _svg(
        'M 14 146 L 19 72 Q 22 18 75 16 Q 128 18 131 72 L 136 146 '
        'Q 124 152 116 142 L 112 76 Q 96 54 75 50 Q 54 54 38 76 L 34 142 '
        'Q 26 152 14 146 Z',
      ),
    ),
    for (final style in ['ponytail', 'bun'])
      hair(
        style,
        _svg(
          'M 22 76 Q 20 20 75 18 Q 130 20 128 76 Q 110 52 75 50 Q 40 52 22 76 Z',
        ),
      ),
    part('hair_front_mohawk', (c) {
      c.drawPath(
        _svg(
          'M 26 64 Q 26 26 75 24 Q 124 26 124 64 Q 100 48 75 48 Q 50 48 26 64 Z',
        ),
        _fill(const Color(0x44FFFFFF)),
      );
      _shape(
        c,
        _svg('M 60 58 Q 54 10 75 0 Q 96 10 90 58 Q 75 52 60 58 Z'),
        shadeFrom: 0.6,
      );
    }),
  ];
}

/// Hair behind the head: the top of the head at y 22, the face from x 36
/// to 136, the shoulders at y 160, and room round it for the outer curls.
List<AvatarPart> _hairBack() {
  const size = Size(172, 208);
  const center = Offset(0, -40);
  const room = 10.0;
  AvatarPart hair(String style, Path path) => _roomy(
    'hair_back_$style',
    size,
    center,
    room,
    (c) => _shape(c, path, fill: _shade),
  );
  return [
    hair(
      'long',
      _svg(
        'M 22 92 Q 16 14 86 12 Q 156 14 150 92 L 158 192 Q 122 202 104 188 '
        'L 68 188 Q 50 202 14 192 Z',
      ),
    ),
    hair(
      'bob',
      _svg(
        'M 26 82 Q 22 16 86 14 Q 150 16 146 82 L 148 146 Q 116 154 86 150 Q 56 154 24 146 Z',
      ),
    ),
    hair(
      'curly',
      _union([
        Path()..addOval(const Rect.fromLTRB(20, 10, 152, 150)),
        for (var a = 0; a < 12; a++)
          _oval(
            Offset(
              86 + 70 * math.cos(a * math.pi / 6),
              80 + 66 * math.sin(a * math.pi / 6),
            ),
            20,
            20,
          ),
      ]),
    ),
    hair(
      'ponytail',
      _svg('M 118 34 Q 168 52 158 132 Q 152 180 124 196 Q 138 140 120 74 Z'),
    ),
    AvatarPart('hair_back_bun', const Size(60, 60), const Offset(0, -146), (c) {
      _shape(c, _oval(const Offset(30, 30), 24, 24), fill: _shade);
      _line2(c, _svg('M 14 42 Q 30 50 46 42'), width: 2.5);
    }),
  ];
}

// ── Clothes ─────────────────────────────────────────────────────────────

const _topSize = Size(104, 120);
const _topCenter = Offset(0, -4);

final clothesParts = <AvatarPart>[
  ..._hairFront(),
  ..._hairBack(),
  AvatarPart('top_tshirt', _topSize, _topCenter, (c) {
    _shape(c, _torso(), shadeFrom: 0.76);
    _line2(c, _svg('M 40 13 Q 52 33 64 13'), color: _deep, width: 4);
    _line2(c, _svg('M 20 106 L 84 106'), color: _deep, width: 2);
  }),
  AvatarPart('top_longSleeve', _topSize, _topCenter, (c) {
    _shape(c, _torso(neckDepth: 5), shadeFrom: 0.76);
    _line2(c, _svg('M 40 13 Q 52 24 64 13'), color: _deep, width: 4);
    _line2(c, _svg('M 20 106 L 84 106'), color: _deep, width: 2);
  }),
  AvatarPart('top_tank', _topSize, _topCenter, (c) {
    _shape(
      c,
      _svg(
        'M 28 12 L 38 12 Q 52 36 66 12 L 76 12 Q 78 26 90 32 L 88 104 '
        'Q 86 116 74 116 L 30 116 Q 18 116 16 104 L 14 32 Q 26 26 28 12 Z',
      ),
      shadeFrom: 0.76,
    );
    _line2(c, _svg('M 20 106 L 84 106'), color: _deep, width: 2);
  }),
  AvatarPart('top_hoodie', _topSize, _topCenter, (c) {
    _shape(c, _torso(neckDepth: 12), shadeFrom: 0.76);
    _line2(c, _svg('M 36 13 Q 52 40 68 13'), color: _deep, width: 6);
    _line2(c, _svg('M 46 24 L 44 50'), width: 2);
    _line2(c, _svg('M 58 24 L 60 50'), width: 2);
    _shape(
      c,
      _svg('M 30 78 L 74 78 L 80 106 L 24 106 Z'),
      fill: _shade,
      outline: 2,
    );
  }),
  AvatarPart('hood_back', const Size(96, 56), const Offset(0, -64), (c) {
    _shape(
      c,
      _svg(
        'M 6 40 Q 4 4 48 4 Q 92 4 90 40 Q 88 54 70 52 L 26 52 Q 8 54 6 40 Z',
      ),
      fill: _deep,
    );
  }),
  AvatarPart('sleeve_short', const Size(44, 46), const Offset(0, 14), (c) {
    _shape(
      c,
      _svg('M 6 40 L 5 16 Q 8 2 22 3 Q 36 2 39 16 L 38 40 Q 22 44 6 40 Z'),
      shadeFrom: 0.7,
    );
    _line2(c, _svg('M 7 35 Q 22 39 37 35'), color: _deep, width: 2);
  }),
  AvatarPart('sleeve_long_upper', const Size(40, 76), const Offset(0, 27), (c) {
    _shape(c, _rrect(4, 2, 36, 72, 15), shadeFrom: 0.7);
  }),
  AvatarPart('sleeve_long_lower', const Size(38, 60), const Offset(0, 23), (c) {
    _shape(c, _rrect(4, 2, 34, 54, 13), shadeFrom: 0.7);
    _line2(c, _svg('M 5 45 L 33 45'), color: _deep, width: 2.5);
  }),
  AvatarPart('pants_hips', const Size(96, 60), const Offset(0, -2), (c) {
    _shape(
      c,
      _svg(
        'M 8 6 L 88 6 L 90 40 Q 88 56 70 56 L 54 56 Q 48 44 42 56 L 26 56 '
        'Q 8 56 6 40 Z',
      ),
      shadeFrom: 0.76,
    );
    _line2(c, _svg('M 8 16 L 88 16'), color: _deep, width: 2.5);
    _line2(c, _svg('M 48 17 Q 50 28 47 36'), width: 2);
  }),
  AvatarPart('pants_thigh', const Size(54, 96), const Offset(0, 40), (c) {
    _shape(c, _rrect(4, 2, 50, 94, 16), shadeFrom: 0.72);
  }),
  AvatarPart('pants_shin', const Size(46, 86), const Offset(0, 36), (c) {
    _shape(c, _rrect(4, 2, 42, 84, 12), shadeFrom: 0.72);
    _line2(c, _svg('M 5 76 L 41 76'), color: _deep, width: 2);
  }),
  AvatarPart('shorts_thigh', const Size(54, 60), const Offset(0, 22), (c) {
    _shape(c, _rrect(4, 2, 50, 56, 14), shadeFrom: 0.72);
    _line2(c, _svg('M 5 48 L 49 48'), color: _deep, width: 2);
  }),
  AvatarPart('skirt', const Size(128, 104), const Offset(0, 32), (c) {
    _shape(c, _svg('M 28 4 L 100 4 L 122 92 Q 64 104 6 92 Z'), shadeFrom: 0.74);
    _line2(c, _svg('M 27 14 L 101 14'), color: _deep, width: 2.5);
    for (final (top, bottom) in [(46.0, 34.0), (64.0, 64.0), (82.0, 94.0)]) {
      _line2(c, _svg('M $top 16 L $bottom 96'), color: _deep, width: 2);
    }
  }),
  AvatarPart('shoe_sneakers', const Size(52, 34), const Offset(0, 0), (c) {
    final shoe = _svg(
      'M 5 30 L 5 22 Q 7 4 26 4 Q 45 4 47 22 L 47 30 Q 26 33 5 30 Z',
    );
    c
      ..drawPath(shoe, _fill(_base))
      ..save()
      ..clipPath(shoe)
      ..drawRect(const Rect.fromLTRB(0, 24, 52, 34), _fill(_deep))
      ..restore()
      ..drawPath(shoe, _stroke(ink, _line));
    for (final y in [11.0, 15.0, 19.0]) {
      _line2(c, _svg('M 20 $y L 32 $y'), width: 2);
    }
  }),
  AvatarPart('shoe_boots', const Size(50, 66), const Offset(0, -16), (c) {
    _shape(
      c,
      _svg('M 8 62 L 8 6 L 42 6 L 42 40 Q 47 46 47 62 Q 26 65 8 62 Z'),
      shadeFrom: 0.7,
    );
    _line2(c, _svg('M 8 14 L 42 14'), color: _deep, width: 3);
    _line2(c, _svg('M 8 56 L 47 56'), color: _deep, width: 2);
  }),
  AvatarPart('shoe_flats', const Size(52, 26), const Offset(0, 4), (c) {
    _shape(c, _svg('M 5 22 Q 5 6 26 5 Q 47 6 47 22 Q 26 25 5 22 Z'));
    _line2(c, _svg('M 12 12 Q 26 16 40 12'), color: _deep, width: 2.5);
  }),
  // Accessories.
  for (final dark in [false, true])
    AvatarPart(
      dark ? 'acc_sunglasses' : 'acc_glasses',
      const Size(100, 38),
      const Offset(0, -60),
      (c) {
        for (final x in [28.0, 72.0]) {
          final lens = Path()
            ..addRRect(
              RRect.fromRectAndRadius(
                Rect.fromCenter(center: Offset(x, 19), width: 32, height: 26),
                const Radius.circular(9),
              ),
            );
          c.drawPath(
            lens,
            _fill(dark ? const Color(0xFF2A2A2A) : const Color(0x33FFFFFF)),
          );
          if (dark) {
            _line2(
              c,
              _svg('M ${x - 8} 12 L ${x - 2} 26'),
              color: const Color(0x55FFFFFF),
              width: 3,
            );
          }
          c
            ..drawPath(lens, _stroke(ink, 6.5))
            ..drawPath(lens, _stroke(_base, 3.5));
        }
        _line2(c, _svg('M 44 17 Q 50 13 56 17'), width: 3);
      },
    ),
  AvatarPart('acc_cap', const Size(152, 96), const Offset(0, -116), (c) {
    _shape(c, _svg('M 24 72 Q 22 8 76 6 Q 130 8 128 72 Z'), shadeFrom: 0.74);
    _line2(c, _svg('M 76 10 L 76 66'), color: _deep, width: 2);
    c.drawCircle(const Offset(76, 8), 5, _fill(_deep));
    _shape(c, _svg('M 16 72 Q 76 90 136 72 Q 76 60 16 72 Z'), fill: _shade);
  }),
  AvatarPart('acc_beanie', const Size(144, 100), const Offset(0, -132), (c) {
    _shape(c, _svg('M 22 82 Q 22 30 72 28 Q 122 30 122 82 Z'), shadeFrom: 0.74);
    c.drawCircle(const Offset(72, 22), 12, _fill(_base));
    c.drawCircle(const Offset(72, 22), 12, _stroke(ink, _line));
    _shape(c, _rrect(16, 70, 128, 94, 8), fill: _shade);
    for (var x = 26.0; x < 124; x += 10) {
      _line2(c, _svg('M $x 74 L $x 90'), color: _deep, width: 2);
    }
  }),
  // Room for the top of the thick band.
  _roomy('acc_headphones', const Size(156, 112), const Offset(0, -74), 4, (c) {
    final band = _svg('M 16 70 Q 14 4 78 4 Q 142 4 140 70');
    c
      ..drawPath(band, _stroke(ink, 12))
      ..drawPath(band, _stroke(_base, 7));
    for (final x in [4.0, 130.0]) {
      _shape(c, _rrect(x, 54, x + 22, 98, 10), shadeFrom: 0.6);
    }
  }),
];

/// Every part, in no particular order.
List<AvatarPart> get allAvatarParts => [
  ...bodyParts,
  ...headParts,
  ...clothesParts,
];

/// Paints [parts] into one atlas page, packed in rows, each part
/// [partResolution] pixels a unit with a gap round it so neighbours never
/// bleed into each other.
Future<SpriteAtlas> buildAvatarAtlas([List<AvatarPart>? parts]) async {
  final list = [...(parts ?? allAvatarParts)]
    ..sort((a, b) => b.size.height.compareTo(a.size.height));
  const pageWidth = 2048.0;
  const gap = 4.0;
  final frames = <String, Rect>{};
  var x = gap, y = gap, rowHeight = 0.0;
  for (final part in list) {
    final w = (part.size.width * partResolution).ceilToDouble();
    final h = (part.size.height * partResolution).ceilToDouble();
    if (x + w + gap > pageWidth) {
      x = gap;
      y += rowHeight + gap;
      rowHeight = 0;
    }
    frames[part.name] = Rect.fromLTWH(x, y, w, h);
    x += w + gap;
    rowHeight = math.max(rowHeight, h);
  }
  final pageHeight = (y + rowHeight + gap).ceilToDouble();

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  for (final part in list) {
    final frame = frames[part.name]!;
    canvas
      ..save()
      ..translate(frame.left, frame.top)
      ..scale(partResolution)
      ..clipRect(Offset.zero & part.size);
    part.paint(canvas);
    canvas.restore();
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(pageWidth.toInt(), pageHeight.toInt());
  picture.dispose();

  return SpriteAtlas(
    name: avatarAtlasPath,
    pages: [
      SpriteAtlasPage(
        index: 0,
        imagePath: avatarAtlasPath,
        size: Size(pageWidth, pageHeight),
        image: image,
      ),
    ],
    regions: {
      for (final MapEntry(key: name, value: frame) in frames.entries)
        name: SpriteRegion(
          name: name,
          pageIndex: 0,
          frame: frame,
          sourceSize: frame.size,
        ),
    },
  );
}
