import 'dart:math' as math;

import 'package:avatar_generator/app/avatar/avatar.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

/// Paints [backdrop] into [size]: the avatar's feet at [groundY], [unit]
/// pixels to a skeleton unit, the ground [scroll] units along (it scrolls
/// while the avatar walks; far things scroll slower).
///
/// With [loop], the picture at `scroll + loop` is the same as at [scroll],
/// for animations that repeat: each layer's things are spaced to fit a
/// whole number of times into how far it moves, and one that moves less
/// than its spacing stays still.
void paintBackdrop(
  Canvas canvas,
  Size size,
  Backdrop backdrop, {
  required Color color,
  required double groundY,
  required double unit,
  double scroll = 0,
  double? loop,
}) {
  final rect = Offset.zero & size;
  void gradient(List<Color> colors, [List<double>? stops]) => canvas.drawRect(
    rect,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: colors,
        stops: stops,
      ).createShader(rect),
  );
  final horizon = groundY - 70 * unit;
  _Layer layer(double parallax) => _Layer(
    scroll * unit * parallax,
    loop == null ? null : loop * unit * parallax,
  );

  switch (backdrop) {
    case Backdrop.none:
      return;
    case Backdrop.solid:
      canvas.drawRect(rect, Paint()..color = color);
    case Backdrop.sunrise:
      gradient(const [Color(0xFFFFF3E0), Color(0xFFFFCC80), Color(0xFFF48FB1)]);
      canvas.drawCircle(
        Offset(size.width * 0.78, size.height * 0.24),
        60 * unit,
        Paint()..color = const Color(0x66FFF59D),
      );
    case Backdrop.ocean:
      gradient(const [Color(0xFFB3E5FC), Color(0xFF4FC3F7), Color(0xFF0277BD)]);
      _bubbles(canvas, size, unit);
    case Backdrop.mint:
      gradient(const [Color(0xFFF1F8E9), Color(0xFFC8E6C9), Color(0xFF80CBC4)]);
    case Backdrop.night:
      gradient(const [Color(0xFF0D1033), Color(0xFF283593), Color(0xFF5C6BC0)]);
      _stars(canvas, size, unit);
      canvas.drawCircle(
        Offset(size.width * 0.8, size.height * 0.2),
        34 * unit,
        Paint()..color = const Color(0xFFFFF9C4),
      );
      canvas.drawCircle(
        Offset(size.width * 0.8 + 14 * unit, size.height * 0.2 - 8 * unit),
        30 * unit,
        Paint()..color = const Color(0xFF1B2266),
      );
    case Backdrop.park:
      gradient(const [Color(0xFF81D4FA), Color(0xFFE1F5FE)]);
      _sun(canvas, Offset(size.width * 0.18, size.height * 0.16), unit);
      _clouds(canvas, size, unit, layer(0.15));
      _hills(canvas, size, horizon, unit, layer(0.35));
      _trees(canvas, size, horizon, unit, layer(0.7));
      _ground(
        canvas,
        size,
        horizon,
        unit,
        layer(1),
        const Color(0xFF8BC34A),
        const Color(0xFF7CB342),
      );
    case Backdrop.beach:
      gradient(const [Color(0xFF4FC3F7), Color(0xFFE1F5FE)]);
      _sun(canvas, Offset(size.width * 0.8, size.height * 0.15), unit);
      _clouds(canvas, size, unit, layer(0.15));
      final sea = Rect.fromLTRB(0, horizon - 60 * unit, size.width, horizon);
      canvas.drawRect(
        sea,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0288D1), Color(0xFF4FC3F7)],
          ).createShader(sea),
      );
      _waves(canvas, size, horizon, unit, layer(0.5));
      _ground(
        canvas,
        size,
        horizon,
        unit,
        layer(1),
        const Color(0xFFF5DEB3),
        const Color(0xFFEBCB94),
      );
    case Backdrop.city:
      gradient(const [Color(0xFF90CAF9), Color(0xFFFFE0B2)]);
      _buildings(canvas, size, horizon, unit, layer(0.45));
      _ground(
        canvas,
        size,
        horizon,
        unit,
        layer(1),
        const Color(0xFFB0BEC5),
        const Color(0xFFCFD8DC),
        dashes: true,
      );
  }
}

/// How far one layer of the backdrop has scrolled, in pixels, and how far
/// it scrolls before the picture must repeat, if it must.
final class _Layer {
  const _Layer(this.offset, this.loop);
  final double offset;
  final double? loop;

  _Layer operator *(double factor) =>
      _Layer(offset * factor, loop == null ? null : loop! * factor);
}

