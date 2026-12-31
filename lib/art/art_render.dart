import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import '../photo_render.dart';
import 'art_engine.dart';
import 'art_layers.dart';

// تركيب العمل الفني: الخلفية، عناصر الطلاء، الشخص، ثم اللمسات الأخيرة

class ArtStyle {
  const ArtStyle(this.id, this.name, this.group, this.knobs,
      {this.subject = false});
  final String id, name, group;
  final Set<String> knobs; // أدوات التحكم التي تؤثر فعلاً في هذا النمط
  final bool subject; // يحتاج قص الشخص من الخلفية
}

const artGroups = ['رش الألوان', 'سيلويت', 'دمج مزدوج', 'رسم فني'];

const _splash = {
  'strength', 'color', 'density', 'brush', 'spread', 'sharpness', 'palette',
  'background'
};
const _double = {'strength', 'color', 'sharpness', 'background'};
const _paint = {'strength', 'color', 'brush', 'sharpness'};

const artStyles = <ArtStyle>[
  ArtStyle('splash', 'رش ملوّن', 'رش الألوان', _splash, subject: true),
  ArtStyle('explosion', 'انفجار طلاء', 'رش الألوان', _splash, subject: true),
  ArtStyle('splatter', 'بقع وتنقيط', 'رش الألوان', _splash, subject: true),
  ArtStyle('drip', 'طلاء سائل', 'رش الألوان', _splash, subject: true),
  ArtStyle('strokes', 'ضربات فرشاة', 'رش الألوان', _splash, subject: true),
  ArtStyle('inksplash', 'بورتريه حبر', 'رش الألوان', _splash, subject: true),
  ArtStyle('expressive', 'تعبيري', 'رش الألوان', {..._splash, 'detail'},
      subject: true),
  ArtStyle('plain', 'بدون طلاء', 'رش الألوان',
      {'personSize', 'personX', 'color', 'sharpness', 'background'},
      subject: true),
  ArtStyle('pop', 'عزل لوني', 'رش الألوان', {'strength', 'color', 'sharpness'},
      subject: true),
  ArtStyle('sil_black', 'سيلويت أسود', 'سيلويت', {'background'},
      subject: true),
  ArtStyle('sil_color', 'سيلويت ملوّن', 'سيلويت',
      {'color', 'density', 'spread', 'palette', 'background'},
      subject: true),
  ArtStyle('sil_africa', 'غروب أفريقي', 'سيلويت', {'color', 'spread'},
      subject: true),
  ArtStyle('sil_splash', 'سيلويت مرشوش', 'سيلويت', _splash, subject: true),
  ArtStyle('dx_photo', 'مع صورك', 'دمج مزدوج', _double, subject: true),
  ArtStyle('dx_sunset', 'مع الغروب', 'دمج مزدوج', _double, subject: true),
  ArtStyle('dx_city', 'مع المدينة', 'دمج مزدوج', _double, subject: true),
  ArtStyle('dx_nature', 'مع الطبيعة', 'دمج مزدوج', _double, subject: true),
  ArtStyle('oil', 'زيتي', 'رسم فني', _paint),
  ArtStyle('watercolor', 'ألوان مائية', 'رسم فني', {..._paint, 'abstraction'}),
  ArtStyle('acrylic', 'أكريليك', 'رسم فني',
      {..._paint, 'detail', 'abstraction', 'spread'}),
  ArtStyle('brush', 'فرشاة رقمية', 'رسم فني',
      {..._paint, 'detail', 'abstraction', 'spread'}),
  ArtStyle('ink', 'رسم حبر', 'رسم فني',
      {'strength', 'brush', 'detail', 'abstraction', 'sharpness'}),
  ArtStyle('cartoon', 'كرتوني', 'رسم فني', {..._paint, 'detail', 'abstraction'}),
  ArtStyle('vector', 'بوستر مسطح', 'رسم فني',
      {'strength', 'color', 'detail', 'abstraction', 'sharpness'}),
  ArtStyle('canvas', 'على قماش', 'رسم فني', _paint),
];

const artPalettes = <String, List<int>>{
  'زاهية': [0xFFE63946, 0xFFFFB703, 0xFF2BC016, 0xFF00B4D8, 0xFFFF6B00, 0xFF8338EC],
  'دافئة': [0xFFD00000, 0xFFF48C06, 0xFFFFBA08, 0xFF9D0208, 0xFFE85D04, 0xFF6A040F],
  'باردة': [0xFF023E8A, 0xFF0096C7, 0xFF48CAE4, 0xFF2A9D8F, 0xFF5E60CE, 0xFF80FFDB],
  'أفريقية': [0xFFC1440E, 0xFFE9A820, 0xFF1B7F4B, 0xFF7B2D12, 0xFFF25C05, 0xFF12343B],
  'من صورتك': [],
};

@immutable
class ArtParams {
  const ArtParams({
    this.strength = 0.85,
    this.color = 1.1,
    this.density = 0.6,
    this.brush = 0.45,
    this.detail = 0.6,
    this.sharpness = 0.15,
    this.abstraction = 0.35,
    this.spread = 0.5,
    this.seed = 7,
    this.palette = 'زاهية',
    this.background = 'white',
    this.backgroundColor = 0xFFF3E9D7,
    this.personSize = 1,
    this.personX = 0.5,
  });
  final double strength, color, density, brush, detail, sharpness;
  final double abstraction, spread;
  final int seed, backgroundColor;
  // حجم الشخص وموضعه الأفقي في نمط «بدون طلاء»
  final double personSize, personX;
  final String palette, background;

