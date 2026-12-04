// Draws the app's icon and writes it for every platform:
//
//   flutter test tool/make_icons.dart
//
// Three avatars together, each different, as stickers on teal.
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'icons/icon_files.dart';

const _teal = [Color(0xFF5FE3CF), Color(0xFF119C93)];
const _ink = Color(0xFF2B1A12);
const _blush = Color(0x66F2665A);
const _white = Color(0xFFFFFFFF);

/// The three, back to front: where each head is, how big, its hair, its skin
/// and its hair's colour.
const _heads = [
  (Offset(-0.29, -0.04), 0.14, _Cut.bun, Color(0xFFF6CDA8), Color(0xFFC2452D)),
  (Offset(0.29, -0.04), 0.14, _Cut.bob, Color(0xFF8D5A3B), Color(0xFFF2C14E)),
  (Offset(0, 0.06), 0.2, _Cut.swept, Color(0xFFE2A26F), Color(0xFF3B2416)),
];

enum _Cut { swept, bob, bun }

/// How a head is painted.
final class _Look {
  _Look(this.skin, this.hair, this.ink, [this.cheek]);

  /// In colour.
  _Look.of(Color skin, Color hair)
    : this(_fill(skin), _fill(hair), _fill(_ink), _fill(_blush));

  /// In white alone: hair solid, skin half see-through, the face cut out.
  _Look.white()
    : this(_replace(const Color(0x8CFFFFFF)), _replace(_white), _clear);

  final Paint skin, hair, ink;
  final Paint? cheek;
}

Paint _fill(Color color) => Paint()..color = color;
Paint _replace(Color color) => Paint()
  ..color = color
  ..blendMode = BlendMode.src;
Paint get _clear => Paint()..blendMode = BlendMode.clear;

/// The hair behind a head [r] round at [o].
Path _hairBack(Offset o, double r, _Cut cut) => switch (cut) {
  _Cut.swept =>
    Path()..addOval(
      Rect.fromCircle(center: o.translate(0, -0.22 * r), radius: 1.16 * r),
    ),
  _Cut.bob =>
    Path()..addRRect(
      RRect.fromLTRBAndCorners(
        o.dx - 1.22 * r,
        o.dy - 1.3 * r,
        o.dx + 1.22 * r,
        o.dy + 0.75 * r,
        topLeft: Radius.circular(1.22 * r),
        topRight: Radius.circular(1.22 * r),
        bottomLeft: Radius.circular(0.35 * r),
        bottomRight: Radius.circular(0.35 * r),
      ),
    ),
  _Cut.bun =>
    Path()
      ..addOval(
        Rect.fromCircle(center: o.translate(0, -0.18 * r), radius: 1.12 * r),
      )
      ..addOval(
        Rect.fromCircle(center: o.translate(0, -1.32 * r), radius: 0.48 * r),
      ),
};

/// The hair over the top of the face.
Path _fringe(Offset o, double r, _Cut cut) {
  final x = o.dx, y = o.dy;
  return switch (cut) {
    _Cut.swept =>
      Path()
        ..moveTo(x - 1.5 * r, y - 0.05 * r)
        ..quadraticBezierTo(x - 0.1 * r, y - 0.2 * r, x + 1.5 * r, y - r)
        ..lineTo(x + 1.5 * r, y - 2 * r)
        ..lineTo(x - 1.5 * r, y - 2 * r)
        ..close(),
    _Cut.bob =>
      Path()..addRect(
        Rect.fromLTRB(x - 1.5 * r, y - 2 * r, x + 1.5 * r, y - 0.38 * r),
      ),
    _Cut.bun =>
      Path()
        ..moveTo(x - 1.5 * r, y - 0.1 * r)
        ..quadraticBezierTo(x - 0.7 * r, y - 0.75 * r, x, y - 0.72 * r)
        ..quadraticBezierTo(x + 0.7 * r, y - 0.75 * r, x + 1.5 * r, y - 0.1 * r)
        ..lineTo(x + 1.5 * r, y - 2 * r)
        ..lineTo(x - 1.5 * r, y - 2 * r)
        ..close(),
  };
}

/// A smiling head [r] round at [o].
void _head(Canvas canvas, Offset o, double r, _Cut cut, _Look look) {
  final back = _hairBack(o, r, cut);
  canvas
    ..drawPath(back, look.hair)
    ..drawCircle(o, r, look.skin)
    ..save()
    ..clipPath(back)
    ..drawPath(_fringe(o, r, cut), look.hair)
    ..restore();
  for (final side in const [-1.0, 1.0]) {
    canvas.drawOval(
      Rect.fromCenter(
        center: o.translate(side * 0.36 * r, 0.08 * r),
        width: 0.17 * r,
        height: 0.25 * r,
      ),
      look.ink,
    );
    if (look.cheek case final cheek?) {
      canvas.drawCircle(o.translate(side * 0.6 * r, 0.38 * r), 0.14 * r, cheek);
    }
  }
  canvas.drawArc(
    Rect.fromCircle(center: o.translate(0, 0.22 * r), radius: 0.34 * r),
    0.2 * math.pi,
    0.6 * math.pi,
    false,
    Paint()
      ..color = look.ink.color
      ..blendMode = look.ink.blendMode
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.1 * r
      ..strokeCap = StrokeCap.round,
  );
}

/// The three heads, in a square [size] across, [scale] of it wide: in colour
/// with white edges, or [white] all over with see-through edges and faces.
void _everyone(Canvas canvas, double size, double scale, {bool white = false}) {
  canvas
    ..saveLayer(Offset.zero & Size.square(size), Paint())
    ..translate(size / 2, size / 2)
    ..scale(size * scale);
  for (final (o, r, cut, skin, hair) in _heads) {
    // A sticker's edge round each, so they stand apart where they overlap.
    canvas.drawPath(
      Path()
        ..addPath(_hairBack(o, r, cut), Offset.zero)
        ..addOval(Rect.fromCircle(center: o, radius: r)),
      Paint()
        ..color = _white
        ..blendMode = white ? BlendMode.clear : BlendMode.srcOver
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.07
        ..strokeJoin = StrokeJoin.round,
    );
    _head(canvas, o, r, cut, white ? _Look.white() : _Look.of(skin, hair));
  }
  canvas.restore();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('draws the app icon', () async {
    await writeIcons(
      AppIcon(
        background: (canvas, size) => fillGradient(canvas, size, _teal),
        foreground: _everyone,
        monochrome: (canvas, size, scale) =>
            _everyone(canvas, size, scale, white: true),
        scale: 0.8,
      ),
      root: Directory.current,
    );
  });
}