/// Repeats [paint] about every [spacing] pixels across [width], moved left
/// as far as [layer] has scrolled. [paint] gets each one's place and its
/// number, which says what it looks like.
///
/// When the layer must repeat, the spacing stretches a little to fit a
/// whole number of things into the loop, and the numbers count round
/// that many, so the last picture leads back into the first.
void _repeat(
  double width,
  double spacing,
  _Layer layer,
  void Function(double x, int i) paint,
) {
  var offset = layer.offset;
  int? count;
  if (layer.loop case final loop?) {
    count = (loop / spacing).round();
    if (count < 1) {
      count = null;
      offset = 0;
    } else {
      spacing = loop / count;
    }
  }
  final start = -(offset % spacing) - spacing;
  final first = ((offset - offset % spacing) / spacing).round() - 1;
  for (var x = start, i = first; x < width + spacing; x += spacing, i++) {
    paint(x, count == null ? i : i % count);
  }
}

/// A number from 0 to 1 that is always the same for [i].
double _hash(int i) {
  final v = math.sin(i * 12.9898 + 78.233) * 43758.5453;
  return v - v.floorToDouble();
}

void _sun(Canvas canvas, Offset at, double unit) {
  canvas
    ..drawCircle(at, 46 * unit, Paint()..color = const Color(0x55FFF59D))
    ..drawCircle(at, 30 * unit, Paint()..color = const Color(0xFFFFEE58));
}

void _clouds(Canvas canvas, Size size, double unit, _Layer layer) {
  final paint = Paint()..color = const Color(0xDDFFFFFF);
  _repeat(size.width, 340 * unit, layer, (x, i) {
    final y = size.height * (0.12 + 0.16 * _hash(i));
    final s = unit * (0.8 + 0.5 * _hash(i + 7));
    canvas
      ..drawOval(
        Rect.fromCenter(center: Offset(x, y), width: 110 * s, height: 34 * s),
        paint,
      )
      ..drawCircle(Offset(x - 18 * s, y - 12 * s), 22 * s, paint)
      ..drawCircle(Offset(x + 16 * s, y - 16 * s), 26 * s, paint);
  });
}

void _hills(
  Canvas canvas,
  Size size,
  double horizon,
  double unit,
  _Layer layer,
) {
  final paint = Paint()..color = const Color(0xFFA5D6A7);
  _repeat(size.width, 300 * unit, layer, (x, i) {
    final h = (70 + 50 * _hash(i)) * unit;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(x, horizon),
        width: 360 * unit,
        height: h * 2,
      ),
      paint,
    );
  });
}

void _trees(
  Canvas canvas,
  Size size,
  double horizon,
  double unit,
  _Layer layer,
) {
  final trunk = Paint()..color = const Color(0xFF8D6E63);
  final leaves = Paint()..color = const Color(0xFF66BB6A);
  final dark = Paint()..color = const Color(0xFF43A047);
  _repeat(size.width, 260 * unit, layer, (x, i) {
    final s = unit * (0.8 + 0.4 * _hash(i + 3));
    final cx = x + 60 * unit * _hash(i + 11);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - 7 * s, horizon - 70 * s, 14 * s, 72 * s),
          Radius.circular(4 * s),
        ),
        trunk,
      )
      ..drawCircle(Offset(cx, horizon - 90 * s), 44 * s, leaves)
      ..drawCircle(Offset(cx + 18 * s, horizon - 80 * s), 26 * s, dark);
  });
}

void _waves(
  Canvas canvas,
  Size size,
  double horizon,
  double unit,
  _Layer layer,
) {
  final paint = Paint()
    ..color = const Color(0x99FFFFFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3 * unit
    ..strokeCap = StrokeCap.round;
  for (final (row, y) in [(0, horizon - 40 * unit), (1, horizon - 18 * unit)]) {
    _repeat(size.width, 90 * unit, layer * (1 + row * 0.3), (x, i) {
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(x + row * 40 * unit, y),
          width: 40 * unit,
          height: 14 * unit,
        ),
        math.pi,
        math.pi,
        false,
        paint,
      );
    });
  }
}

void _buildings(
  Canvas canvas,
  Size size,
  double horizon,
  double unit,
  _Layer layer,
) {
  const colors = [
    Color(0xFF7986CB),
    Color(0xFF9575CD),
    Color(0xFF64B5F6),
    Color(0xFF4DB6AC),
  ];
  final window = Paint()..color = const Color(0xCCFFF9C4);
  _repeat(size.width, 96 * unit, layer, (x, i) {
    final h = (120 + 170 * _hash(i)) * unit;
    final w = 84 * unit;
    final body = Rect.fromLTWH(x, horizon - h, w, h);
    canvas.drawRect(body, Paint()..color = colors[i.abs() % colors.length]);
    // Which windows are lit goes by their row and column, so it stays the
    // same as the building scrolls.
    var row = 0;
    for (
      var wy = body.top + 14 * unit;
      wy < horizon - 24 * unit;
      wy += 26 * unit, row++
    ) {
      var column = 0;
      for (
        var wx = x + 12 * unit;
        wx < x + w - 16 * unit;
        wx += 22 * unit, column++
      ) {
        if (_hash(i * 31 + row * 7 + column * 101) > 0.35) {
          canvas.drawRect(Rect.fromLTWH(wx, wy, 10 * unit, 12 * unit), window);
        }
      }
    }
  });
}

