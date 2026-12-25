import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

// حدود الجزء غير الشفاف من الصورة: لكل شريط أفقي بدايته ونهايته (من 0 إلى 1)
class Contour {
  const Contour(this.aspect, this.rows);
  final double aspect;
  final List<(double, double)?> rows;

  // مستطيلات الشريط داخل مربع العنصر، حسب طريقة عرض الصورة (ملء أو احتواء)
  List<ui.Rect> rects(ui.Size box, {bool contain = false}) {
    final scale = contain
        ? min(box.width / aspect, box.height)
        : max(box.width / aspect, box.height);
    final dw = aspect * scale;
    final dx = (box.width - dw) / 2;
    final dy = (box.height - scale) / 2;
    final band = scale / rows.length;
    final frame = ui.Offset.zero & box;
    final result = <ui.Rect>[];
    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      if (row == null) continue;
      final r = ui.Rect.fromLTRB(dx + row.$1 * dw, dy + i * band,
              dx + row.$2 * dw, dy + (i + 1) * band)
          .intersect(frame);
      if (r.width > 0 && r.height > 0) result.add(r);
    }
    return result;
  }
}

// ترجع null إذا كانت الصورة بلا شفافية، فيكون الالتفاف حول مربعها
Contour? contourFromRgba(Uint8List rgba, int width, int height,
    {int bands = 64}) {
  var transparent = false;
  final rows = <(double, double)?>[];
  for (var b = 0; b < bands; b++) {
    final from = b * height ~/ bands;
    final to = max(from + 1, (b + 1) * height ~/ bands);
    var left = width;
    var right = -1;
    for (var y = from; y < to && y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (rgba[(y * width + x) * 4 + 3] > 32) {
          left = min(left, x);
          right = max(right, x);
        }
      }
    }
    if (right < 0) {
      rows.add(null);
      transparent = true;
    } else {
      rows.add((left / width, (right + 1) / width));
      if (left > width * 0.02 || right < width * 0.98 - 1) transparent = true;
    }
  }
  return transparent ? Contour(width / height, rows) : null;
}

// المفتاح مسار الصورة
final contourCache = <String, Contour?>{};
final _loading = <String>{};

// ترجع true إذا تعرفت على شكل جديد ويلزم إعادة الرسم
Future<bool> loadContour(String path) async {
  if (contourCache.containsKey(path) || !_loading.add(path)) return false;
  try {
    final codec = await ui.instantiateImageCodec(
        await File(path).readAsBytes(),
        targetWidth: 200);
    final image = (await codec.getNextFrame()).image;
    final data = await image.toByteData();
    contourCache[path] = data == null
        ? null
        : contourFromRgba(
            data.buffer.asUint8List(), image.width, image.height);
    image.dispose();
    codec.dispose();
  } catch (e) {
    contourCache[path] = null;
  }
  _loading.remove(path);
  return contourCache[path] != null;
}

// تجعل الخلفية البيضاء المتصلة بأطراف الصورة شفافة، وترجع PNG
Uint8List? removeWhiteBackground(Uint8List bytes) {
  var source = img.decodeImage(bytes);
  if (source == null) return null;
  if (max(source.width, source.height) > 1600) {
    source = source.width >= source.height
        ? img.copyResize(source, width: 1600)
        : img.copyResize(source, height: 1600);
  }
  final image = source.convert(format: img.Format.uint8, numChannels: 4);
  final w = image.width, h = image.height;
  final seen = Uint8List(w * h);
  final stack = <int>[];
  void visit(int x, int y) {
    if (x < 0 || y < 0 || x >= w || y >= h || seen[y * w + x] == 1) return;
    seen[y * w + x] = 1;
    final p = image.getPixel(x, y);
    if (p.a < 32 || (p.r > 232 && p.g > 232 && p.b > 232)) {
      p.a = 0;
      stack.add(y * w + x);
    }
  }

  for (var x = 0; x < w; x++) {
    visit(x, 0);
    visit(x, h - 1);
  }
  for (var y = 0; y < h; y++) {
    visit(0, y);
    visit(w - 1, y);
  }
  while (stack.isNotEmpty) {
    final at = stack.removeLast();
    final x = at % w, y = at ~/ w;
    visit(x + 1, y);
    visit(x - 1, y);
    visit(x, y + 1);
    visit(x, y - 1);
  }
  return img.encodePng(image);
}
