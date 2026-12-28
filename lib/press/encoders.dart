import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

// مرمزات التصدير: JPEG باختزال الألوان، وTIFF، وبيانات PNG

const chromaSamplings = <String, (int, int)>{
  '4:4:4': (1, 1),
  '4:2:2': (2, 1),
  '4:2:0': (2, 2),
  '4:1:1': (4, 1),
};

const _zigzag = [
  0, 1, 8, 16, 9, 2, 3, 10, 17, 24, 32, 25, 18, 11, 4, 5, 12, 19, 26, 33, 40,
  48, 41, 34, 27, 20, 13, 6, 7, 14, 21, 28, 35, 42, 49, 56, 57, 50, 43, 36, 29,
  22, 15, 23, 30, 37, 44, 51, 58, 59, 52, 45, 38, 31, 39, 46, 53, 60, 61, 54,
  47, 55, 62, 63,
];

const _lumaQ = [
  16, 11, 10, 16, 24, 40, 51, 61, 12, 12, 14, 19, 26, 58, 60, 55, 14, 13, 16,
  24, 40, 57, 69, 56, 14, 17, 22, 29, 51, 87, 80, 62, 18, 22, 37, 56, 68, 109,
  103, 77, 24, 35, 55, 64, 81, 104, 113, 92, 49, 64, 78, 87, 103, 121, 120,
  101, 72, 92, 95, 98, 112, 100, 103, 99,
];

const _chromaQ = [
  17, 18, 24, 47, 99, 99, 99, 99, 18, 21, 26, 66, 99, 99, 99, 99, 24, 26, 56,
  99, 99, 99, 99, 99, 47, 66, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99,
  99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99,
  99, 99, 99, 99, 99, 99, 99,
];

// جداول هوفمان القياسية: عدد الرموز لكل طول ثم الرموز
const _dcLumaN = [0, 1, 5, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0];
const _dcChromaN = [0, 3, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0];
const _dcValues = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11];
const _acLumaN = [0, 2, 1, 3, 3, 2, 4, 3, 5, 5, 4, 4, 0, 0, 1, 125];
const _acChromaN = [0, 2, 1, 2, 4, 4, 3, 4, 7, 5, 4, 4, 0, 1, 2, 119];

List<int> _bytes(String hex) => [
      for (var i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16)
    ];

final _acLuma = _bytes(
    '01020300041105122131410613516107227114328191a1082342b1c11552d1f0'
    '24336272 82090a161718191a25262728292a3435363738393a434445464748'
    '494a535455565758595a636465666768696a737475767778797a838485868788'
    '898a92939495969798999aa2a3a4a5a6a7a8a9aab2b3b4b5b6b7b8b9bac2c3c4'
    'c5c6c7c8c9cad2d3d4d5d6d7d8d9dae1e2e3e4e5e6e7e8e9eaf1f2f3f4f5f6f7'
    'f8f9fa'
        .replaceAll(' ', ''));
final _acChroma = _bytes(
    '000102031104052131061241510761711322328108144291a1b1c109233352f0'
    '156272d10a162434e125f11718191a262728292a35363738393a434445464748'
    '494a535455565758595a636465666768696a737475767778797a828384858687'
    '88898a92939495969798999aa2a3a4a5a6a7a8a9aab2b3b4b5b6b7b8b9bac2c3'
    'c4c5c6c7c8c9cad2d3d4d5d6d7d8d9dae2e3e4e5e6e7e8e9eaf2f3f4f5f6f7f8'
    'f9fa');

class _Huffman {
  _Huffman(this.counts, this.values) {
    var code = 0, k = 0;
    for (var length = 1; length <= 16; length++) {
      for (var i = 0; i < counts[length - 1]; i++) {
        codes[values[k]] = code++;
        sizes[values[k]] = length;
        k++;
      }
      code <<= 1;
    }
  }
  final List<int> counts, values;
  final codes = List<int>.filled(256, 0);
  final sizes = List<int>.filled(256, 0);
}

class _Bits {
  _Bits(this.out);
  final BytesBuilder out;
  final _buffer = Uint8List(65536);
  var _length = 0, _acc = 0, _count = 0;

  void _byte(int b) {
    _buffer[_length++] = b;
    if (_length == _buffer.length) _flush();
  }

