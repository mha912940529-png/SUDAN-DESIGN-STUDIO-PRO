import 'dart:math';
import 'dart:typed_data';

import '../photo_ops.dart';

// خوارزميات الرسم الفني على البكسلات. دوال خالصة تنفذ في الخلفية.
// كلها معالجة صور تقليدية، لا نماذج ذكاء اصطناعي.

class PaintJob {
  const PaintJob(this.pixels, this.kind,
      {this.brush = 0.5, this.detail = 0.5, this.abstraction = 0.5});
  final Pixels pixels;
  final String kind; // oil, watercolor, ink, cartoon, vector
  final double brush, detail, abstraction;
}

// مجاميع تراكمية لحساب متوسط أي مربع بأربع قراءات
class _Integral {
  _Integral(this.w, this.h, double Function(int i) value)
      : data = Float64List((w + 1) * (h + 1)) {
    for (var y = 0; y < h; y++) {
      var row = 0.0;
      for (var x = 0; x < w; x++) {
        row += value(y * w + x);
        data[(y + 1) * (w + 1) + x + 1] = data[y * (w + 1) + x + 1] + row;
      }
    }
  }
  final int w, h;
  final Float64List data;
  double sum(int x0, int y0, int x1, int y1) =>
      data[y1 * (w + 1) + x1] -
      data[y0 * (w + 1) + x1] -
      data[y1 * (w + 1) + x0] +
      data[y0 * (w + 1) + x0];
}

Float32List luminance(Pixels p) {
  final out = Float32List(p.w * p.h);
  final d = p.data;
  for (var i = 0; i < out.length; i++) {
    final a = d[i * 4 + 3] / 255;
    final l = 0.299 * d[i * 4] + 0.587 * d[i * 4 + 1] + 0.114 * d[i * 4 + 2];
    out[i] = l * a + 255 * (1 - a);
  }
  return out;
}

Float32List _blur(Float32List src, int w, int h, int r) {
  final s = _Integral(w, h, (i) => src[i]);
  final out = Float32List(w * h);
  for (var y = 0; y < h; y++) {
    final y0 = max(0, y - r), y1 = min(h, y + r + 1);
    for (var x = 0; x < w; x++) {
      final x0 = max(0, x - r), x1 = min(w, x + r + 1);
      out[y * w + x] = s.sum(x0, y0, x1, y1) / ((x1 - x0) * (y1 - y0));
    }
  }
  return out;
}

// مرشح كواهارا: يأخذ متوسط أهدأ ربع حول البكسل فتظهر لطخات زيتية بحواف حادة
Pixels kuwahara(Pixels p, int radius) {
  final w = p.w, h = p.h, d = p.data;
  final lum = luminance(p);
  final r = _Integral(w, h, (i) => d[i * 4].toDouble());
  final g = _Integral(w, h, (i) => d[i * 4 + 1].toDouble());
  final b = _Integral(w, h, (i) => d[i * 4 + 2].toDouble());
  final l = _Integral(w, h, (i) => lum[i]);
  final l2 = _Integral(w, h, (i) => lum[i] * lum[i]);
  final out = Uint8List.fromList(d);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      var best = double.infinity;
      var bx0 = x, by0 = y, bx1 = x + 1, by1 = y + 1;
      for (var q = 0; q < 4; q++) {
        final x0 = q.isEven ? max(0, x - radius) : x;
        final x1 = q.isEven ? x + 1 : min(w, x + radius + 1);
        final y0 = q < 2 ? max(0, y - radius) : y;
        final y1 = q < 2 ? y + 1 : min(h, y + radius + 1);
        final n = (x1 - x0) * (y1 - y0);
        final mean = l.sum(x0, y0, x1, y1) / n;
        final variance = l2.sum(x0, y0, x1, y1) / n - mean * mean;
        if (variance < best) {
          best = variance;
          bx0 = x0;
          by0 = y0;
          bx1 = x1;
          by1 = y1;
        }
      }
      final n = (bx1 - bx0) * (by1 - by0);
      final i = (y * w + x) * 4;
      out[i] = (r.sum(bx0, by0, bx1, by1) / n).round();
      out[i + 1] = (g.sum(bx0, by0, bx1, by1) / n).round();
      out[i + 2] = (b.sum(bx0, by0, bx1, by1) / n).round();
    }
  }
  return Pixels(w, h, out);
}

