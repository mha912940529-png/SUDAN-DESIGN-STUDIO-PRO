import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart' show Matrix4;

// المنظور: الزوايا الأربع بالترتيب أعلى يسار، أعلى يمين، أسفل يمين، أسفل يسار

const perspectivePresets = <String, List<double>>{
  'أعلى أعرض': [0, 0, 0, 0, -0.15, 0, 0.15, 0],
  'أسفل أعرض': [0.15, 0, -0.15, 0, 0, 0, 0, 0],
  'يمين أطول': [0, 0.15, 0, 0, 0, 0, 0, -0.15],
  'يسار أطول': [0, 0, 0, 0.15, 0, -0.15, 0, 0],
  'مائل يمين': [0.12, 0, 0.12, 0, -0.12, 0, -0.12, 0],
  'مائل يسار': [-0.12, 0, -0.12, 0, 0.12, 0, 0.12, 0],
};

// دوران حقيقي في الفراغ (بالدرجات) ثم إسقاطه على الصفحة كشكل رباعي.
// tiltX يميل حول المحور الأفقي، و tiltY حول الرأسي
List<double> tiltQuad(double tiltX, double tiltY, double w, double h) {
  final a = tiltX * pi / 180, b = tiltY * pi / 180;
  final far = 1.6 * max(w, h);
  final out = <double>[];
  for (final (sx, sy) in const [(-1, -1), (1, -1), (1, 1), (-1, 1)]) {
    final x = sx * w / 2, y = sy * h / 2;
    final y1 = y * cos(a), z1 = y * sin(a);
    final x2 = x * cos(b) + z1 * sin(b), z2 = -x * sin(b) + z1 * cos(b);
    final k = far / (far + z2);
    out
      ..add((x2 * k - x) / w)
      ..add((y1 * k - y) / h);
  }
  return out;
}

List<double> perspectiveOf(Map<String, dynamic> e) {
  final p = e['persp'] as List?;
  return p == null
      ? List<double>.filled(8, 0)
      : [for (final v in p) (v as num).toDouble()];
}

// مواضع الزوايا داخل مربع العنصر
List<Offset> quadOf(List<double> p, double w, double h) => [
      Offset(p[0] * w, p[1] * h),
      Offset(w + p[2] * w, p[3] * h),
      Offset(w + p[4] * w, h + p[5] * h),
      Offset(p[6] * w, h + p[7] * h),
    ];

// مصفوفة تنقل المستطيل (w × h) إلى الشكل الرباعي: ثماني معادلات
List<double> homography(double w, double h, List<Offset> quad) {
  final from = [
    Offset.zero,
    Offset(w, 0),
    Offset(w, h),
    Offset(0, h),
  ];
  final m = <List<double>>[];
  for (var i = 0; i < 4; i++) {
    final x = from[i].dx, y = from[i].dy, u = quad[i].dx, v = quad[i].dy;
    m.add([x, y, 1, 0, 0, 0, -u * x, -u * y, u]);
    m.add([0, 0, 0, x, y, 1, -v * x, -v * y, v]);
  }
  for (var c = 0; c < 8; c++) {
    var best = c;
    for (var r = c + 1; r < 8; r++) {
      if (m[r][c].abs() > m[best][c].abs()) best = r;
    }
    final swap = m[c];
    m[c] = m[best];
    m[best] = swap;
    for (var r = 0; r < 8; r++) {
      if (r == c || m[c][c] == 0) continue;
      final f = m[r][c] / m[c][c];
      for (var k = c; k < 9; k++) {
        m[r][k] -= f * m[c][k];
      }
    }
  }
  return [for (var i = 0; i < 8; i++) m[i][i] == 0 ? 0 : m[i][8] / m[i][i]];
}

Offset project(List<double> h, Offset p) {
  final d = h[6] * p.dx + h[7] * p.dy + 1;
  return Offset((h[0] * p.dx + h[1] * p.dy + h[2]) / d,
      (h[3] * p.dx + h[4] * p.dy + h[5]) / d);
}

Matrix4 perspectiveMatrix(List<double> p, double w, double h) {
  final m = homography(w, h, quadOf(p, w, h));
  return Matrix4(
    m[0], m[3], 0, m[6], //
    m[1], m[4], 0, m[7],
    0, 0, 1, 0,
    m[2], m[5], 0, 1,
  );
}

// تصحيح الميل: يأخذ الشكل الرباعي المحدد من الصورة ويفرده مستطيلاً.
// corners بنسب من عرض الصورة وارتفاعها
({Uint8List rgba, int width, int height}) rectify(
    Uint8List source, int sw, int sh, List<Offset> corners,
    {int limit = 2400}) {
  final q = [for (final c in corners) Offset(c.dx * sw, c.dy * sh)];
  var w = ((q[1] - q[0]).distance + (q[2] - q[3]).distance) / 2;
  var h = ((q[3] - q[0]).distance + (q[2] - q[1]).distance) / 2;
  final k = min(1.0, limit / max(w, h));
  final width = max(2, (w * k).round()), height = max(2, (h * k).round());
  final m = homography(width.toDouble(), height.toDouble(), q);
  final out = Uint8List(width * height * 4);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final p = project(m, Offset(x + 0.5, y + 0.5));
      final fx = (p.dx - 0.5).clamp(0.0, sw - 1.0),
          fy = (p.dy - 0.5).clamp(0.0, sh - 1.0);
      final x0 = fx.floor(), y0 = fy.floor();
      final x1 = min(x0 + 1, sw - 1), y1 = min(y0 + 1, sh - 1);
      final ax = fx - x0, ay = fy - y0;
      final at = (y * width + x) * 4;
      for (var c = 0; c < 4; c++) {
        final top = source[(y0 * sw + x0) * 4 + c] * (1 - ax) +
            source[(y0 * sw + x1) * 4 + c] * ax;
        final bottom = source[(y1 * sw + x0) * 4 + c] * (1 - ax) +
            source[(y1 * sw + x1) * 4 + c] * ax;
        out[at + c] = (top * (1 - ay) + bottom * ay).round();
      }
    }
  }
  return (rgba: out, width: width, height: height);
}
