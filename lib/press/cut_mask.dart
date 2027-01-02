import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import '../photo_ops.dart';

// قناع القص: قيمة لكل نقطة في الصورة. 255 يبقى و0 يُمسح
class CutMask {
  CutMask(this.w, this.h, this.a);
  CutMask.full(this.w, this.h)
      : a = Uint8List(w * h)..fillRange(0, w * h, 255);
  // من قناة الشفافية لصورة مقصوصة (قد يختلف مقاسها بنقطة أو نقطتين)
  factory CutMask.fromAlpha(Pixels p, int w, int h) {
    final a = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      final sy = y * p.h ~/ h;
      for (var x = 0; x < w; x++) {
        a[y * w + x] = p.data[(sy * p.w + x * p.w ~/ w) * 4 + 3];
      }
    }
    return CutMask(w, h, a);
  }

  final int w, h;
  final Uint8List a;

  CutMask copy() => CutMask(w, h, Uint8List.fromList(a));

  // فرشاة على خط الإصبع: تمسح أو تسترجع، وحافتها ناعمة
  void stroke(List<Offset> points, double radius,
      {required bool restore, double soft = 0.35}) {
    if (points.isEmpty) return;
    final inner = radius * (1 - soft);
    final fade = max(0.5, radius - inner);
    for (var n = 0; n < max(1, points.length - 1); n++) {
      final p = points[n];
      final q = points.length == 1 ? p : points[n + 1];
      final left = max(0, (min(p.dx, q.dx) - radius).floor());
      final right = min(w - 1, (max(p.dx, q.dx) + radius).ceil());
      final top = max(0, (min(p.dy, q.dy) - radius).floor());
      final bottom = min(h - 1, (max(p.dy, q.dy) + radius).ceil());
      final vx = q.dx - p.dx, vy = q.dy - p.dy;
      final length = vx * vx + vy * vy;
      for (var y = top; y <= bottom; y++) {
        for (var x = left; x <= right; x++) {
          final t = length == 0
              ? 0.0
              : (((x - p.dx) * vx + (y - p.dy) * vy) / length).clamp(0.0, 1.0);
          final dx = x - p.dx - vx * t, dy = y - p.dy - vy * t;
          final d = sqrt(dx * dx + dy * dy);
          if (d >= radius) continue;
          final power = d <= inner ? 255 : (255 * (radius - d) / fade).round();
          final i = y * w + x;
          a[i] = restore ? max(a[i], min(255, power)) : min(a[i], 255 - power);
        }
      }
    }
  }

  // تحديد بالإصبع: يبقي ما داخل الخط ويمسح ما خارجه
  void lasso(List<Offset> points) {
    if (points.length < 3) return;
    final inside = Uint8List(w);
    for (var y = 0; y < h; y++) {
      inside.fillRange(0, w, 0);
      final cy = y + 0.5;
      final cuts = <double>[];
      for (var i = 0; i < points.length; i++) {
        final p = points[i], q = points[(i + 1) % points.length];
        if ((p.dy <= cy) == (q.dy <= cy)) continue;
        cuts.add(p.dx + (cy - p.dy) / (q.dy - p.dy) * (q.dx - p.dx));
      }
      cuts.sort();
      for (var i = 0; i + 1 < cuts.length; i += 2) {
        final from = cuts[i].round().clamp(0, w);
        final to = cuts[i + 1].round().clamp(0, w);
        inside.fillRange(from, to, 1);
      }
      for (var x = 0; x < w; x++) {
        a[y * w + x] = inside[x] == 1 ? 255 : 0;
      }
    }
  }

  // تقليص الحافة n نقاط: يزيل الهالة الباقية من الخلفية
  CutMask shrunk(int n) {
    if (n <= 0) return this;
    Uint8List pass(Uint8List src, bool across) {
      final out = Uint8List(w * h);
      final lines = across ? h : w, length = across ? w : h;
      for (var line = 0; line < lines; line++) {
        for (var k = 0; k < length; k++) {
          var low = 255;
          for (var j = max(0, k - n); j <= min(length - 1, k + n); j++) {
            final v = src[across ? line * w + j : j * w + line];
            if (v < low) low = v;
          }
          out[across ? line * w + k : k * w + line] = low;
        }
      }
      return out;
    }

    return CutMask(w, h, pass(pass(a, true), false));
  }

  // تنعيم الحافة
  CutMask softened(int n) {
    if (n <= 0) return this;
    Uint8List pass(Uint8List src, bool across) {
      final out = Uint8List(w * h);
      final lines = across ? h : w, length = across ? w : h;
      final step = across ? 1 : w;
      for (var line = 0; line < lines; line++) {
        final start = across ? line * w : line;
        var sum = 0;
        for (var j = -n; j <= n; j++) {
          sum += src[start + j.clamp(0, length - 1) * step];
        }
        for (var k = 0; k < length; k++) {
          out[start + k * step] = sum ~/ (2 * n + 1);
          sum += src[start + min(length - 1, k + n + 1) * step] -
              src[start + max(0, k - n) * step];
        }
      }
      return out;
    }

    return CutMask(w, h, pass(pass(a, true), false));
  }

  // الصورة الأصلية بعد القص
  Pixels apply(Pixels original) {
    final out = original.copy();
    for (var i = 0; i < a.length; i++) {
      out.data[i * 4 + 3] = original.data[i * 4 + 3] * a[i] ~/ 255;
    }
    return out;
  }

  // القناع كصورة رمادية ليُعدَّل لاحقاً
  Pixels toGray() {
    final d = Uint8List(w * h * 4);
    for (var i = 0; i < a.length; i++) {
      d[i * 4] = d[i * 4 + 1] = d[i * 4 + 2] = a[i];
      d[i * 4 + 3] = 255;
    }
    return Pixels(w, h, d);
  }

  static CutMask fromGray(Pixels p, int w, int h) {
    final a = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      final sy = y * p.h ~/ h;
      for (var x = 0; x < w; x++) {
        a[y * w + x] = p.data[(sy * p.w + x * p.w ~/ w) * 4];
      }
    }
    return CutMask(w, h, a);
  }
}

// يقص الفراغ الشفاف حول العنصر. null إذا لم يبق شيء
Pixels? trimPixels(Pixels p, [int margin = 2]) {
  var left = p.w, top = p.h, right = -1, bottom = -1;
  for (var y = 0; y < p.h; y++) {
    for (var x = 0; x < p.w; x++) {
      if (p.data[(y * p.w + x) * 4 + 3] <= 8) continue;
      left = min(left, x);
      right = max(right, x);
      top = min(top, y);
      bottom = max(bottom, y);
    }
  }
  if (right < 0) return null;
  left = max(0, left - margin);
  top = max(0, top - margin);
  right = min(p.w - 1, right + margin);
  bottom = min(p.h - 1, bottom + margin);
  final w = right - left + 1, h = bottom - top + 1;
  final out = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    out.setRange(y * w * 4, (y + 1) * w * 4, p.data,
        ((top + y) * p.w + left) * 4);
  }
  return Pixels(w, h, out);
}