Float32List edges(Float32List lum, int w, int h) {
  final out = Float32List(w * h);
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = y * w + x;
      final gx = lum[i - w + 1] + 2 * lum[i + 1] + lum[i + w + 1] -
          lum[i - w - 1] - 2 * lum[i - 1] - lum[i + w - 1];
      final gy = lum[i + w - 1] + 2 * lum[i + w] + lum[i + w + 1] -
          lum[i - w - 1] - 2 * lum[i - w] - lum[i - w + 1];
      out[i] = sqrt(gx * gx + gy * gy);
    }
  }
  return out;
}

double _noise(int x, int y) {
  var n = x * 374761393 + y * 668265263;
  n = (n ^ (n >> 13)) * 1274126177;
  return ((n ^ (n >> 16)) & 0xffff) / 0xffff;
}

int _byte(num v) => v < 0 ? 0 : (v > 255 ? 255 : v.round());

Pixels paintFilter(PaintJob job) {
  final p = job.pixels;
  final w = p.w, h = p.h;
  // نصف القطر نسبة إلى حجم الصورة حتى تتطابق المعاينة مع التصدير
  final unit = max(w, h) / 900;
  switch (job.kind) {
    case 'oil':
      final out = kuwahara(p, max(2, ((2 + job.brush * 8) * unit).round()));
      return out;
    case 'watercolor':
      final soft = kuwahara(p, max(2, ((2 + job.brush * 5) * unit).round()));
      final lum = luminance(soft);
      final e = edges(lum, w, h);
      final wash = _blur(lum, w, h, max(1, (12 * unit).round()));
      final d = soft.data;
      final grain = max(1, (2 * unit).round());
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = y * w + x;
          // تفتيح نحو لون الورق، وحواف رطبة أغمق، وحبيبات ورق
          final light = 0.10 + 0.25 * job.abstraction * (wash[i] / 255);
          final edge = 1 - min(0.45, e[i] / 600);
          final paper = 1 -
              0.09 * _noise(x ~/ grain, y ~/ grain) -
              0.05 * _noise(x ~/ (grain * 6), y ~/ (grain * 6));
          for (var c = 0; c < 3; c++) {
            final v = d[i * 4 + c] + (255 - d[i * 4 + c]) * light;
            d[i * 4 + c] = _byte(v * edge * paper);
          }
        }
      }
      return soft;
    case 'ink':
      final lum = luminance(p);
      final a = _blur(lum, w, h, max(1, (1 * unit).round()));
      final b = _blur(lum, w, h, max(2, ((3 + job.brush * 4) * unit).round()));
      final out = Uint8List.fromList(p.data);
      final sensitivity = 1 + job.detail * 7;
      for (var i = 0; i < w * h; i++) {
        final line = max(0.0, (b[i] - a[i]) * sensitivity);
        final tone = lum[i] < 70 + job.abstraction * 60 ? 110 : 0;
        final v = 248 - min(230.0, line * 6) - tone;
        out[i * 4] = _byte(v);
        out[i * 4 + 1] = _byte(v - 3);
        out[i * 4 + 2] = _byte(v - 10);
      }
      return Pixels(w, h, out);
    case 'cartoon':
    case 'vector':
      final cartoon = job.kind == 'cartoon';
      final flat = kuwahara(
          p, max(2, ((cartoon ? 3 : 5) + job.abstraction * 5) * unit).round());
      final levels = 3 + (job.detail * 6).round();
      final step = 255 / levels;
      final e = cartoon ? edges(luminance(flat), w, h) : null;
      final d = flat.data;
      for (var i = 0; i < w * h; i++) {
        final r = d[i * 4], g = d[i * 4 + 1], b = d[i * 4 + 2];
        final l = 0.299 * r + 0.587 * g + 0.114 * b;
        // تقسيم الإضاءة إلى درجات مع إبقاء اللون، فلا تتغير ألوان البشرة
        final q = ((l / step).floor() + 0.6) * step;
        final k = l < 1 ? 1.0 : q / l;
        var ink = 1.0;
        if (e != null && e[i] > 130 - job.brush * 60) ink = 0.18;
        d[i * 4] = _byte(r * k * ink);
        d[i * 4 + 1] = _byte(g * k * ink);
        d[i * 4 + 2] = _byte(b * k * ink);
      }
      return flat;
    default:
      return p;
  }
}