  ArtParams copyWith({
    double? strength,
    double? color,
    double? density,
    double? brush,
    double? detail,
    double? sharpness,
    double? abstraction,
    double? spread,
    int? seed,
    int? backgroundColor,
    String? palette,
    String? background,
    double? personSize,
    double? personX,
  }) =>
      ArtParams(
        strength: strength ?? this.strength,
        color: color ?? this.color,
        density: density ?? this.density,
        brush: brush ?? this.brush,
        detail: detail ?? this.detail,
        sharpness: sharpness ?? this.sharpness,
        abstraction: abstraction ?? this.abstraction,
        spread: spread ?? this.spread,
        seed: seed ?? this.seed,
        backgroundColor: backgroundColor ?? this.backgroundColor,
        palette: palette ?? this.palette,
        background: background ?? this.background,
        personSize: personSize ?? this.personSize,
        personX: personX ?? this.personX,
      );
}

class ArtSource {
  ArtSource._(this.photo, this.cutout, this.bounds, this.colors);
  final ui.Image photo;
  final ui.Image? cutout; // الشخص وحده على شفافية
  final Rect bounds; // مكان الشخص بنسب من 0 إلى 1
  final List<int> colors; // ألوان من الصورة

  static Future<ArtSource> create(ui.Image photo, ui.Image? cutout) async {
    var bounds = const Rect.fromLTWH(0, 0, 1, 1);
    if (cutout != null) {
      final small = await readPixels(await _scaled(cutout, 160));
      var l = small.w, t = small.h, r = 0, b = 0;
      for (var y = 0; y < small.h; y++) {
        for (var x = 0; x < small.w; x++) {
          if (small.data[(y * small.w + x) * 4 + 3] > 40) {
            l = min(l, x);
            r = max(r, x + 1);
            t = min(t, y);
            b = max(b, y + 1);
          }
        }
      }
      if (r > l && b > t) {
        bounds =
            Rect.fromLTRB(l / small.w, t / small.h, r / small.w, b / small.h);
      }
    }
    final tiny = await readPixels(await _scaled(cutout ?? photo, 48));
    final found = <int, int>{};
    for (var i = 0; i < tiny.data.length; i += 4) {
      final r = tiny.data[i], g = tiny.data[i + 1], b = tiny.data[i + 2];
      final int spread = max<int>(r, max<int>(g, b)) - min<int>(r, min<int>(g, b));
      if (tiny.data[i + 3] < 200 || spread < 40) continue;
      final key = ((r >> 5) << 6) | ((g >> 5) << 3) | (b >> 5);
      found[key] = (found[key] ?? 0) + spread;
    }
    final top = found.keys.toList()
      ..sort((a, b) => found[b]!.compareTo(found[a]!));
    final colors = [
      for (final k in top.take(6))
        0xFF000000 |
            (((k >> 6) * 32 + 16) << 16) |
            ((((k >> 3) & 7) * 32 + 16) << 8) |
            ((k & 7) * 32 + 16),
    ];
    return ArtSource._(photo, cutout, bounds, colors);
  }
}

Future<ui.Image> _scaled(ui.Image image, int maxSide) {
  final k = maxSide / max(image.width, image.height);
  final size = Size((image.width * k).roundToDouble(),
      (image.height * k).roundToDouble());
  return _record(size, (c) => _draw(c, image, Offset.zero & size));
}

Future<ui.Image> _record(Size size, void Function(Canvas) paint) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, Offset.zero & size);
  paint(canvas);
  final picture = recorder.endRecording();
  final image =
      await picture.toImage(max(1, size.width.round()), max(1, size.height.round()));
  picture.dispose();
  return image;
}

void _draw(Canvas c, ui.Image image, Rect dst, [Paint? paint]) =>
    c.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        dst,
        paint ?? (Paint()..filterQuality = FilterQuality.medium));

void _cover(Canvas c, ui.Image image, Rect dst, [Paint? paint]) {
  final src = Size(image.width.toDouble(), image.height.toDouble());
  final fit = applyBoxFit(BoxFit.cover, src, dst.size);
  c.drawImageRect(
      image,
      Alignment.center.inscribe(fit.source, Offset.zero & src),
      dst,
      paint ?? (Paint()..filterQuality = FilterQuality.medium));
}

ColorFilter _saturation(double s, [double contrast = 1]) {
  const r = 0.299, g = 0.587, b = 0.114;
  final i = 1 - s;
  final o = 128 * (1 - contrast);
  return ColorFilter.matrix([
    contrast * (i * r + s), contrast * i * g, contrast * i * b, 0, o,
    contrast * i * r, contrast * (i * g + s), contrast * i * b, 0, o,
    contrast * i * r, contrast * i * g, contrast * (i * b + s), 0, o,
    0, 0, 0, 1, 0,
  ]);
}

// ───── عناصر الطلاء ─────

class _Splash {
  _Splash(this.canvas, this.size, this.rnd, this.colors);
  final Canvas canvas;
  final Size size;
  final Random rnd;
  final List<int> colors;

  double get unit => size.shortestSide / 100;
  Color color([double alpha = 1]) =>
      Color(colors[rnd.nextInt(colors.length)]).withOpacity(alpha);
  double range(double a, double b) => a + rnd.nextDouble() * (b - a);

