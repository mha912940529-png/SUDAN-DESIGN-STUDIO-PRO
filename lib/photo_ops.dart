import 'dart:math';
import 'dart:typed_data';

// عمليات البكسل لاستوديو الصور. دوال خالصة تعمل على RGBA مباشرة
// (بلا ضرب مسبق في الشفافية) حتى تنفذ في الخلفية وتُختبر وحدها.

class Pixels {
  Pixels(this.w, this.h, this.data);
  final int w, h;
  final Uint8List data;
  Pixels copy() => Pixels(w, h, Uint8List.fromList(data));
}

// ───── أدوات الضبط ─────

class Adjust {
  const Adjust(this.key, this.label, this.group, [this.min = -100]);
  final String key, label, group;
  final double min;
}

const adjustments = <Adjust>[
  Adjust('brightness', 'السطوع', 'adjust'),
  Adjust('contrast', 'التباين', 'adjust'),
  Adjust('saturation', 'التشبع', 'adjust'),
  Adjust('exposure', 'التعريض', 'adjust'),
  Adjust('gamma', 'جاما', 'adjust'),
  Adjust('fade', 'البهتان', 'adjust', 0),
  Adjust('temperature', 'الحرارة', 'color'),
  Adjust('tint', 'الصبغة', 'color'),
  Adjust('vibrance', 'الحيوية', 'color'),
  Adjust('hue', 'تدرج اللون', 'color'),
  Adjust('highlights', 'الإضاءات', 'light'),
  Adjust('shadows', 'الظلال', 'light'),
  Adjust('whites', 'الأبيض', 'light'),
  Adjust('blacks', 'الأسود', 'light'),
  Adjust('dehaze', 'إزالة الضباب', 'light', 0),
  Adjust('sharpness', 'الحدة', 'detail', 0),
  Adjust('clarity', 'الوضوح', 'detail'),
  Adjust('blur', 'الضبابية', 'detail', 0),
  Adjust('vignette', 'تعتيم الأطراف', 'detail', 0),
];

int _byte(double v) => v <= 0 ? 0 : (v >= 255 ? 255 : v.round());

void applyAdjust(Pixels p, Map<String, double> values) {
  double v(String k) => (values[k] ?? 0) / 100;
  if (values.values.every((x) => x == 0)) return;
  final dehaze = v('dehaze');
  final exposure = pow(2, v('exposure')).toDouble();
  final brightness = v('brightness') * 80;
  final contrast = 1 + v('contrast') * 0.8 + dehaze * 0.4;
  final gamma = pow(2, -v('gamma')).toDouble();
  final fade = v('fade') * 70;
  final black = -v('blacks') * 40 + dehaze * 30;
  final white = 255 - v('whites') * 40;

  Uint8List lut(double gain) {
    final table = Uint8List(256);
    for (var i = 0; i < 256; i++) {
      var x = i * exposure * gain;
      x = (x - black) * 255 / (white - black);
      x = (x - 128) * contrast + 128 + brightness;
      x = 255 * pow((x / 255).clamp(0.0, 1.0), gamma).toDouble();
      table[i] = _byte(fade + x * (255 - fade) / 255);
    }
    return table;
  }

  final t = v('temperature'), tint = v('tint');
  final lr = lut(1 + t * 0.2 + tint * 0.05);
  final lg = lut(1 - tint * 0.15);
  final lb = lut(1 - t * 0.2 + tint * 0.05);

  final shadows = v('shadows') * 90, highlights = v('highlights') * 90;
  final saturation = 1 + v('saturation') + dehaze * 0.25;
  final vibrance = v('vibrance');
  final angle = (values['hue'] ?? 0) * pi / 180;
  final c = cos(angle), s = sin(angle) / sqrt(3), k = (1 - c) / 3;
  final colorful = saturation != 1 || vibrance != 0 || angle != 0;

  final d = p.data;
  for (var i = 0; i < d.length; i += 4) {
    var r = lr[d[i]].toDouble(),
        g = lg[d[i + 1]].toDouble(),
        b = lb[d[i + 2]].toDouble();
    if (shadows != 0 || highlights != 0) {
      final l = (0.299 * r + 0.587 * g + 0.114 * b) / 255;
      final add = shadows * (1 - l) * (1 - l) + highlights * l * l;
      r += add;
      g += add;
      b += add;
    }
    if (colorful) {
      if (angle != 0) {
        final nr = r * (c + k) + g * (k - s) + b * (k + s);
        final ng = r * (k + s) + g * (c + k) + b * (k - s);
        final nb = r * (k - s) + g * (k + s) + b * (c + k);
        r = nr;
        g = ng;
        b = nb;
      }
      final l = 0.299 * r + 0.587 * g + 0.114 * b;
      final spread = (max(r, max(g, b)) - min(r, min(g, b))) / 255;
      final amount = saturation + vibrance * (1 - spread.clamp(0.0, 1.0));
      r = l + (r - l) * amount;
      g = l + (g - l) * amount;
      b = l + (b - l) * amount;
    }
    d[i] = _byte(r);
    d[i + 1] = _byte(g);
    d[i + 2] = _byte(b);
  }

  // التأثيرات المكانية: نصف القطر نسبي حتى تطابق المعاينة الصورة الكاملة
  final side = min(p.w, p.h);
  if (v('clarity') != 0) unsharp(p, max(2, side ~/ 40), v('clarity') * 0.8);
  if (v('sharpness') > 0) unsharp(p, max(1, side ~/ 600), v('sharpness') * 2);
  if (v('blur') > 0) boxBlur(p, max(1, (v('blur') * side / 40).round()));
  if (v('vignette') > 0) vignette(p, v('vignette'));
}