class Stroke {
  const Stroke(this.x, this.y, this.dx, this.dy, this.width, this.color);
  final double x, y, dx, dy, width;
  final int color;
}

class StrokeJob {
  const StrokeJob(this.pixels,
      {this.brush = 0.5,
      this.detail = 0.5,
      this.abstraction = 0.3,
      this.seed = 1});
  final Pixels pixels;
  final double brush, detail, abstraction;
  final int seed;
}

// ضربات فرشاة حقيقية: كبيرة أولاً ثم أدق عند التفاصيل، باتجاه حواف الصورة
List<Stroke> brushStrokes(StrokeJob job) {
  final p = job.pixels, w = p.w, h = p.h, d = p.data;
  final rnd = Random(job.seed);
  final unit = max(w, h) / 900;
  final smooth = _blur(luminance(p), w, h, max(1, (3 * unit).round()));
  final e = edges(smooth, w, h);
  final base = (9 + job.brush * 24) * unit;
  final sizes = [base, base * 0.55, base * (0.34 - 0.18 * job.detail)];
  final out = <Stroke>[];
  for (var layer = 0; layer < sizes.length; layer++) {
    final size = max(1.6, sizes[layer]);
    final step = max(2.0, size * 0.62);
    final layerStrokes = <Stroke>[];
    for (var gy = step / 2; gy < h; gy += step) {
      for (var gx = step / 2; gx < w; gx += step) {
        final x = (gx + (rnd.nextDouble() - 0.5) * step).clamp(0, w - 1);
        final y = (gy + (rnd.nextDouble() - 0.5) * step).clamp(0, h - 1);
        final ix = x.toInt(), iy = y.toInt(), i = iy * w + ix;
        if (d[i * 4 + 3] < 40) continue;
        if (layer > 0 && e[i] < (layer == 1 ? 45 : 80 - job.detail * 40)) {
          continue;
        }
        var angle = -pi / 4 + (rnd.nextDouble() - 0.5) * 0.5;
        if (e[i] > 30 && ix > 0 && ix < w - 1 && iy > 0 && iy < h - 1) {
          final dx = smooth[i + 1] - smooth[i - 1];
          final dy = smooth[i + w] - smooth[i - w];
          angle = atan2(dy, dx) + pi / 2;
        }
        // الضربات الدقيقة قصيرة حتى تبقى الملامح
        final length =
            size * (layer == 2 ? 1.1 : 1.2 + job.abstraction * 2.2);
        final jitter = layer == 2 ? 0.0 : job.abstraction * 36;
        final shade = (rnd.nextDouble() - 0.5) * jitter;
        final color = 0xFF000000 |
            (_byte(d[i * 4] + shade) << 16) |
            (_byte(d[i * 4 + 1] + shade) << 8) |
            _byte(d[i * 4 + 2] + shade);
        layerStrokes.add(Stroke(x.toDouble(), y.toDouble(), cos(angle) * length,
            sin(angle) * length, size, color));
      }
    }
    layerStrokes.shuffle(rnd);
    out.addAll(layerStrokes);
  }
  return out;
}

// زيادة الحدة بطرح نسخة مموهة
Pixels sharpen((Pixels, double) job) {
  final (p, amount) = job;
  if (amount <= 0.01) return p;
  final w = p.w, h = p.h, d = p.data;
  final out = Uint8List.fromList(d);
  for (var y = 1; y < h - 1; y++) {
    for (var x = 1; x < w - 1; x++) {
      final i = (y * w + x) * 4;
      if (d[i + 3] == 0) continue;
      for (var c = 0; c < 3; c++) {
        final around = d[i - 4 + c] + d[i + 4 + c] + d[i - w * 4 + c] +
            d[i + w * 4 + c];
        out[i + c] = _byte(d[i + c] + amount * (d[i + c] - around / 4) * 1.6);
      }
    }
  }
  return Pixels(w, h, out);
}