  // بقعة بحواف غير منتظمة وأشواك متطايرة وقطرات حولها
  void blob(Offset at, double r, Color c) {
    final path = Path();
    const n = 46;
    for (var i = 0; i <= n; i++) {
      final a = i / n * 2 * pi;
      final k = i % n == 0
          ? 1.0
          : range(0.72, 1.12) + (rnd.nextInt(9) == 0 ? range(0.3, 0.9) : 0);
      final p = at + Offset(cos(a), sin(a)) * r * k;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path..close(), Paint()..color = c);
    for (var i = 0; i < 9; i++) {
      final a = range(0, 2 * pi);
      final dir = Offset(cos(a), sin(a));
      final from = at + dir * r * 0.8;
      final to = at + dir * r * range(1.3, 2.1);
      final side = Offset(-dir.dy, dir.dx) * r * range(0.02, 0.07);
      canvas.drawPath(
          Path()
            ..moveTo(from.dx + side.dx, from.dy + side.dy)
            ..lineTo(to.dx, to.dy)
            ..lineTo(from.dx - side.dx, from.dy - side.dy)
            ..close(),
          Paint()..color = c);
      canvas.drawCircle(
          to + dir * r * range(0.05, 0.3), r * range(0.02, 0.09), Paint()..color = c);
    }
    dots(at, r * 2.2, c, 26, r * 0.09);
  }

  // غسلة مائية واسعة ناعمة الأطراف
  void wash(Offset at, double r, Color c) {
    final path = Path();
    for (var i = 0; i <= 14; i++) {
      final a = i / 14 * 2 * pi;
      final p = at + Offset(cos(a), sin(a)) * r * range(0.6, 1.25);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
        path..close(),
        Paint()
          ..color = c
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.22));
  }

  void dots(Offset at, double reach, Color c, int count, double biggest) {
    final paint = Paint()..color = c;
    for (var i = 0; i < count; i++) {
      final a = range(0, 2 * pi);
      final d = reach * sqrt(rnd.nextDouble());
      final k = rnd.nextDouble();
      canvas.drawCircle(at + Offset(cos(a), sin(a)) * d,
          max(0.6, biggest * k * k * k + unit * 0.15), paint);
    }
  }

  // ضربة فرشاة من شعيرات كثيرة تتفاوت في الشفافية والطول
  void stroke(Offset from, double angle, double length, double width, Color c) {
    final dir = Offset(cos(angle), sin(angle));
    final side = Offset(-dir.dy, dir.dx);
    final bend = side * range(-0.18, 0.18) * length;
    final bristles = max(8, (width / max(1, unit * 0.32)).round()).clamp(8, 60);
    for (var i = 0; i < bristles; i++) {
      final off = side * width * (i / bristles - 0.5);
      final s = from + off + dir * range(-0.06, 0.12) * length;
      final e = from + off * 0.7 + dir * length * range(0.6, 1.08);
      final m = (s + e) / 2 + bend;
      canvas.drawPath(
          Path()
            ..moveTo(s.dx, s.dy)
            ..quadraticBezierTo(m.dx, m.dy, e.dx, e.dy),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = width / bristles * range(1.2, 2.6)
            ..color = c.withOpacity((c.opacity * range(0.55, 1)).clamp(0, 1)));
    }
  }

  void drip(Offset from, double length, double width, Color c) {
    final paint = Paint()
      ..color = c
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    canvas.drawLine(from, from + Offset(0, length), paint);
    canvas.drawCircle(from + Offset(0, length), width * 0.85, paint);
  }
}

// ───── المشاهد المرسومة ─────

void paintBird(Canvas c, Offset at, double s, Color color) {
  c.drawPath(
      Path()
        ..moveTo(at.dx - s, at.dy - s * 0.35)
        ..quadraticBezierTo(at.dx - s * 0.4, at.dy - s * 0.5, at.dx, at.dy)
        ..quadraticBezierTo(at.dx + s * 0.4, at.dy - s * 0.5, at.dx + s, at.dy - s * 0.35)
        ..quadraticBezierTo(at.dx + s * 0.4, at.dy - s * 0.15, at.dx, at.dy + s * 0.25)
        ..quadraticBezierTo(at.dx - s * 0.4, at.dy - s * 0.15, at.dx - s, at.dy - s * 0.35)
        ..close(),
      Paint()..color = color);
}

// شجرة سنط: جذع متفرع وتاج مسطح
void paintAcacia(Canvas c, Offset foot, double h, Random rnd, Color color) {
  final trunk = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = h * 0.05;
  final fork = foot + Offset(h * 0.03, -h * 0.45);
  c.drawLine(foot, fork, trunk);
  for (final k in [-0.45, -0.18, 0.12, 0.42]) {
    final top = foot + Offset(h * k, -h * (0.78 + rnd.nextDouble() * 0.12));
    c.drawPath(
        Path()
          ..moveTo(fork.dx, fork.dy)
          ..quadraticBezierTo(fork.dx, top.dy + h * 0.16, top.dx, top.dy),
        trunk..strokeWidth = h * 0.022);
    for (var i = 0; i < 9; i++) {
      c.drawOval(
          Rect.fromCenter(
              center: top +
                  Offset((rnd.nextDouble() - 0.5) * h * 0.34,
                      (rnd.nextDouble() - 0.6) * h * 0.07),
              width: h * (0.14 + rnd.nextDouble() * 0.16),
              height: h * 0.065),
          Paint()..color = color);
    }
  }
}

