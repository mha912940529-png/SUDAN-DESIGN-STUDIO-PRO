import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../shapes.dart';
import 'art_render.dart';

// طبقات يضيفها المستخدم فوق العمل الفني: أشكال ومشاهد وصور

// أشكال أصلية بمسارات مبسطة: (العرض، الطول، المسارات)
const _outlines = <String, (double, double, List<String>)>{
  'africa': (
    95.0,
    100.0,
    [
      'M 15.9 2.3 L 21.4 3.2 L 28.3 1.0 L 38.0 0.4 L 39.4 5.5 L 44.9 7.0 L 50.4 9.9 L 51.8 6.8 L 58.7 8.0 L 64.2 9.0 L 69.0 8.7 L 71.1 13.1 L 73.3 18.6 L 75.5 22.8 L 77.3 26.9 L 79.4 30.7 L 83.8 35.2 L 84.9 37.1 L 90.4 36.2 L 95.0 35.5 L 94.6 38.0 L 91.8 42.1 L 87.7 47.6 L 83.5 51.8 L 79.4 55.9 L 78.0 61.4 L 79.9 66.3 L 80.2 72.5 L 75.3 76.4 L 72.2 79.4 L 73.2 84.9 L 69.5 89.1 L 67.0 93.2 L 62.1 97.8 L 55.9 98.7 L 51.8 99.8 L 49.4 97.3 L 46.3 91.8 L 44.6 87.7 L 40.7 76.6 L 42.9 68.4 L 41.0 60.1 L 36.6 53.2 L 37.4 48.3 L 35.9 45.4 L 31.1 45.7 L 28.3 43.1 L 21.4 44.9 L 18.6 44.6 L 13.1 45.7 L 9.0 42.8 L 5.8 39.4 L 1.2 34.5 L 0.0 31.5 L 1.8 29.0 L 1.8 24.2 L 0.7 22.8 L 4.1 15.9 L 6.2 13.4 L 10.6 10.4 L 10.9 7.6 L 14.8 4.8 Z',
      'M 92.2 68.4 L 93.8 73.2 L 91.8 78.0 L 89.8 86.3 L 86.3 87.0 L 84.1 82.2 L 85.5 78.7 L 84.9 75.3 L 90.4 71.8 Z',
    ]
  ),
  'elephant': (
    120.0,
    84.0,
    [
      'M 30 24 Q 38 10 58 10 Q 74 10 82 18 Q 90 8 100 12 Q 112 18 110 32 Q 110 44 108 52 Q 107 66 114 70 Q 118 70 118 65 L 120 68 Q 119 78 110 77 Q 100 74 99 56 Q 96 50 92 46 Q 90 52 84 52 L 85 80 Q 85 83 82 83 L 74 83 Q 72 83 72 80 L 71 62 Q 62 64 52 61 L 53 80 Q 53 83 50 83 L 43 83 Q 40 83 40 80 L 39 60 L 36 58 L 34 80 Q 34 83 31 83 L 24 83 Q 21 83 22 80 L 22 52 Q 18 44 19 36 Q 14 42 13 56 L 9 62 L 9 54 Q 10 40 18 32 Q 21 26 30 24 Z',
      'M 98 48 Q 104 58 112 57 Q 106 62 97 55 Z',
    ]
  ),
  'giraffe': (
    70.0,
    110.0,
    [
      'M 44 10 L 46 2 L 48 2 L 48 9 L 52 9 L 53 2 L 55 2 L 54 11 Q 57 12 60 16 L 68 22 Q 70 26 65 27 L 54 25 Q 51 24 50 26 Q 44 40 40 58 Q 42 64 40 72 L 41 107 L 37 108 L 35 80 L 32 75 L 33 108 L 29 108 L 27 74 Q 22 74 18 71 L 17 90 L 19 107 L 15 108 L 12 90 L 13 70 L 9 107 L 5 107 L 9 72 Q 8 66 10 62 Q 6 66 5 78 L 3 80 L 3 68 Q 5 58 14 56 Q 24 52 30 52 Q 36 38 42 22 Q 42 18 44 16 L 39 13 L 40 11 L 45 12 Z',
    ]
  ),
};

const artStickers = <String, String>{
  'africa': 'خريطة أفريقيا',
  'acacia': 'شجرة سنط',
  'elephant': 'فيل',
  'giraffe': 'زرافة',
  'birds': 'طيور',
  'sun': 'شمس',
};

const artFills = <String, String>{
  'color': 'لون',
  'sunset': 'غروب',
  'desert': 'صحراء',
  'nature': 'طبيعة',
  'city': 'مدينة',
  'photo': 'صورتك',
};

