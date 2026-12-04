import 'dart:typed_data';

/// Encodes RGBA [frames], each [width] × [height], as a looping animated GIF
/// showing each for [delayCs] hundredths of a second.
///
/// One palette of up to 256 colours serves every frame, chosen by median
/// cut from the colours the frames use. With [transparent], pixels less
/// than half opaque are left clear, and each frame is cleared before the
/// next so a moving avatar leaves no trail.
Uint8List encodeGif(
  List<Uint8List> frames, {
  required int width,
  required int height,
  required int delayCs,
  bool transparent = false,
}) {
  if (frames.isEmpty) throw ArgumentError.value(frames, 'frames', 'is empty');
  for (final frame in frames) {
    if (frame.length != width * height * 4) {
      throw ArgumentError('Each frame must be width × height RGBA pixels.');
    }
  }
  final palette = _Palette.of(
    frames,
    maxColors: transparent ? 255 : 256,
    transparent: transparent,
  );
  final out = _Bytes()
    ..ascii('GIF89a')
    ..u16(width)
    ..u16(height)
    // A global table of 256 colours, 8 bits a channel.
    ..byte(0xF7)
    ..byte(0)
    ..byte(0);
  for (var i = 0; i < 256; i++) {
    final rgb = i < palette.colors.length ? palette.colors[i] : 0;
    out
      ..byte((rgb >> 16) & 0xFF)
      ..byte((rgb >> 8) & 0xFF)
      ..byte(rgb & 0xFF);
  }
  // Loop for ever.
  out
    ..bytes(const [0x21, 0xFF, 0x0B])
    ..ascii('NETSCAPE2.0')
    ..bytes(const [0x03, 0x01, 0x00, 0x00, 0x00]);

  final indices = Uint8List(width * height);
  final lzw = _Lzw();
  for (final frame in frames) {
    palette.index(frame, indices);
    out
      // Graphic control: the delay, the clear index, and what happens to
      // the frame after it is shown.
      ..bytes([0x21, 0xF9, 0x04, transparent ? (2 << 2) | 1 : 1 << 2])
      ..u16(delayCs)
      ..byte(0)
      ..byte(0)
      // The image, the whole canvas, no table of its own.
      ..byte(0x2C)
      ..u16(0)
      ..u16(0)
      ..u16(width)
      ..u16(height)
      ..byte(0)
      ..byte(8);
    lzw.encode(indices, out);
  }
  out.byte(0x3B);
  return out.take();
}

/// The colours, and the index of each pixel's nearest.
final class _Palette {
  _Palette(this.colors, this._transparent);

  /// RGB colours; with transparency, index 0 is the clear one.
  final List<int> colors;
  final bool _transparent;

  /// Nearest colour index by 15-bit colour, worked out when first needed.
  final Int16List _nearest = Int16List(32768)..fillRange(0, 32768, -1);

  static int _key(int r, int g, int b) =>
      (r >> 3) << 10 | (g >> 3) << 5 | b >> 3;

  factory _Palette.of(
    List<Uint8List> frames, {
    required int maxColors,
    required bool transparent,
  }) {
    final count = Int32List(32768);
    final sumR = Float64List(32768),
        sumG = Float64List(32768),
        sumB = Float64List(32768);
    for (final frame in frames) {
      for (var p = 0; p < frame.length; p += 4) {
        if (transparent && frame[p + 3] < 128) continue;
        final r = frame[p], g = frame[p + 1], b = frame[p + 2];
        final k = _key(r, g, b);
        count[k]++;
        sumR[k] += r;
        sumG[k] += g;
        sumB[k] += b;
      }
    }
    final bins = <_Bin>[
      for (var k = 0; k < 32768; k++)
        if (count[k] > 0)
          _Bin(
            (sumR[k] / count[k]).round(),
            (sumG[k] / count[k]).round(),
            (sumB[k] / count[k]).round(),
            count[k],
          ),
    ];
    final colors = <int>[
      if (transparent) 0,
      ...[for (final box in _medianCut(bins, maxColors)) box.average()],
    ];
    if (colors.isEmpty) colors.add(0);
    return _Palette(colors, transparent);
  }

  /// Writes the colour index of each of [rgba]'s pixels into [out].
  void index(Uint8List rgba, Uint8List out) {
    for (var p = 0, i = 0; p < rgba.length; p += 4, i++) {
      if (_transparent && rgba[p + 3] < 128) {
        out[i] = 0;
        continue;
      }
      final k = _key(rgba[p], rgba[p + 1], rgba[p + 2]);
      var nearest = _nearest[k];
      if (nearest < 0) {
        nearest = _nearest[k] = _closest(rgba[p], rgba[p + 1], rgba[p + 2]);
      }
      out[i] = nearest;
    }
  }

  int _closest(int r, int g, int b) {
    var best = _transparent ? 1 : 0;
    var bestDistance = 1 << 30;
    for (var i = _transparent ? 1 : 0; i < colors.length; i++) {
      final c = colors[i];
      final dr = ((c >> 16) & 0xFF) - r,
          dg = ((c >> 8) & 0xFF) - g,
          db = (c & 0xFF) - b;
      // Weighted as the eye sees: green most, blue least.
      final d = 3 * dr * dr + 4 * dg * dg + 2 * db * db;
      if (d < bestDistance) {
        bestDistance = d;
        best = i;
      }
    }
    return best;
  }
}

final class _Bin {
  const _Bin(this.r, this.g, this.b, this.count);
  final int r, g, b, count;
  int channel(int c) => c == 0
      ? r
      : c == 1
      ? g
      : b;
}