void paintScene(Canvas c, Size s, String scene, Random rnd) {
  final w = s.width, h = s.height;
  final rect = Offset.zero & s;
  void sky(List<int> colors) => c.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, h),
            [for (final v in colors) Color(v)],
            [for (var i = 0; i < colors.length; i++) i / (colors.length - 1)]));
  void hill(double base, double wave, Color color) {
    final path = Path()..moveTo(0, h);
    path.lineTo(0, base);
    for (var i = 1; i <= 6; i++) {
      path.quadraticBezierTo(w * (i - 0.5) / 6,
          base + (rnd.nextDouble() - 0.5) * wave, w * i / 6,
          base + (rnd.nextDouble() - 0.5) * wave * 0.5);
    }
    c.drawPath(path..lineTo(w, h)..close(), Paint()..color = color);
  }

  switch (scene) {
    case 'city':
      sky([0xFF14213D, 0xFF5E548E, 0xFFE0777D, 0xFFFFC971]);
      for (var layer = 0; layer < 2; layer++) {
        var x = -w * 0.02;
        final color = Color(layer == 0 ? 0xFF2B2D55 : 0xFF0D0F1F);
        while (x < w) {
          final bw = w * (0.06 + rnd.nextDouble() * 0.08);
          final bh = h * (0.16 + rnd.nextDouble() * (layer == 0 ? 0.42 : 0.28));
          final top = h - bh - (layer == 0 ? h * 0.1 : 0);
          c.drawRect(Rect.fromLTWH(x, top, bw, h - top), Paint()..color = color);
          for (var wy = top + bw * 0.18; wy < h; wy += bw * 0.28) {
            for (var wx = x + bw * 0.16; wx < x + bw * 0.8; wx += bw * 0.24) {
              if (rnd.nextDouble() < 0.4) {
                c.drawRect(Rect.fromLTWH(wx, wy, bw * 0.1, bw * 0.13),
                    Paint()..color = const Color(0xFFFFD166));
              }
            }
          }
          x += bw * 1.06;
        }
      }
    case 'nature':
      sky([0xFF0B3C49, 0xFF2A9D8F, 0xFFBDE0C8, 0xFFFDF0D5]);
      hill(h * 0.62, h * 0.12, const Color(0xFF52796F));
      hill(h * 0.74, h * 0.1, const Color(0xFF2F5D50));
      hill(h * 0.88, h * 0.06, const Color(0xFF16302B));
      for (var i = 0; i < 16; i++) {
        final x = rnd.nextDouble() * w;
        final y = h * (0.68 + rnd.nextDouble() * 0.3);
        final th = h * (0.08 + rnd.nextDouble() * 0.14);
        for (var k = 0; k < 4; k++) {
          final ty = y - th * (0.2 + k * 0.22);
          final half = th * 0.26 * (1 - k * 0.18);
          c.drawPath(
              Path()
                ..moveTo(x - half, ty)
                ..lineTo(x, ty - th * 0.36)
                ..lineTo(x + half, ty)
                ..close(),
              Paint()..color = const Color(0xFF10251F));
        }
      }
      for (var i = 0; i < 9; i++) {
        paintBird(c, Offset(rnd.nextDouble() * w, h * rnd.nextDouble() * 0.4),
            w * 0.018, const Color(0xFF10251F));
      }
    case 'desert':
      sky([0xFFF6E7C8, 0xFFF0B66A, 0xFFDD7F3A, 0xFF8A3B16]);
      // ضربات أفقية عريضة كملمس اللوحة
      for (var i = 0; i < 70; i++) {
        final y = rnd.nextDouble() * h * 0.66;
        final len = w * (0.15 + rnd.nextDouble() * 0.5);
        final x = rnd.nextDouble() * w - len / 2;
        c.drawRect(
            Rect.fromLTWH(x, y, len, h * (0.006 + rnd.nextDouble() * 0.03)),
            Paint()
              ..color = Color(const [
                0x66FFF4DC, 0x44C9781F, 0x3347928A, 0x55E9A23B
              ][rnd.nextInt(4)]));
      }
      hill(h * 0.68, h * 0.14, const Color(0xFFC76A2B));
      hill(h * 0.78, h * 0.1, const Color(0xFF9C4A1C));
      hill(h * 0.9, h * 0.06, const Color(0xFF5E2A10));
    default: // غروب أفريقي
      sky([0xFF3D0C11, 0xFFB23A0E, 0xFFF77F00, 0xFFFFD166]);
      c.drawCircle(Offset(w * 0.3, h * 0.5), w * 0.17,
          Paint()..color = const Color(0xFFFFF1B8));
      hill(h * 0.82, h * 0.05, const Color(0xFF5A1D0C));
      hill(h * 0.9, h * 0.04, const Color(0xFF1B0A05));
      const dark = Color(0xFF1B0A05);
      paintAcacia(c, Offset(w * 0.15, h * 0.9), h * 0.3, rnd, dark);
      paintAcacia(c, Offset(w * 0.82, h * 0.88), h * 0.36, rnd, dark);
      paintAcacia(c, Offset(w * 0.58, h * 0.9), h * 0.14, rnd, dark);
      for (var i = 0; i < 8; i++) {
        paintBird(c, Offset(w * (0.4 + rnd.nextDouble() * 0.55), h * (0.08 + rnd.nextDouble() * 0.28)),
            w * 0.02, dark);
      }
  }
}

// ───── التركيب ─────