// ───── الضبابية والحدة ─────

void _blurLine(Uint8List src, Uint8List dst, int start, int step, int n,
    int radius) {
  for (var c = 0; c < 4; c++) {
    var sum = 0;
    for (var i = -radius; i <= radius; i++) {
      sum += src[start + i.clamp(0, n - 1).toInt() * step + c];
    }
    final size = radius * 2 + 1;
    for (var i = 0; i < n; i++) {
      dst[start + i * step + c] = sum ~/ size;
      final next = i + radius + 1, prev = i - radius;
      sum += src[start + (next < n ? next : n - 1) * step + c] -
          src[start + (prev > 0 ? prev : 0) * step + c];
    }
  }
}

void boxBlur(Pixels p, int radius, {bool vertical = true}) {
  if (radius < 1) return;
  final temp = Uint8List(p.data.length);
  for (var y = 0; y < p.h; y++) {
    _blurLine(p.data, temp, y * p.w * 4, 4, p.w, radius);
  }
  if (!vertical) {
    p.data.setAll(0, temp);
    return;
  }
  for (var x = 0; x < p.w; x++) {
    _blurLine(temp, p.data, x * 4, p.w * 4, p.h, radius);
  }
}

void unsharp(Pixels p, int radius, double amount) {
  final soft = p.copy();
  boxBlur(soft, radius);
  final d = p.data, s = soft.data;
  for (var i = 0; i < d.length; i += 4) {
    for (var c = 0; c < 3; c++) {
      d[i + c] = _byte(d[i + c] + (d[i + c] - s[i + c]) * amount);
    }
  }
}

void vignette(Pixels p, double amount) {
  final d = p.data;
  for (var y = 0; y < p.h; y++) {
    final dy = (y / p.h - 0.5) * 2;
    for (var x = 0; x < p.w; x++) {
      final dx = (x / p.w - 0.5) * 2;
      final k = 1 - amount * ((dx * dx + dy * dy) / 2);
      final i = (y * p.w + x) * 4;
      for (var c = 0; c < 3; c++) {
        d[i + c] = _byte(d[i + c] * k);
      }
    }
  }
}

// ───── الفلاتر ─────

class PhotoFilter {
  const PhotoFilter(this.id, this.name, this.group, this.values,
      {this.mono = false, this.tone = 0});
  final String id, name, group;
  final Map<String, double> values;
  final bool mono;
  final int tone; // لون RGB يمزج بخفة فوق الصورة، صفر يعني بلا لون
}

