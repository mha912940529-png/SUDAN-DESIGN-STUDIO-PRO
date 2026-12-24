import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import 'photo_ops.dart';
import 'shapes.dart';

// الجسر بين بكسلات المحرك ورسم Flutter

Future<Pixels> decodePixels(Uint8List bytes, {int maxSide = 3000}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final info = await ui.ImageDescriptor.encoded(buffer);
  final scale = max(info.width, info.height) / maxSide;
  final codec = await info.instantiateCodec(
      targetWidth: scale > 1 ? (info.width / scale).round() : null);
  final image = (await codec.getNextFrame()).image;
  final pixels = await readPixels(image);
  codec.dispose();
  info.dispose();
  buffer.dispose();
  return pixels;
}

// يقرأ الصورة ثم يتخلص منها
Future<Pixels> readPixels(ui.Image image) async {
  final data =
      await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  final out = Pixels(image.width, image.height,
      Uint8List.fromList(data!.buffer.asUint8List()));
  image.dispose();
  return out;
}

Future<ui.Image> toImage(Pixels p) {
  final d = Uint8List.fromList(p.data);
  for (var i = 0; i < d.length; i += 4) {
    final a = d[i + 3];
    if (a == 255) continue;
    for (var c = 0; c < 3; c++) {
      d[i + c] = d[i + c] * a ~/ 255;
    }
  }
  final done = Completer<ui.Image>();
  ui.decodeImageFromPixels(
      d, p.w, p.h, ui.PixelFormat.rgba8888, done.complete);
  return done.future;
}

Future<Uint8List> pngOf(Pixels p) async {
  final image = await toImage(p);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

// JPG لا يدعم الشفافية، فتوضع الصورة على خلفية بيضاء
Uint8List jpgOf((Pixels, int) job) {
  final (p, quality) = job;
  final out = img.Image(width: p.w, height: p.h);
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      final i = (y * p.w + x) * 4;
      final a = p.data[i + 3] / 255;
      int mix(int v) => (v * a + 255 * (1 - a)).round();
      out.setPixelRgb(
          x, y, mix(p.data[i]), mix(p.data[i + 1]), mix(p.data[i + 2]));
    }
  }
  return img.encodeJpg(out, quality: quality);
}

// يرسم عملاً جديداً بمقاس محدد انطلاقاً من الصورة الحالية
Future<Pixels> paintPixels(Pixels source, int w, int h,
    void Function(Canvas canvas, ui.Image image) draw) async {
  final image = await toImage(source);
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder), image);
  final picture = recorder.endRecording();
  final result = await picture.toImage(max(1, w), max(1, h));
  picture.dispose();
  image.dispose();
  return readPixels(result);
}

final _paint = Paint()..filterQuality = FilterQuality.high;

Future<Pixels> cropPixels(Pixels p, Rect crop) {
  final src = Rect.fromLTWH(
      crop.left * p.w, crop.top * p.h, crop.width * p.w, crop.height * p.h);
  final w = max(1, src.width.round()), h = max(1, src.height.round());
  return paintPixels(p, w, h, (canvas, image) {
    canvas.drawImageRect(
        image, src, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), _paint);
  });
}

Future<Pixels> resizePixels(Pixels p, int w, int h) =>
    paintPixels(p, w, h, (canvas, image) {
      canvas.drawImageRect(
          image,
          Rect.fromLTWH(0, 0, p.w.toDouble(), p.h.toDouble()),
          Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()),
          _paint);
    });

// تدوير بأي زاوية مع توسيع اللوحة، أو قلب
Future<Pixels> turnPixels(Pixels p,
    {double degrees = 0, bool flipH = false, bool flipV = false}) {
  final a = degrees * pi / 180;
  final w = (p.w * cos(a).abs() + p.h * sin(a).abs()).round();
  final h = (p.w * sin(a).abs() + p.h * cos(a).abs()).round();
  return paintPixels(p, w, h, (canvas, image) {
    canvas
      ..translate(w / 2, h / 2)
      ..rotate(a)
      ..scale(flipH ? -1 : 1, flipV ? -1 : 1);
    canvas.drawImage(image, Offset(-p.w / 2, -p.h / 2), _paint);
  });
}

// تحريك الصورة وتكبيرها داخل نفس اللوحة، و dx و dy نسبة من المقاس
Future<Pixels> placePixels(
        Pixels p, double scale, double dx, double dy, double degrees) =>
    paintPixels(p, p.w, p.h, (canvas, image) {
      canvas
        ..translate(p.w / 2 + dx * p.w, p.h / 2 + dy * p.h)
        ..rotate(degrees * pi / 180)
        ..scale(scale);
      canvas.drawImage(image, Offset(-p.w / 2, -p.h / 2), _paint);
    });