Future<ui.Image> renderArt(ArtSource src, ArtStyle style, ArtParams p,
    {int maxSide = 900,
    List<ui.Image> extras = const [],
    List<ArtLayer> layers = const []}) async {
  if (style.subject && src.cutout == null) {
    throw StateError('هذا النمط يحتاج قص الشخص من الخلفية');
  }
  if (style.id == 'dx_photo' && extras.isEmpty) {
    throw StateError('أضف صورة ثانية للدمج');
  }
  final k = maxSide / max(src.photo.width, src.photo.height);
  final size = Size((src.photo.width * k).roundToDouble(),
      (src.photo.height * k).roundToDouble());
  final image = switch (style.group) {
    'رسم فني' => await _painting(src, style, p, size, layers),
    _ => await _composed(src, style, p, size, extras, layers),
  };
  if (p.sharpness <= 0.01 || !style.knobs.contains('sharpness')) return image;
  final sharp =
      await compute(sharpen, (await readPixels(image), p.sharpness));
  return toImage(sharp);
}

Future<ui.Image> _painting(ArtSource src, ArtStyle style, ArtParams p,
    Size size, List<ArtLayer> layers) async {
  final original = await _record(
      size, (c) => _draw(c, src.photo, Offset.zero & size));
  final pixels = await readPixels(original);
  ui.Image painted;
  if (style.id == 'acrylic' || style.id == 'brush') {
    final thick = style.id == 'acrylic';
    final strokes = await compute(
        brushStrokes,
        StrokeJob(pixels,
            brush: thick ? p.brush * 0.8 + 0.2 : p.brush * 0.6,
            detail: p.detail,
            abstraction: thick ? p.abstraction : p.abstraction * 0.6,
            seed: p.seed));
    final rnd = Random(p.seed);
    painted = await _record(size, (c) {
      _draw(c, src.photo, Offset.zero & size);
      final paint = Paint()..strokeCap = StrokeCap.round;
      for (final s in strokes) {
        final d = Offset(s.dx, s.dy) / 2;
        // التوزيع: ضربات منحرفة قليلاً عن مكانها
        final shift = p.spread > 0.55
            ? Offset(rnd.nextDouble() - 0.5, rnd.nextDouble() - 0.5) *
                (p.spread - 0.55) *
                s.width *
                3
            : Offset.zero;
        final at = Offset(s.x, s.y) + shift;
        c.drawLine(
            at - d,
            at + d,
            paint
              ..strokeWidth = s.width
              ..color = Color(s.color).withOpacity(thick ? 1 : 0.86));
        if (thick) {
          // لمعة الطلاء السميك
          c.drawLine(
              at - d * 0.6 - Offset(0, s.width * 0.22),
              at + d * 0.6 - Offset(0, s.width * 0.22),
              Paint()
                ..strokeCap = StrokeCap.round
                ..strokeWidth = s.width * 0.18
                ..color = const Color(0x2EFFFFFF));
        }
      }
    });
  } else {
    final kind = style.id == 'canvas' ? 'oil' : style.id;
    final result = await compute(
        paintFilter,
        PaintJob(pixels, kind,
            brush: style.id == 'canvas' ? p.brush * 0.5 : p.brush,
            detail: p.detail,
            abstraction: p.abstraction));
    painted = await toImage(result);
  }
  final out = await _record(size, (c) {
    final rect = Offset.zero & size;
    c.saveLayer(rect, Paint()..colorFilter = _saturation(p.color));
    _draw(c, src.photo, rect);
    _draw(c, painted, rect,
        Paint()..color = Color.fromRGBO(0, 0, 0, p.strength.clamp(0, 1)));
    c.restore();
    if (style.id == 'canvas') {
      final step = max(3.0, size.shortestSide / 220);
      final dark = Paint()
        ..color = const Color(0x17000000)
        ..strokeWidth = step * 0.3;
      final light = Paint()
        ..color = const Color(0x14FFFFFF)
        ..strokeWidth = step * 0.3;
      for (var x = 0.0; x < size.width; x += step) {
        c.drawLine(Offset(x, 0), Offset(x, size.height), dark);
        c.drawLine(Offset(x + step / 2, 0), Offset(x + step / 2, size.height), light);
      }
      for (var y = 0.0; y < size.height; y += step) {
        c.drawLine(Offset(0, y), Offset(size.width, y), dark);
        c.drawLine(Offset(0, y + step / 2), Offset(size.width, y + step / 2), light);
      }
    }
  });
  painted.dispose();
  if (layers.isEmpty) return out;
  // مع القص تدخل الطبقات خلف الشخص وداخله، وبدونه تكون كلها فوق الصورة
  final cutout = src.cutout;
  final layered = await _record(size, (c) {
    final rect = Offset.zero & size;
    _draw(c, out, rect);
    void place(String name) {
      for (final l in layers) {
        if (l.place == name) paintLayer(c, size, l);
      }
    }

    if (cutout == null) {
      place('behind');
      place('inside');
    } else {
      place('behind');
      c.saveLayer(rect, Paint());
      _draw(c, out, rect);
      _draw(c, cutout, rect, Paint()..blendMode = BlendMode.dstIn);
      c.restore();
      paintInside(c, size, layers, rect, (m) => _draw(c, cutout, rect, m));
    }
    place('front');
  });
  out.dispose();
  return layered;
}