const filters = <PhotoFilter>[
  PhotoFilter('natural', 'طبيعي', 'أساسي',
      {'vibrance': 25, 'contrast': 8, 'shadows': 8}),
  PhotoFilter('cinematic', 'سينمائي', 'سينمائي',
      {'contrast': 22, 'saturation': -12, 'temperature': -12, 'shadows': -8},
      tone: 0x1E5F74),
  PhotoFilter('vintage', 'عتيق', 'قديم',
      {'fade': 25, 'saturation': -25, 'temperature': 22}, tone: 0xC9A227),
  PhotoFilter('retro', 'ريترو', 'قديم',
      {'fade': 18, 'contrast': 15, 'hue': -12, 'temperature': 18},
      tone: 0xE76F51),
  PhotoFilter('bw', 'أبيض وأسود', 'أحادي', {'contrast': 15}, mono: true),
  PhotoFilter('film1', 'Film 01', 'أفلام', {'fade': 15, 'temperature': 10}),
  PhotoFilter('film2', 'Film 02', 'أفلام',
      {'contrast': 18, 'saturation': -18, 'tint': -10}),
  PhotoFilter('film3', 'Film 03', 'أفلام',
      {'fade': 22, 'temperature': -14, 'vibrance': 20}),
  PhotoFilter('film4', 'Film 04', 'أفلام',
      {'contrast': 28, 'shadows': -14, 'saturation': 10}),
  PhotoFilter('film5', 'Film 05', 'أفلام',
      {'fade': 30, 'contrast': -10, 'tint': 12}),
  PhotoFilter('portrait', 'بورتريه', 'أشخاص',
      {'exposure': 8, 'shadows': 18, 'temperature': 8, 'clarity': -10}),
  PhotoFilter('skin', 'البشرة', 'أشخاص',
      {'brightness': 6, 'clarity': -22, 'vibrance': 12}, tone: 0xF4B6A0),
  PhotoFilter('warm', 'دافئ', 'ألوان', {'temperature': 35, 'vibrance': 10}),
  PhotoFilter('cool', 'بارد', 'ألوان', {'temperature': -35, 'contrast': 8}),
  PhotoFilter('cream', 'كريمي', 'ألوان',
      {'fade': 18, 'brightness': 8, 'temperature': 15}, tone: 0xFFF1D0),
  PhotoFilter('amber', 'كهرماني', 'ألوان',
      {'temperature': 30, 'contrast': 10}, tone: 0xFFB000),
  PhotoFilter('moon', 'ضوء القمر', 'أجواء',
      {'temperature': -40, 'saturation': -40, 'exposure': -12},
      tone: 0x274690),
  PhotoFilter('herbal', 'عشبي', 'أجواء',
      {'tint': -28, 'saturation': -8, 'fade': 10}, tone: 0x6A994E),
  PhotoFilter('mood', 'مزاجي', 'أجواء',
      {'exposure': -10, 'contrast': 25, 'saturation': -28}, tone: 0x3D315B),
  PhotoFilter('old', 'أيام زمان', 'قديم', {'fade': 35, 'contrast': -8},
      mono: true, tone: 0x8D6E4A),
];

void applyFilter(Pixels p, String id, double strength) {
  final f = filters.where((f) => f.id == id);
  if (f.isEmpty || strength <= 0) return;
  final filter = f.first;
  final out = p.copy();
  final d = out.data;
  if (filter.mono) {
    for (var i = 0; i < d.length; i += 4) {
      final l = _byte(0.299 * d[i] + 0.587 * d[i + 1] + 0.114 * d[i + 2]);
      d[i] = l;
      d[i + 1] = l;
      d[i + 2] = l;
    }
  }
  applyAdjust(out, filter.values);
  if (filter.tone != 0) {
    final tone = [
      (filter.tone >> 16) & 255,
      (filter.tone >> 8) & 255,
      filter.tone & 255,
    ];
    final mix = filter.mono ? 0.3 : 0.12;
    for (var i = 0; i < d.length; i += 4) {
      for (var c = 0; c < 3; c++) {
        d[i + c] = _byte(d[i + c] * (1 - mix) + tone[c] * mix);
      }
    }
  }
  _blend(p, out, strength);
}

void _blend(Pixels base, Pixels top, double amount) {
  final a = amount.clamp(0.0, 1.0).toDouble();
  final d = base.data, t = top.data;
  for (var i = 0; i < d.length; i++) {
    d[i] = _byte(d[i] + (t[i] - d[i]) * a);
  }
}

// ───── المؤثرات ─────