const maskNames = <String, String>{
  'circle': 'دائرة',
  'ellipse': 'بيضاوي',
  'rect': 'مستطيل',
  'square': 'مربع',
  'rounded': 'زوايا دائرية',
  'heart': 'قلب',
  'star': 'نجمة',
  'triangle': 'مثلث',
  'diamond': 'معين',
  'band_h': 'أفقي',
  'band_v': 'رأسي',
};

class MaskSpec {
  String shape = 'circle';
  double size = 0.8, angle = 0, opacity = 1, feather = 0;
  Offset center = const Offset(0.5, 0.5); // نسبة من الصورة
  bool invert = false;

  Path path(Size s) {
    final short = s.shortestSide * size;
    final box = switch (shape) {
      'ellipse' || 'rect' => Size(s.width * size, s.height * size * 0.75),
      'band_h' => Size(s.width * 2, s.height * size * 0.5),
      'band_v' => Size(s.width * size * 0.5, s.height * 2),
      _ => Size(short, short),
    };
    final kind = switch (shape) {
      'ellipse' => 'circle',
      'square' || 'band_h' || 'band_v' => 'rect',
      _ => shape,
    };
    final outline = kind == 'rect'
        ? (Path()..addRect(Offset.zero & box))
        : shapePath(kind, box, box.shortestSide * 0.04);
    final m = Matrix4.identity()
      ..translate(center.dx * s.width, center.dy * s.height)
      ..rotateZ(angle * pi / 180)
      ..translate(-box.width / 2, -box.height / 2);
    return outline.transform(m.storage);
  }
}

Future<Pixels> maskPixels(Pixels p, MaskSpec mask) =>
    paintPixels(p, p.w, p.h, (canvas, image) {
      final size = Size(p.w.toDouble(), p.h.toDouble());
      canvas.saveLayer(Offset.zero & size, Paint());
      canvas.drawImage(image, Offset.zero,
          Paint()..color = Color.fromRGBO(0, 0, 0, mask.opacity));
      canvas.saveLayer(Offset.zero & size,
          Paint()..blendMode = mask.invert ? BlendMode.dstOut : BlendMode.dstIn);
      final paint = Paint()..color = Colors.black;
      if (mask.feather > 0) {
        paint.maskFilter = MaskFilter.blur(
            BlurStyle.normal, mask.feather * size.shortestSide / 12);
      }
      canvas.drawPath(mask.path(size), paint);
      canvas.restore();
      canvas.restore();
    });

const borderStyles = <String, String>{
  'solid': 'خط',
  'double': 'مزدوج',
  'photo': 'بطاقة صورة',
};

// width و radius نسبة من الضلع الأقصر
Future<Pixels> borderPixels(
    Pixels p, String style, double width, double radius, int color) {
  final side = min(p.w, p.h);
  final t = side * width;
  final bottom = style == 'photo' ? t * 3 : t;
  final w = (p.w + t * 2).round(), h = (p.h + t + bottom).round();
  return paintPixels(p, w, h, (canvas, image) {
    final outer = Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble());
    final inner = Rect.fromLTWH(t, t, p.w.toDouble(), p.h.toDouble());
    final r = Radius.circular(side * radius);
    canvas.drawRRect(
        RRect.fromRectAndRadius(outer, r), Paint()..color = Color(color));
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(inner, r));
    canvas.drawImage(image, inner.topLeft, _paint);
    canvas.restore();
    if (style == 'double') {
      canvas.drawRRect(
          RRect.fromRectAndRadius(outer.deflate(t * 0.45), r),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = t * 0.18
            ..color = Color(color == 0xFFFFFFFF ? 0xFF000000 : 0xFFFFFFFF));
    }
  });
}

class Stroke {
  Stroke(this.color, this.width);
  final int color;
  final double width; // نسبة من الضلع الأقصر
  final points = <Offset>[]; // نسبة من الصورة
}

void paintStrokes(Canvas canvas, Size size, List<Stroke> strokes) {
  for (final s in strokes) {
    if (s.points.isEmpty) continue;
    final paint = Paint()
      ..color = Color(s.color)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s.width * size.shortestSide
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final first = s.points.first;
    final path = Path()
      ..moveTo(first.dx * size.width, first.dy * size.height)
      ..lineTo(first.dx * size.width, first.dy * size.height);
    for (final o in s.points.skip(1)) {
      path.lineTo(o.dx * size.width, o.dy * size.height);
    }
    canvas.drawPath(path, paint);
  }
}

Future<Pixels> drawPixels(Pixels p, List<Stroke> strokes) =>
    paintPixels(p, p.w, p.h, (canvas, image) {
      canvas.drawImage(image, Offset.zero, _paint);
      paintStrokes(canvas, Size(p.w.toDouble(), p.h.toDouble()), strokes);
    });