  void _flush() {
    out.add(Uint8List.fromList(Uint8List.sublistView(_buffer, 0, _length)));
    _length = 0;
  }

  void put(int code, int size) {
    _acc = (_acc << size) | (code & ((1 << size) - 1));
    _count += size;
    while (_count >= 8) {
      _count -= 8;
      final b = (_acc >> _count) & 0xFF;
      _byte(b);
      if (b == 0xFF) _byte(0);
    }
    _acc &= (1 << _count) - 1;
  }

  void close() {
    if (_count > 0) put(0x7F, 8 - _count);
    _flush();
  }
}

List<int> _marker(int code, List<int> data) =>
    [0xFF, code, (data.length + 2) >> 8, (data.length + 2) & 0xFF, ...data];

// JPEG أساسي. rgba بأربعة بايتات لكل بكسل
Uint8List encodeJpeg(Uint8List rgba, int width, int height,
    {int quality = 92,
    String sampling = '4:4:4',
    int dpi = 72,
    Uint8List? icc,
    String comment = ''}) {
  final (sx, sy) = chromaSamplings[sampling]!;
  final q = quality.clamp(1, 100).toInt();
  final scale = q < 50 ? 5000 ~/ q : 200 - q * 2;
  List<int> table(List<int> base) =>
      [for (final v in base) ((v * scale + 50) ~/ 100).clamp(1, 255)];
  final qLuma = table(_lumaQ), qChroma = table(_chromaQ);

  final dcL = _Huffman(_dcLumaN, _dcValues), acL = _Huffman(_acLumaN, _acLuma);
  final dcC = _Huffman(_dcChromaN, _dcValues),
      acC = _Huffman(_acChromaN, _acChroma);

  final out = BytesBuilder();
  out.add([0xFF, 0xD8]);
  out.add(_marker(0xE0, [
    ...ascii.encode('JFIF'), 0, 1, 1, 1, //
    dpi >> 8, dpi & 0xFF, dpi >> 8, dpi & 0xFF, 0, 0,
  ]));
  if (icc != null) {
    const part = 65519;
    final total = (icc.length / part).ceil();
    for (var i = 0; i < total; i++) {
      out.add(_marker(0xE2, [
        ...ascii.encode('ICC_PROFILE'), 0, i + 1, total,
        ...icc.sublist(i * part, min(icc.length, (i + 1) * part)),
      ]));
    }
  }
  if (comment.isNotEmpty) out.add(_marker(0xFE, utf8.encode(comment)));
  out.add(_marker(0xDB, [0, for (final i in _zigzag) qLuma[i]]));
  out.add(_marker(0xDB, [1, for (final i in _zigzag) qChroma[i]]));
  out.add(_marker(0xC0, [
    8, height >> 8, height & 0xFF, width >> 8, width & 0xFF, 3, //
    1, (sx << 4) | sy, 0, 2, 0x11, 1, 3, 0x11, 1,
  ]));
  for (final (id, h) in [(0x00, dcL), (0x10, acL), (0x01, dcC), (0x11, acC)]) {
    out.add(_marker(0xC4, [id, ...h.counts, ...h.values]));
  }
  out.add(_marker(0xDA, [3, 1, 0x00, 2, 0x11, 3, 0x11, 0, 63, 0]));

  // معاملات التحويل
  final cosines = Float64List(64);
  for (var u = 0; u < 8; u++) {
    final c = u == 0 ? sqrt(0.125) : 0.5;
    for (var x = 0; x < 8; x++) {
      cosines[u * 8 + x] = c * cos((2 * x + 1) * u * pi / 16);
    }
  }
  final bits = _Bits(out);
  final temp = Float64List(64);
  final coded = Int32List(64);
  final previous = [0, 0, 0];

  void encode(Float64List block, List<int> quant, _Huffman dc, _Huffman ac,
      int component) {
    for (var y = 0; y < 8; y++) {
      for (var u = 0; u < 8; u++) {
        var sum = 0.0;
        for (var x = 0; x < 8; x++) {
          sum += block[y * 8 + x] * cosines[u * 8 + x];
        }
        temp[y * 8 + u] = sum;
      }
    }
    for (var k = 0; k < 64; k++) {
      final i = _zigzag[k], u = i % 8, v = i ~/ 8;
      var sum = 0.0;
      for (var y = 0; y < 8; y++) {
        sum += temp[y * 8 + u] * cosines[v * 8 + y];
      }
      coded[k] = (sum / quant[i]).round();
    }
    void value(int v, _Huffman table, int run) {
      var magnitude = v.abs(), size = 0;
      while (magnitude > 0) {
        magnitude >>= 1;
        size++;
      }
      final symbol = (run << 4) | size;
      bits.put(table.codes[symbol], table.sizes[symbol]);
      if (size > 0) bits.put(v < 0 ? v - 1 : v, size);
    }

    value(coded[0] - previous[component], dc, 0);
    previous[component] = coded[0];
    var run = 0;
    for (var k = 1; k < 64; k++) {
      if (coded[k] == 0) {
        run++;
        continue;
      }
      while (run > 15) {
        bits.put(ac.codes[0xF0], ac.sizes[0xF0]);
        run -= 16;
      }
      value(coded[k], ac, run);
      run = 0;
    }
    if (run > 0) bits.put(ac.codes[0], ac.sizes[0]);
  }

  final mw = 8 * sx, mh = 8 * sy;
  final yy = Float64List(mw * mh), cb = Float64List(mw * mh);
  final cr = Float64List(mw * mh);
  final block = Float64List(64);
  for (var my = 0; my < height; my += mh) {
    for (var mx = 0; mx < width; mx += mw) {
      for (var j = 0; j < mh; j++) {
        final row = min(my + j, height - 1) * width;
        for (var i = 0; i < mw; i++) {
          final column = min(mx + i, width - 1);
          final p = (row + column) * 4;
          final r = rgba[p], g = rgba[p + 1], b = rgba[p + 2];
          yy[j * mw + i] = 0.299 * r + 0.587 * g + 0.114 * b - 128;
          cb[j * mw + i] = -0.168736 * r - 0.331264 * g + 0.5 * b;
          cr[j * mw + i] = 0.5 * r - 0.418688 * g - 0.081312 * b;
        }
      }
      for (var by = 0; by < sy; by++) {
        for (var bx = 0; bx < sx; bx++) {
          for (var j = 0; j < 8; j++) {
            for (var i = 0; i < 8; i++) {
              block[j * 8 + i] = yy[(by * 8 + j) * mw + bx * 8 + i];
            }
          }
          encode(block, qLuma, dcL, acL, 0);
        }
      }
      for (final (component, plane) in [(1, cb), (2, cr)]) {
        for (var j = 0; j < 8; j++) {
          for (var i = 0; i < 8; i++) {
            var sum = 0.0;
            for (var y = 0; y < sy; y++) {
              for (var x = 0; x < sx; x++) {
                sum += plane[(j * sy + y) * mw + i * sx + x];
              }
            }
            block[j * 8 + i] = sum / (sx * sy);
          }
        }
        encode(block, qChroma, dcC, acC, component);
      }
    }
  }
  bits.close();
  out.add([0xFF, 0xD9]);
  return out.takeBytes();
}