Future<ui.Image> _composed(ArtSource src, ArtStyle style, ArtParams p,
    Size size, List<ui.Image> extras, List<ArtLayer> layers) async {
  final cutout = src.cutout!;
  final rect = Offset.zero & size;
  final w = size.width, h = size.height;
  final id = style.id;
  final splashy = style.group == 'رش الألوان' && id != 'pop' ||
      id == 'sil_splash' ||
      id == 'sil_color';
  // يصغر الشخص قليلاً ويُثبت من أسفل حتى يبقى للطلاء متسع حوله
  final plain = id == 'plain';
  final scale = plain
      ? p.personSize
      : (id == 'sil_africa' ? 0.76 : (splashy ? 0.86 : 1.0));
  final box = Rect.fromLTWH(
      w * (1 - scale) / 2 +
          (id == 'sil_africa' ? w * 0.14 : 0) +
          (plain ? w * (p.personX - 0.5) : 0),
      h * (1 - scale) * (id == 'sil_africa' || plain ? 1 : 0.75),
      w * scale,
      h * scale);
  final b = src.bounds;
  final person = Rect.fromLTRB(
      box.left + b.left * box.width,
      box.top + b.top * box.height,
      box.left + b.right * box.width,
      box.top + b.bottom * box.height);
  final head = Offset(person.center.dx, person.top + person.height * 0.22);
  final chest = Offset(person.center.dx, person.top + person.height * 0.62);
  var colors = artPalettes[p.palette] ?? artPalettes['زاهية']!;
  if (colors.isEmpty) {
    colors = src.colors.length >= 3 ? src.colors : artPalettes['زاهية']!;
  }
  if (id == 'inksplash') {
    colors = [0xFF111111, 0xFF1F1F1F, 0xFF3A3A3A, 0xFF111111, 0xFFB3121F];
  }

  ui.Image? painterly;
  if (id == 'expressive') {
    final base = await _record(size, (c) => _draw(c, cutout, rect));
    final strokes = await compute(
        brushStrokes,
        StrokeJob(await readPixels(base),
            brush: p.brush * 0.55,
            detail: p.detail,
            abstraction: 0.35,
            seed: p.seed));
    painterly = await _record(size, (c) {
      _draw(c, cutout, rect);
      final paint = Paint()..strokeCap = StrokeCap.round;
      for (final s in strokes) {
        final d = Offset(s.dx, s.dy) / 2;
        c.drawLine(
            Offset(s.x, s.y) - d,
            Offset(s.x, s.y) + d,
            paint
              ..strokeWidth = s.width
              ..color = Color(s.color).withOpacity(0.82));
      }
      // يعود الوجه من الصورة الأصلية حتى لا تتغير الملامح
      final face = Offset(
          src.bounds.center.dx * w,
          (src.bounds.top + src.bounds.height * 0.24) * h);
      final r = src.bounds.width * w * 0.3;
      c.saveLayer(rect, Paint());
      _draw(c, cutout, rect);
      c.drawRect(
          rect,
          Paint()
            ..blendMode = BlendMode.dstIn
            ..shader = ui.Gradient.radial(face, r,
                const [Color(0xF2000000), Color(0x00000000)], [0.6, 1]));
      c.restore();
    });
  }

  final subject = painterly ?? cutout;
  final amount = p.density;
  final reach = 0.55 + p.spread * 0.9;
  final big = 0.6 + p.brush;
  final alpha = 0.45 + p.strength * 0.55;

  final out = await _record(size, (c) {
    final rnd = Random(p.seed);
    final s = _Splash(c, size, rnd, colors);
    final u = s.unit;
    // كثافة الألوان تؤثر في العمل لا في لون الخلفية الذي اختاره المستخدم
    final tint = style.knobs.contains('color');
    void openTint() => c.saveLayer(rect, Paint()..colorFilter = _saturation(p.color));
    if (tint && id == 'sil_africa') openTint();
    // ── الخلفية ──
    switch (id) {
      case 'pop':
        _draw(c, src.photo, rect);
        _draw(
            c,
            src.photo,
            rect,
            Paint()
              ..colorFilter = _saturation(0)
              ..color = Color.fromRGBO(0, 0, 0, p.strength));
      case 'sil_africa':
        paintScene(c, size, 'sunset', Random(p.seed));
      default:
        if (p.background == 'desert') {
          paintScene(c, size, 'desert', Random(p.seed));
        } else if (p.background == 'white') {
          c.drawRect(rect, Paint()..color = const Color(0xFFFDFCFA));
        } else if (p.background == 'color') {
          c.drawRect(rect, Paint()..color = Color(p.backgroundColor));
        }
    }

    if (tint && id != 'sil_africa') openTint();

    Offset around(Offset centre, double rx, double ry) {
      final a = s.range(0, 2 * pi);
      return centre +
          Offset(cos(a) * rx * reach, sin(a) * ry * reach) * s.range(0.45, 1);
    }

    final rx = person.width * 0.55, ry = person.height * 0.45;
    // ── طلاء خلف الشخص ──
    if (const {'splash', 'expressive', 'splatter', 'drip', 'explosion', 'strokes'}
        .contains(id)) {
      for (var i = 0; i < 5 + amount * 5; i++) {
        s.wash(around(person.center, rx * 1.1, ry), u * s.range(9, 19),
            s.color(0.30 * alpha));
      }
    }
    switch (id) {
      case 'splash' || 'expressive' || 'inksplash' || 'sil_splash':
        for (var i = 0; i < 3 + amount * 8; i++) {
          s.blob(around(i.isEven ? head : chest, rx, ry * 0.7),
              u * s.range(4, 9) * big, s.color(alpha * s.range(0.75, 1)));
        }
        for (var i = 0; i < 4 + amount * 10; i++) {
          final from = around(chest, rx * 0.6, ry * 0.6);
          final away = (from - person.center).direction;
          s.stroke(from, away + s.range(-0.5, 0.5), u * s.range(18, 38) * reach,
              u * s.range(2.5, 7) * big, s.color(alpha));
        }
        s.dots(person.center, size.longestSide * 0.42 * reach, s.color(alpha),
            (amount * 220).round(), u * 1.5);
      case 'explosion':
        final core = Offset(person.center.dx, person.top + person.height * 0.4);
        for (var i = 0; i < 24 + amount * 60; i++) {
          final a = s.range(0, 2 * pi);
          final dir = Offset(cos(a), sin(a));
          final side = Offset(-dir.dy, dir.dx);
          final from = core + dir * u * s.range(8, 22);
          final to = core + dir * u * s.range(26, 62) * reach;
          final bend = (from + to) / 2 + side * u * s.range(-7, 7);
          final wide = side * u * s.range(0.3, 1.9) * big;
          // لسان طلاء منحنٍ يبدأ عريضاً وينتهي بقطرة
          c.drawPath(
              Path()
                ..moveTo(from.dx + wide.dx, from.dy + wide.dy)
                ..quadraticBezierTo(bend.dx, bend.dy, to.dx, to.dy)
                ..quadraticBezierTo(bend.dx - wide.dx * 0.4,
                    bend.dy - wide.dy * 0.4, from.dx - wide.dx, from.dy - wide.dy)
                ..close(),
              Paint()..color = s.color(alpha * s.range(0.7, 1)));
          final drop = s.color(alpha);
          c.drawCircle(to + dir * u * s.range(0, 3), u * s.range(0.3, 1.3) * big,
              Paint()..color = drop);
          if (i % 4 == 0) s.blob(to, u * s.range(1.2, 3.4) * big, drop);
        }
        for (var i = 0; i < 6; i++) {
          s.blob(around(core, rx * 0.6, ry * 0.6), u * s.range(7, 13) * big,
              s.color(alpha));
        }
        s.dots(core, size.longestSide * 0.5 * reach, s.color(alpha),
            (amount * 320).round(), u * 1.2);
      case 'splatter':
        for (var i = 0; i < 8 + amount * 26; i++) {
          s.blob(around(person.center, rx * 1.25, ry * 1.15),
              u * s.range(1.2, 5) * big, s.color(alpha));
        }
        s.dots(person.center, size.longestSide * 0.5 * reach, s.color(alpha),
            (amount * 500).round(), u * 1.7);
      case 'drip':
        for (var i = 0; i < 3 + amount * 6; i++) {
          final at = around(head, rx, ry * 0.5);
          final color = s.color(alpha);
          s.blob(at, u * s.range(5, 10) * big, color);
          for (var j = 0; j < 4; j++) {
            s.drip(at + Offset(u * s.range(-6, 6), u * 2),
                u * s.range(6, 32) * reach, u * s.range(0.5, 1.6) * big, color);
          }
        }
      case 'strokes':
        for (var i = 0; i < 8 + amount * 20; i++) {
          final y = person.top + person.height * s.range(0.05, 0.95);
          s.stroke(
              Offset(person.center.dx - rx * reach * s.range(0.8, 1.5), y + u * 8),
              -0.35 + s.range(-0.2, 0.2),
              person.width * reach * s.range(0.8, 1.5),
              u * s.range(4, 12) * big,
              s.color(alpha));
        }
      case 'sil_color':
        s.dots(person.center, size.longestSide * 0.4 * reach, s.color(0.9),
            (amount * 160).round(), u * 1.3);
      default:
        break;
    }

    void place(String name) {
      for (final l in layers) {
        if (l.place == name) paintLayer(c, size, l);
      }
    }

    place('behind');

    // ── الشخص ──
    void drawSubject([Paint? paint]) => _draw(c, subject, box, paint);
    Paint silhouette(Color color) =>
        Paint()..colorFilter = ColorFilter.mode(color, BlendMode.srcIn);
    switch (id) {
      case 'plain':
        drawSubject();
      case 'sil_black' || 'sil_africa' || 'sil_splash':
        drawSubject(silhouette(const Color(0xFF0B0908)));
        if (id == 'sil_splash') {
          c.saveLayer(rect, Paint());
          drawSubject();
          final full = Paint()..blendMode = BlendMode.srcIn;
          c.drawRect(rect, full..color = const Color(0xFF0B0908));
          c.saveLayer(rect, Paint()..blendMode = BlendMode.srcATop);
          for (var i = 0; i < 5 + amount * 8; i++) {
            s.stroke(
                around(chest, rx * 0.7, ry * 0.4),
                s.range(-1, 0.3),
                u * s.range(14, 30),
                u * s.range(2, 6) * big,
                s.color(alpha));
          }
          c.restore();
          c.restore();
        }
      case 'sil_color':
        c.saveLayer(rect, Paint());
        drawSubject();
        c.saveLayer(rect, Paint()..blendMode = BlendMode.srcIn);
        c.drawRect(
            person,
            Paint()
              ..shader = ui.Gradient.linear(person.topLeft, person.bottomRight,
                  [for (var i = 0; i < 4; i++) Color(colors[i % colors.length])],
                  [0, 0.35, 0.7, 1]));
        for (var i = 0; i < 14 + amount * 40; i++) {
          s.stroke(
              Offset(person.left + s.range(-0.2, 1) * person.width,
                  person.top + s.range(0, 1) * person.height),
              -0.5 + s.range(-0.4, 0.4),
              u * s.range(14, 34),
              u * s.range(2, 8),
              s.color(s.range(0.7, 1)));
        }
        c.restore();
        c.restore();
      case 'dx_photo' || 'dx_sunset' || 'dx_city' || 'dx_nature':
        final area = Rect.fromLTRB(max(0, person.left - w * 0.05), person.top,
            min(w, person.right + w * 0.05), h);
        void scene() {
          c.translate(area.left, area.top);
          final inner = Offset.zero & area.size;
          if (id == 'dx_photo') {
            _cover(c, extras.first, inner);
            // الصور الإضافية تتدرج من أسفل ثم من أعلى
            for (var i = 1; i < extras.length; i++) {
              final fromTop = i.isEven;
              c.saveLayer(inner, Paint());
              _cover(c, extras[i], inner);
              c.drawRect(
                  inner,
                  Paint()
                    ..blendMode = BlendMode.dstIn
                    ..shader = ui.Gradient.linear(
                        Offset(0, fromTop ? 0 : inner.height),
                        Offset(0, inner.height * (fromTop ? 0.6 : 0.4)),
                        const [Color(0xFF000000), Color(0x00000000)]));
              c.restore();
            }
          } else {
            paintScene(c, area.size, id.substring(3), Random(p.seed));
          }
          c.translate(-area.left, -area.top);
        }

        final k = p.strength;
        c.saveLayer(rect, Paint());
        drawSubject(Paint()..colorFilter = _saturation(0, 1.25));
        // المشهد داخل حدود الشخص، يشتد من الوجه نزولاً إلى الجسم
        c.saveLayer(rect, Paint()..blendMode = BlendMode.srcATop);
        scene();
        c.drawRect(
            rect,
            Paint()
              ..blendMode = BlendMode.dstIn
              ..shader = ui.Gradient.linear(
                  Offset(0, person.top),
                  Offset(0, person.bottom),
                  [
                    Color.fromRGBO(0, 0, 0, 0.75 * k),
                    Color.fromRGBO(0, 0, 0, 0.22 * k),
                    Color.fromRGBO(0, 0, 0, 0.3 * k),
                    Color.fromRGBO(0, 0, 0, k),
                    Color.fromRGBO(0, 0, 0, k),
                  ],
                  [0, 0.2, 0.36, 0.68, 1]));
        c.restore();
        // ظلال الشخص تظهر فوق المشهد
        c.saveLayer(
            rect,
            Paint()
              ..blendMode = BlendMode.multiply
              ..color = const Color(0x66000000));
        drawSubject(Paint()..colorFilter = _saturation(0, 1.3));
        c.restore();
        drawSubject(Paint()..blendMode = BlendMode.dstIn);
        c.restore();
      case 'pop':
        _draw(c, cutout, rect);
      case 'inksplash':
        drawSubject(Paint()..colorFilter = _saturation(1 - p.strength, 1.2));
      default:
        // تذوب أطراف الجسم السفلية في الطلاء
        c.saveLayer(rect, Paint());
        drawSubject();
        final from = person.bottom - person.height * 0.16;
        c.drawRect(
            rect,
            Paint()
              ..blendMode = BlendMode.dstOut
              ..shader = ui.Gradient.linear(Offset(0, from),
                  Offset(0, person.bottom), const [Color(0x00000000), Color(0xE6000000)]));
        // طلاء على الملابس فقط، ويبقى الوجه كما هو
        c.saveLayer(rect, Paint()..blendMode = BlendMode.srcATop);
        for (var i = 0; i < 3 + amount * 7; i++) {
          s.stroke(
              Offset(person.left + s.range(-0.1, 0.7) * person.width,
                  person.top + s.range(0.68, 0.95) * person.height),
              s.range(-0.8, 0.1),
              u * s.range(14, 34),
              u * s.range(2, 6) * big,
              s.color(alpha * 0.92));
        }
        c.restore();
        c.restore();
    }

    paintInside(c, size, layers, box, drawSubject);

    // ── لمسات أمام الشخص ──
    if (const {'splash', 'expressive', 'inksplash', 'sil_splash', 'strokes', 'drip', 'explosion', 'splatter'}
        .contains(id)) {
      final edge = person.bottom - person.height * 0.1;
      c.save();
      c.clipPath(Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(rect)
        ..addOval(Rect.fromCenter(
            center: head,
            width: person.width * 0.62,
            height: person.height * 0.5)));
      for (var i = 0; i < 4 + amount * 9; i++) {
        final x = person.left + s.range(0.08, 0.92) * person.width;
        final color = s.color(alpha);
        if (id == 'drip' || id == 'splash' || id == 'inksplash' || id == 'expressive') {
          s.drip(Offset(x, edge - u * s.range(0, 6)), u * s.range(4, 22) * reach,
              u * s.range(0.4, 1.5) * big, color);
        }
        if (i.isEven) {
          s.stroke(Offset(x - u * 12, edge + u * s.range(-5, 4)),
              s.range(-0.6, 0.1), u * s.range(14, 28), u * s.range(2, 6) * big, color);
        }
      }
      s.dots(chest, person.width * 0.8 * reach, s.color(alpha),
          (amount * 60).round(), u * 1.1);
      for (var i = 0; i < 3 + amount * 6; i++) {
        paintBird(c, around(head, rx * 1.3, ry), u * s.range(1.8, 3.6), s.color());
      }
      c.restore();
    }
    place('front');
    if (tint) c.restore();
  });
  painterly?.dispose();
  return out;
}