const effects = <String, String>{
  'convex': 'محدب',
  'lens': 'عدسة',
  'wave': 'تموج',
  'rgb': 'RGB',
  'chroma': 'زيغ لوني',
  'glitch': 'خلل رقمي',
  'tv': 'تلفاز',
  'scanlines': 'خطوط مسح',
  'noise': 'تشويش',
  'grain': 'حبيبات فيلم',
  'texture': 'ملمس ورق',
  'pixelate': 'بكسلة',
  'halftone': 'نقاط طباعة',
  'gaussian': 'ضبابية ناعمة',
  'motion': 'ضبابية حركة',
  'glow': 'توهج',
  'sharpen': 'تحديد',
  'vignette': 'تعتيم الأطراف',
  'leak': 'تسرب ضوء',
  'light': 'إضاءة',
  'retro': 'ريترو',
  'artistic': 'فني',
  'double': 'تعريض مزدوج',
};

// يعيد تشكيل الصورة: لكل نقطة ناتجة نحدد موضعها في الأصل
Pixels _warp(Pixels p, Offset2 Function(double x, double y) from) {
  final out = Uint8List(p.data.length);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final s = from(x / p.w, y / p.h);
      final sx = (s.x * p.w).floor().clamp(0, p.w - 1).toInt();
      final sy = (s.y * p.h).floor().clamp(0, p.h - 1).toInt();
      final i = (y * p.w + x) * 4, j = (sy * p.w + sx) * 4;
      out[i] = p.data[j];
      out[i + 1] = p.data[j + 1];
      out[i + 2] = p.data[j + 2];
      out[i + 3] = p.data[j + 3];
    }
  }
  return Pixels(p.w, p.h, out);
}

class Offset2 {
  const Offset2(this.x, this.y);
  final double x, y;
}

// يزيح قناتي الأحمر والأزرق؛ مع radial يكبر الإزاحة نحو الأطراف
void _split(Pixels p, double shift, {bool radial = false}) {
  final src = Uint8List.fromList(p.data);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final k = radial ? (x / p.w - 0.5) * 2 : 1.0;
      final s = (shift * k).round();
      final i = (y * p.w + x) * 4;
      final r = (y * p.w + (x + s).clamp(0, p.w - 1).toInt()) * 4;
      final b = (y * p.w + (x - s).clamp(0, p.w - 1).toInt()) * 4;
      p.data[i] = src[r];
      p.data[i + 2] = src[b + 2];
    }
  }
}

void _noise(Pixels p, double amount, int cell, {bool colored = false}) {
  final random = Random(7);
  final cols = p.w ~/ cell + 1;
  final row = List.generate(cols * 3, (_) => 0.0);
  for (var y = 0; y < p.h; y++) {
    if (y % cell == 0) {
      for (var i = 0; i < row.length; i++) {
        row[i] = (random.nextDouble() - 0.5) * amount;
      }
    }
    for (var x = 0; x < p.w; x++) {
      final i = (y * p.w + x) * 4, n = (x ~/ cell) * 3;
      for (var c = 0; c < 3; c++) {
        p.data[i + c] = _byte(p.data[i + c] + row[colored ? n + c : n]);
      }
    }
  }
}

void _darkLines(Pixels p, double amount, int gap) {
  for (var y = 0; y < p.h; y++) {
    if ((y ~/ gap).isEven) continue;
    for (var x = 0; x < p.w; x++) {
      final i = (y * p.w + x) * 4;
      for (var c = 0; c < 3; c++) {
        p.data[i + c] = _byte(p.data[i + c] * (1 - amount));
      }
    }
  }
}

// ضوء ملون يضاف بطريقة Screen حول نقطة
void _light(Pixels p, double cx, double cy, List<int> color, double amount) {
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final dx = x / p.w - cx, dy = y / p.h - cy;
      final k = amount * max(0.0, 1 - sqrt(dx * dx + dy * dy) * 1.4);
      if (k <= 0) continue;
      final i = (y * p.w + x) * 4;
      for (var c = 0; c < 3; c++) {
        final v = p.data[i + c];
        p.data[i + c] = _byte(v + (255 - v) * color[c] / 255 * k);
      }
    }
  }
}