// TIFF بضغط Deflate دون فقدان، مع الكثافة وملف ICC والعنوان والمؤلف
Uint8List encodeTiff(Uint8List rgba, int width, int height,
    {int dpi = 72, Uint8List? icc, String title = '', String author = ''}) {
  final pixels = Uint8List.fromList(zlib.encode(rgba));
  // (الوسم، النوع، العدد، البيانات)
  Uint8List shorts(List<int> v) {
    final d = ByteData(v.length * 2);
    for (var i = 0; i < v.length; i++) {
      d.setUint16(i * 2, v[i], Endian.little);
    }
    return d.buffer.asUint8List();
  }

  Uint8List longs(List<int> v) {
    final d = ByteData(v.length * 4);
    for (var i = 0; i < v.length; i++) {
      d.setUint32(i * 4, v[i], Endian.little);
    }
    return d.buffer.asUint8List();
  }

  Uint8List text(String s) => Uint8List.fromList([...utf8.encode(s), 0]);
  final entries = <(int, int, int, Uint8List)>[
    (256, 4, 1, longs([width])),
    (257, 4, 1, longs([height])),
    (258, 3, 4, shorts([8, 8, 8, 8])),
    (259, 3, 1, shorts([8])),
    (262, 3, 1, shorts([2])),
    if (title.isNotEmpty) (270, 2, text(title).length, text(title)),
    (273, 4, 1, longs([8])),
    (277, 3, 1, shorts([4])),
    (278, 4, 1, longs([height])),
    (279, 4, 1, longs([pixels.length])),
    (282, 5, 1, longs([dpi, 1])),
    (283, 5, 1, longs([dpi, 1])),
    (296, 3, 1, shorts([2])),
    if (author.isNotEmpty) (315, 2, text(author).length, text(author)),
    (338, 3, 1, shorts([2])),
    if (icc != null) (34675, 7, icc.length, icc),
  ];
  final body = BytesBuilder()..add(pixels);
  if (body.length.isOdd) body.addByte(0);
  final offsets = <int>[];
  for (final (_, _, _, data) in entries) {
    if (data.length <= 4) {
      offsets.add(0);
      continue;
    }
    offsets.add(8 + body.length);
    body.add(data);
    if (body.length.isOdd) body.addByte(0);
  }
  final ifd = 8 + body.length;
  final out = BytesBuilder()
    ..add([0x49, 0x49, 42, 0])
    ..add(longs([ifd]))
    ..add(body.takeBytes())
    ..add(shorts([entries.length]));
  for (var i = 0; i < entries.length; i++) {
    final (tag, type, count, data) = entries[i];
    out
      ..add(shorts([tag, type]))
      ..add(longs([count]))
      ..add(data.length <= 4
          ? Uint8List.fromList([...data, ...List.filled(4 - data.length, 0)])
          : longs([offsets[i]]));
  }
  out.add(longs([0]));
  return out.takeBytes();
}