const artPlaces = <String, String>{
  'behind': 'خلف الشخص',
  'inside': 'داخل الشخص',
  'front': 'قدام الشخص',
};

const artBlends = <String, (String, BlendMode)>{
  'normal': ('عادي', BlendMode.srcOver),
  'multiply': ('مضاعفة', BlendMode.multiply),
  'screen': ('تفتيح', BlendMode.screen),
  'overlay': ('تراكب', BlendMode.overlay),
};

// مسار بأوامر M و L و Q و Z فقط
Path parsePath(String source) {
  final path = Path();
  final parts = source.split(' ');
  var i = 0;
  double next() => double.parse(parts[i++]);
  while (i < parts.length) {
    switch (parts[i++]) {
      case 'M':
        path.moveTo(next(), next());
      case 'L':
        path.lineTo(next(), next());
      case 'Q':
        path.quadraticBezierTo(next(), next(), next(), next());
      case 'Z':
        path.close();
    }
  }
  return path;
}

@immutable
class ArtLayer {
  const ArtLayer(
      {required this.id,
      required this.shape,
      this.fill = 'color',
      this.color = 0xFF1B0A05,
      this.photo,
      this.x = 0.5,
      this.y = 0.4,
      this.size = 0.5,
      this.angle = 0,
      this.opacity = 1,
      this.blend = 'normal',
      this.place = 'behind',
      this.flip = false,
      this.fade = false});
  final int id;
  // اسم من artStickers، أو 'image'، أو مفتاح شكل من أشكال التطبيق، أو 'full'
  final String shape;
  final String fill;
  final int color;
  final ui.Image? photo;
  // المركز بنسب من العمل، والحجم نسبة من عرضه
  final double x, y, size, angle, opacity;
  final String blend, place;
  final bool flip;
  final bool fade; // يتلاشى من أعلاه

  ArtLayer copyWith(
          {int? id,
          String? shape,
          String? fill,
          int? color,
          ui.Image? photo,
          double? x,
          double? y,
          double? size,
          double? angle,
          double? opacity,
          String? blend,
          String? place,
          bool? flip,
          bool? fade}) =>
      ArtLayer(
          id: id ?? this.id,
          shape: shape ?? this.shape,
          fill: fill ?? this.fill,
          color: color ?? this.color,
          photo: photo ?? this.photo,
          x: x ?? this.x,
          y: y ?? this.y,
          size: size ?? this.size,
          angle: angle ?? this.angle,
          opacity: opacity ?? this.opacity,
          blend: blend ?? this.blend,
          place: place ?? this.place,
          flip: flip ?? this.flip,
          fade: fade ?? this.fade);

  // نسبة الطول إلى العرض
  double get aspect {
    final outline = _outlines[shape];
    if (outline != null) return outline.$2 / outline.$1;
    if (shape == 'image' && photo != null) return photo!.height / photo!.width;
    return 1;
  }

  String get label =>
      artStickers[shape] ??
      switch (shape) { 'image' => 'صورة', 'full' => 'مشهد', _ => 'شكل' };
}

// اللوحة الأفريقية الجاهزة: خريطة بغروب خلف الشخص، وأشجار وحيوانات
List<ArtLayer> africanLayers(int firstId) => [
      ArtLayer(
          id: firstId,
          shape: 'africa',
          fill: 'sunset',
          x: 0.5,
          y: 0.47,
          size: 0.86),
      ArtLayer(
          id: firstId + 1, shape: 'acacia', x: 0.23, y: 0.3, size: 0.3),
      ArtLayer(
          id: firstId + 2, shape: 'elephant', x: 0.19, y: 0.43, size: 0.15),
      ArtLayer(
          id: firstId + 3, shape: 'giraffe', x: 0.34, y: 0.39, size: 0.09),
      ArtLayer(id: firstId + 4, shape: 'birds', x: 0.72, y: 0.17, size: 0.22),
      ArtLayer(
          id: firstId + 5,
          shape: 'full',
          fill: 'sunset',
          place: 'inside',
          fade: true,
          opacity: 0.9),
    ];