// يرجع صورة جديدة بعد المؤثر بقوة بين 0 و1
Pixels applyEffect(Pixels p, String id, double k, {Pixels? second}) {
  if (k <= 0) return p;
  final side = min(p.w, p.h);
  Offset2 radial(double x, double y, double power) {
    final dx = x - 0.5, dy = y - 0.5;
    final f = 1 + power * (dx * dx + dy * dy - 0.25);
    return Offset2(0.5 + dx * f, 0.5 + dy * f);
  }

  switch (id) {
    case 'convex':
      return _warp(p, (x, y) => radial(x, y, k * 1.6));
    case 'lens':
      return _warp(p, (x, y) => radial(x, y, -k * 0.9));
    case 'wave':
      return _warp(
          p,
          (x, y) => Offset2(x + sin(y * pi * 10) * 0.03 * k,
              y + sin(x * pi * 8) * 0.02 * k));
    case 'rgb':
      _split(p, k * p.w / 40);
    case 'chroma':
      _split(p, k * p.w / 30, radial: true);
    case 'glitch':
      final random = Random(3);
      final shifts = List.generate(
          24,
          (_) => random.nextDouble() < 0.4
              ? (random.nextDouble() - 0.5) * 0.25 * k
              : 0.0);
      final out = _warp(p, (x, y) => Offset2(x + shifts[(y * 23).floor()], y));
      _split(out, k * p.w / 60);
      return out;
    case 'tv':
      _split(p, k * p.w / 120);
      _darkLines(p, k * 0.35, max(1, p.h ~/ 240));
      _noise(p, k * 60, max(1, side ~/ 500));
    case 'scanlines':
      _darkLines(p, k * 0.6, max(1, p.h ~/ 160));
    case 'noise':
      _noise(p, k * 160, max(1, side ~/ 700), colored: true);
    case 'grain':
      _noise(p, k * 90, max(1, side ~/ 450));
    case 'texture':
      _noise(p, k * 45, max(2, side ~/ 200));
      _noise(p, k * 25, max(1, side ~/ 600));
    case 'pixelate':
      final cell = max(2, (k * side / 18).round());
      return _warp(
          p,
          (x, y) => Offset2(((x * p.w) ~/ cell * cell + cell / 2) / p.w,
              ((y * p.h) ~/ cell * cell + cell / 2) / p.h));
    case 'halftone':
      final cell = max(4, (side / 90).round());
      for (var y = 0; y < p.h; y++) {
        for (var x = 0; x < p.w; x++) {
          final i = (y * p.w + x) * 4;
          final l = (0.299 * p.data[i] +
                  0.587 * p.data[i + 1] +
                  0.114 * p.data[i + 2]) /
              255;
          final dx = x % cell - cell / 2, dy = y % cell - cell / 2;
          final dot = sqrt(dx * dx + dy * dy) < (1 - l) * cell * 0.7;
          final tone = dot ? 0 : 255;
          for (var c = 0; c < 3; c++) {
            p.data[i + c] = _byte(p.data[i + c] * (1 - k) + tone * k);
          }
        }
      }
    case 'gaussian':
      final r = max(1, (k * side / 80).round());
      for (var i = 0; i < 3; i++) {
        boxBlur(p, r);
      }
    case 'motion':
      boxBlur(p, max(1, (k * p.w / 25).round()), vertical: false);
    case 'glow':
      final soft = p.copy();
      boxBlur(soft, max(2, side ~/ 50));
      for (var i = 0; i < p.data.length; i += 4) {
        for (var c = 0; c < 3; c++) {
          final a = p.data[i + c], b = soft.data[i + c];
          p.data[i + c] = _byte(a + (255 - a) * b / 255 * k * 0.8);
        }
      }
    case 'sharpen':
      unsharp(p, max(1, side ~/ 500), k * 3);
    case 'vignette':
      vignette(p, k);
    case 'leak':
      _light(p, 0.05, 0.2, const [255, 90, 20], k);
      _light(p, 0.95, 0.9, const [255, 40, 140], k * 0.7);
    case 'light':
      _light(p, 0.5, 0.25, const [255, 245, 220], k);
    case 'retro':
      final out = p.copy();
      applyAdjust(out, const {'fade': 25, 'temperature': 30, 'contrast': 12});
      vignette(out, 0.35);
      _blend(p, out, k);
    case 'artistic':
      final step = 16 + (k * 70).round();
      for (var i = 0; i < p.data.length; i += 4) {
        for (var c = 0; c < 3; c++) {
          p.data[i + c] = _byte((p.data[i + c] ~/ step * step + step / 2));
        }
      }
      applyAdjust(p, {'saturation': 35 * k});
    case 'double':
      final other = second;
      if (other == null) break;
      for (var y = 0; y < p.h; y++) {
        for (var x = 0; x < p.w; x++) {
          final i = (y * p.w + x) * 4;
          final j =
              ((y * other.h ~/ p.h) * other.w + (x * other.w ~/ p.w)) * 4;
          for (var c = 0; c < 3; c++) {
            final a = p.data[i + c], b = other.data[j + c];
            p.data[i + c] = _byte(a + (255 - a) * b / 255 * k);
          }
        }
      }
  }
  return p;
}