final _crcTable = List<int>.generate(256, (n) {
  var c = n;
  for (var k = 0; k < 8; k++) {
    c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
  }
  return c;
});

int _crc(List<int> bytes) {
  var c = 0xFFFFFFFF;
  for (final b in bytes) {
    c = _crcTable[(c ^ b) & 0xFF] ^ (c >> 8);
  }
  return c ^ 0xFFFFFFFF;
}

// يضيف الكثافة وملف ICC والبيانات الوصفية بعد رأس PNG
Uint8List pngWithInfo(Uint8List png,
    {int dpi = 72, Uint8List? icc, String title = '', String author = ''}) {
  List<int> chunk(String type, List<int> data) {
    final body = [...ascii.encode(type), ...data];
    final head = ByteData(4)..setUint32(0, data.length);
    final tail = ByteData(4)..setUint32(0, _crc(body));
    return [...head.buffer.asUint8List(), ...body, ...tail.buffer.asUint8List()];
  }

  final meter = (dpi / 0.0254).round();
  final density = ByteData(9)
    ..setUint32(0, meter)
    ..setUint32(4, meter)
    ..setUint8(8, 1);
  List<int> words(String key, String value) =>
      chunk('iTXt', [...ascii.encode(key), 0, 0, 0, 0, 0, ...utf8.encode(value)]);
  // رأس الملف 8 بايت ثم IHDR بطول 25
  const cut = 33;
  final out = BytesBuilder()..add(png.sublist(0, cut));
  if (icc != null) {
    out.add(chunk('iCCP', [...ascii.encode('ICC'), 0, 0, ...zlib.encode(icc)]));
  }
  out.add(chunk('pHYs', density.buffer.asUint8List()));
  if (title.isNotEmpty) out.add(words('Title', title));
  if (author.isNotEmpty) out.add(words('Author', author));
  // أي كثافة أو ملف لون سابق يحذف حتى لا يتكرر
  var at = cut;
  while (at + 12 <= png.length) {
    final length = ByteData.sublistView(png, at, at + 4).getUint32(0);
    final type = ascii.decode(png.sublist(at + 4, at + 8));
    final end = at + 12 + length;
    final drop = type == 'pHYs' || (icc != null && (type == 'sRGB' || type == 'iCCP'));
    if (!drop) out.add(Uint8List.sublistView(png, at, end));
    at = end;
  }
  return out.takeBytes();
}