// الشكل نفسه بلون واحد داخل المربع المعطى، وهو قناع التعبئة
void _silhouette(Canvas c, ArtLayer l, Rect box, Color color) {
  final outline = _outlines[l.shape];
  if (outline != null) {
    c.save();
    c.translate(box.left, box.top);
    c.scale(box.width / outline.$1, box.height / outline.$2);
    for (final d in outline.$3) {
      c.drawPath(parsePath(d), Paint()..color = color);
    }
    c.restore();
    return;
  }
  switch (l.shape) {
    case 'acacia':
      paintAcacia(c, Offset(box.center.dx, box.bottom), box.height * 0.95,
          Random(l.id), color);
    case 'birds':
      final rnd = Random(l.id);
      for (var i = 0; i < 9; i++) {
        paintBird(
            c,
            Offset(box.left + box.width * (0.1 + 0.8 * rnd.nextDouble()),
                box.top + box.height * (0.15 + 0.7 * rnd.nextDouble())),
            box.width * (0.05 + 0.05 * rnd.nextDouble()),
            color);
      }
    case 'sun':
      c.drawOval(box, Paint()..color = color);
    case 'full':
      c.drawRect(box, Paint()..color = color);
    case 'image':
      final image = l.photo!;
      c.drawImageRect(
          image,
          Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
          box,
          Paint()..filterQuality = FilterQuality.medium);
    default:
      c.save();
      c.translate(box.left, box.top);
      ShapePainter(l.shape, color, true, box.width / 20).paint(c, box.size);
      c.restore();
  }
}

void _outline(Canvas c, ArtLayer l, Rect box, Color color) {
  final outline = _outlines[l.shape]!;
  c.save();
  c.translate(box.left, box.top);
  c.scale(box.width / outline.$1, box.height / outline.$2);
  for (final d in outline.$3) {
    c.drawPath(
        parsePath(d),
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = outline.$1 * 0.012);
  }
  c.restore();
}

void _fill(Canvas c, ArtLayer l, Rect box) {
  c.save();
  c.translate(box.left, box.top);
  final inner = Offset.zero & box.size;
  switch (l.fill) {
    case 'color':
      c.drawRect(inner, Paint()..color = Color(l.color));
    case 'photo':
      final image = l.photo;
      if (image == null) {
        c.drawRect(inner, Paint()..color = Color(l.color));
      } else {
        final src = Size(image.width.toDouble(), image.height.toDouble());
        final fit = applyBoxFit(BoxFit.cover, src, inner.size);
        c.drawImageRect(
            image,
            Alignment.center.inscribe(fit.source, Offset.zero & src),
            inner,
            Paint()..filterQuality = FilterQuality.medium);
      }
    default:
      c.clipRect(inner);
      paintScene(c, inner.size, l.fill, Random(l.id));
  }
  c.restore();
}

// يرسم طبقة واحدة على عمل مقاسه size
void paintLayer(Canvas c, Size size, ArtLayer l) {
  final full = l.shape == 'full';
  final w = full ? size.width : size.width * l.size;
  final h = full ? size.height : w * l.aspect;
  final center = full
      ? size.center(Offset.zero)
      : Offset(size.width * l.x, size.height * l.y);
  final box = Rect.fromCenter(center: Offset.zero, width: w, height: h);
  c.save();
  c.translate(center.dx, center.dy);
  c.rotate(l.angle);
  if (l.flip) c.scale(-1, 1);
  final bounds = box.inflate(max(w, h) * 0.2);
  c.saveLayer(
      bounds,
      Paint()
        ..color = Color.fromRGBO(0, 0, 0, l.opacity.clamp(0, 1))
        ..blendMode = artBlends[l.blend]!.$2);
  _silhouette(c, l, box, const Color(0xFF000000));
  // الصورة المضافة تبقى بألوانها، وباقي الأشكال تملأ بما اختاره المستخدم
  if (l.shape != 'image') {
    c.saveLayer(bounds, Paint()..blendMode = BlendMode.srcIn);
    _fill(c, l, box);
    c.restore();
  }
  // حد فاتح يوضح شكل القارة فوق الخلفية الدافئة
  if (l.shape == 'africa') _outline(c, l, box, const Color(0xFFFFF1D6));
  if (l.fade) {
    // المشهد الكامل يبقي الوجه ظاهراً ويملأ الأسفل
    final from = l.shape == 'full' ? 0.5 : 0.0;
    c.drawRect(
        bounds,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = ui.Gradient.linear(
              Offset(0, box.top + box.height * from),
              Offset(0, box.top + box.height * (from + 0.4)),
              const [Color(0x00000000), Color(0xFF000000)]));
  }
  c.restore();
  c.restore();
}

// طبقات داخل الشخص: كل طبقة تقص على حدوده ثم تدمج بطريقتها
void paintInside(Canvas c, Size size, List<ArtLayer> layers, Rect box,
    void Function(Paint) mask) {
  for (final l in layers) {
    if (l.place != 'inside') continue;
    c.saveLayer(
        Offset.zero & size, Paint()..blendMode = artBlends[l.blend]!.$2);
    c.clipRect(box);
    paintLayer(c, size, l.copyWith(blend: 'normal'));
    mask(Paint()..blendMode = BlendMode.dstIn);
    c.restore();
  }
}