// ───── وصفة التعديل غير المدمرة ─────

class Recipe {
  Recipe({
    Map<String, double>? adjust,
    this.filter = '',
    this.strength = 1,
    List<(String, double)>? effects,
  })  : adjust = adjust ?? {},
        effects = effects ?? [];

  final Map<String, double> adjust;
  String filter;
  double strength;
  final List<(String, double)> effects; // بالترتيب الذي تنفذ به

  bool get isEmpty =>
      filter.isEmpty && effects.isEmpty && adjust.values.every((v) => v == 0);

  Recipe copy() => Recipe(
        adjust: Map.of(adjust),
        filter: filter,
        strength: strength,
        effects: List.of(effects),
      );
}

typedef RenderJob = ({Pixels base, Recipe recipe, Pixels? second});

// ينفذ الوصفة على نسخة من الأصل، فيبقى الأصل كما هو
Pixels render(RenderJob job) {
  var p = job.base.copy();
  applyFilter(p, job.recipe.filter, job.recipe.strength);
  applyAdjust(p, job.recipe.adjust);
  for (final e in job.recipe.effects) {
    p = applyEffect(p, e.$1, e.$2, second: job.second);
  }
  return p;
}

// تصغير بمتوسط المربعات للمعاينة السريعة
Pixels shrink(Pixels p, int maxSide) {
  final scale = max(p.w, p.h) / maxSide;
  if (scale <= 1) return p.copy();
  final w = max(1, (p.w / scale).round()), h = max(1, (p.h / scale).round());
  final out = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    final y0 = y * p.h ~/ h, y1 = max(y0 + 1, (y + 1) * p.h ~/ h);
    for (var x = 0; x < w; x++) {
      final x0 = x * p.w ~/ w, x1 = max(x0 + 1, (x + 1) * p.w ~/ w);
      for (var c = 0; c < 4; c++) {
        var sum = 0;
        for (var yy = y0; yy < y1; yy++) {
          for (var xx = x0; xx < x1; xx++) {
            sum += p.data[(yy * p.w + xx) * 4 + c];
          }
        }
        out[(y * w + x) * 4 + c] = sum ~/ ((y1 - y0) * (x1 - x0));
      }
    }
  }
  return Pixels(w, h, out);
}

// يمسح المنطقة المتصلة المشابهة للون النقطة الملموسة
Pixels eraseAt((Pixels, double, double, double) job) {
  final (source, nx, ny, tolerance) = job;
  final p = source.copy();
  final w = p.w, h = p.h, d = p.data;
  final start = ((ny * h).floor().clamp(0, h - 1).toInt() * w +
      (nx * w).floor().clamp(0, w - 1).toInt());
  final r = d[start * 4], g = d[start * 4 + 1], b = d[start * 4 + 2];
  final limit = tolerance * tolerance * 3;
  final seen = Uint8List(w * h);
  final stack = <int>[start];
  seen[start] = 1;
  while (stack.isNotEmpty) {
    final i = stack.removeLast();
    final dr = d[i * 4] - r, dg = d[i * 4 + 1] - g, db = d[i * 4 + 2] - b;
    if (dr * dr + dg * dg + db * db > limit) continue;
    d[i * 4 + 3] = 0;
    final x = i % w, y = i ~/ w;
    for (final n in [
      if (x > 0) i - 1,
      if (x < w - 1) i + 1,
      if (y > 0) i - w,
      if (y < h - 1) i + w,
    ]) {
      if (seen[n] == 0) {
        seen[n] = 1;
        stack.add(n);
      }
    }
  }
  return p;
}