final class _Box {
  _Box(this.bins);
  final List<_Bin> bins;

  late final int population = bins.fold(0, (sum, bin) => sum + bin.count);

  /// The channel the box spreads widest along, and how wide.
  late final (int, int) widest = () {
    var channel = 0, range = -1;
    for (var c = 0; c < 3; c++) {
      var lo = 255, hi = 0;
      for (final bin in bins) {
        final v = bin.channel(c);
        if (v < lo) lo = v;
        if (v > hi) hi = v;
      }
      if (hi - lo > range) {
        range = hi - lo;
        channel = c;
      }
    }
    return (channel, range);
  }();

  int average() {
    var r = 0.0, g = 0.0, b = 0.0, n = 0;
    for (final bin in bins) {
      r += bin.r * bin.count;
      g += bin.g * bin.count;
      b += bin.b * bin.count;
      n += bin.count;
    }
    return (r / n).round() << 16 | (g / n).round() << 8 | (b / n).round();
  }
}

/// Splits [bins] into at most [maxColors] boxes, each time halving (by
/// pixel count) the box that spreads widest, weighted by how many pixels
/// it holds.
List<_Box> _medianCut(List<_Bin> bins, int maxColors) {
  if (bins.isEmpty) return const [];
  final boxes = [_Box(bins)];
  while (boxes.length < maxColors) {
    _Box? pick;
    var pickScore = 0.0;
    var pickChannel = 0;
    for (final box in boxes) {
      if (box.bins.length < 2) continue;
      final (channel, range) = box.widest;
      final score = range * box.population.toDouble();
      if (range > 0 && score > pickScore) {
        pick = box;
        pickScore = score;
        pickChannel = channel;
      }
    }
    if (pick == null) break;
    pick.bins.sort(
      (a, b) => a.channel(pickChannel).compareTo(b.channel(pickChannel)),
    );
    final half = pick.population / 2;
    var seen = 0, split = 1;
    for (var i = 0; i < pick.bins.length - 1; i++) {
      seen += pick.bins[i].count;
      if (seen >= half) {
        split = i + 1;
        break;
      }
      split = i + 1;
    }
    boxes
      ..remove(pick)
      ..add(_Box(pick.bins.sublist(0, split)))
      ..add(_Box(pick.bins.sublist(split)));
  }
  return boxes;
}

/// GIF's variable-length LZW, 8-bit pixels, in sub-blocks.
final class _Lzw {
  static const _clear = 256, _end = 257;

  // The dictionary, (prefix code << 8 | pixel) → code. Entries count only
  // when stamped with this pass's generation, so clearing it is one bump.
  final Int32List _codes = Int32List(4096 << 8);
  final Int32List _stamps = Int32List(4096 << 8);
  int _generation = 0;

  void encode(Uint8List indices, _Bytes out) {
    final bits = _Bits(out);
    var codeSize = 9;
    var next = _end + 1;
    _generation++;
    bits.write(_clear, codeSize);
    var prefix = indices[0];
    for (var i = 1; i < indices.length; i++) {
      final k = indices[i];
      final key = prefix << 8 | k;
      if (_stamps[key] == _generation) {
        prefix = _codes[key];
        continue;
      }
      bits.write(prefix, codeSize);
      if (next == 4096) {
        bits.write(_clear, codeSize);
        next = _end + 1;
        codeSize = 9;
        _generation++;
      } else {
        if (next >= 1 << codeSize) codeSize++;
        _stamps[key] = _generation;
        _codes[key] = next++;
      }
      prefix = k;
    }
    bits
      ..write(prefix, codeSize)
      ..write(_end, codeSize)
      ..finish();
  }
}

/// Packs codes least significant bit first into sub-blocks of up to 255
/// bytes, each led by its length.
final class _Bits {
  _Bits(this._out);
  final _Bytes _out;
  final Uint8List _block = Uint8List(255);
  int _blockLength = 0;
  int _value = 0, _count = 0;

  void write(int code, int size) {
    _value |= code << _count;
    _count += size;
    while (_count >= 8) {
      _put(_value & 0xFF);
      _value >>= 8;
      _count -= 8;
    }
  }

  void _put(int byte) {
    _block[_blockLength++] = byte;
    if (_blockLength == 255) _flush();
  }

  void _flush() {
    if (_blockLength == 0) return;
    _out
      ..byte(_blockLength)
      ..bytes(Uint8List.sublistView(_block, 0, _blockLength));
    _blockLength = 0;
  }

  void finish() {
    if (_count > 0) {
      _put(_value & 0xFF);
      _value = 0;
      _count = 0;
    }
    _flush();
    _out.byte(0);
  }
}

/// A growing byte buffer.
final class _Bytes {
  Uint8List _data = Uint8List(1 << 16);
  int _length = 0;

  void _room(int more) {
    if (_length + more <= _data.length) return;
    var size = _data.length * 2;
    while (size < _length + more) {
      size *= 2;
    }
    _data = Uint8List(size)..setRange(0, _length, _data);
  }

  void byte(int value) {
    _room(1);
    _data[_length++] = value & 0xFF;
  }

  void bytes(List<int> values) {
    _room(values.length);
    _data.setRange(_length, _length + values.length, values);
    _length += values.length;
  }

  void u16(int value) => this
    ..byte(value)
    ..byte(value >> 8);

  void ascii(String text) => bytes(text.codeUnits);

  Uint8List take() => Uint8List.sublistView(_data, 0, _length);
}