void _ground(
  Canvas canvas,
  Size size,
  double horizon,
  double unit,
  _Layer layer,
  Color color,
  Color stripe, {
  bool dashes = false,
}) {
  canvas.drawRect(
    Rect.fromLTRB(0, horizon, size.width, size.height),
    Paint()..color = color,
  );
  final paint = Paint()..color = stripe;
  if (dashes) {
    final y = horizon + (size.height - horizon) * 0.62;
    _repeat(size.width, 120 * unit, layer, (x, i) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, 60 * unit, 7 * unit),
          Radius.circular(3 * unit),
        ),
        Paint()..color = const Color(0xFFFFFFFF),
      );
    });
    canvas.drawRect(
      Rect.fromLTWH(0, horizon, size.width, 6 * unit),
      Paint()..color = const Color(0xFF90A4AE),
    );
    return;
  }
  _repeat(size.width, 70 * unit, layer, (x, i) {
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(
          x,
          horizon + (size.height - horizon) * (0.3 + 0.5 * _hash(i)),
        ),
        width: 26 * unit,
        height: 6 * unit,
      ),
      paint,
    );
  });
}

void _stars(Canvas canvas, Size size, double unit) {
  final paint = Paint()..color = const Color(0xCCFFFFFF);
  for (var i = 0; i < 46; i++) {
    canvas.drawCircle(
      Offset(size.width * _hash(i), size.height * 0.7 * _hash(i + 100)),
      (1 + 1.6 * _hash(i + 200)) * unit,
      paint,
    );
  }
}

void _bubbles(Canvas canvas, Size size, double unit) {
  final paint = Paint()
    ..color = const Color(0x55FFFFFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2 * unit;
  for (var i = 0; i < 18; i++) {
    canvas.drawCircle(
      Offset(size.width * _hash(i + 40), size.height * _hash(i + 80)),
      (5 + 12 * _hash(i + 120)) * unit,
      paint,
    );
  }
}

/// [paintBackdrop] as a widget's painter.
class BackdropPainter extends CustomPainter {
  BackdropPainter({
    required this.backdrop,
    required this.color,
    required this.scroll,
    required this.layout,
  }) : super(repaint: scroll);

  final Backdrop backdrop;
  final Color color;

  /// How far the ground has gone by, in skeleton units.
  final ValueListenable<double> scroll;

  /// Where the feet are and how big a unit is, for a size.
  final AvatarFraming Function(Size size) layout;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = layout(size);
    paintBackdrop(
      canvas,
      size,
      backdrop,
      color: color,
      groundY: frame.groundY,
      unit: frame.unit,
      scroll: scroll.value,
    );
  }

  @override
  bool shouldRepaint(BackdropPainter old) =>
      old.backdrop != backdrop || old.color != color;
}

/// Where the avatar stands in a picture of a size: its feet at [groundY],
/// [unit] pixels to a skeleton unit, centred across.
final class AvatarFraming {
  const AvatarFraming(this.groundY, this.unit, this.centerX);

  /// The framing that fits the whole avatar, arms raised and mid-jump,
  /// into [size].
  factory AvatarFraming.fit(Size size) {
    final unit = math.min(size.height * 0.92 / 560, size.width * 0.92 / 330);
    return AvatarFraming(size.height * 0.93 - 14 * unit, unit, size.width / 2);
  }

  /// The framing that fills [size] with the avatar's head and shoulders,
  /// for a profile picture.
  factory AvatarFraming.portrait(Size size) {
    // From above the tallest hat to the middle of the chest.
    const top = 500.0, bottom = 230.0;
    final unit = math.min(size.height / 280, size.width / 240);
    final groundY = (size.height - (top - bottom) * unit) / 2 + top * unit;
    return AvatarFraming(groundY, unit, size.width / 2);
  }

  /// The face, close up: eyes, brows, mouth and beard.
  factory AvatarFraming.face(Size size) =>
      AvatarFraming._band(size, bottom: 300, top: 470, width: 170);

  /// The top half, arms down: what is worn there.
  factory AvatarFraming.torso(Size size) =>
      AvatarFraming._band(size, bottom: 150, top: 330, width: 230);

  /// Hips to feet.
  factory AvatarFraming.legs(Size size) =>
      AvatarFraming._band(size, bottom: -6, top: 200, width: 200);

  /// The feet and shoes.
  factory AvatarFraming.feet(Size size) =>
      AvatarFraming._band(size, bottom: -12, top: 70, width: 150);

  /// Fills [size] with the avatar from [bottom] to [top] (skeleton units
  /// above the ground), [width] units across, in the middle.
  factory AvatarFraming._band(
    Size size, {
    required double bottom,
    required double top,
    required double width,
  }) {
    final unit = math.min(size.height / (top - bottom), size.width / width);
    final groundY = (size.height - (top - bottom) * unit) / 2 + top * unit;
    return AvatarFraming(groundY, unit, size.width / 2);
  }

  final double groundY, unit, centerX;
}
