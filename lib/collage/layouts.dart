import 'dart:math';

import 'package:flutter/material.dart';

// أشكال الإطارات المنحنية والدائرية. كل شكل قائمة خانات (مسارات) داخل
// مربع ضلعه 1، وتأخذ مقدار الفراغ بين الخانات

class CollageLayout {
  const CollageLayout(this.id, this.name, this.group, this.slots);
  final String id, name, group;
  final List<Path> Function(double gap) slots;
}

const _c = Offset(0.5, 0.5);

double _rad(double deg) => deg * pi / 180;

Offset _at(Offset c, double r, double deg) =>
    c + Offset(cos(_rad(deg)), sin(_rad(deg))) * r;

Path _circle(double x, double y, double r) => Path()
  ..addOval(Rect.fromCircle(center: Offset(x, y), radius: max(0.005, r)));

Path _poly(List<Offset> points) => Path()..addPolygon(points, true);

Path _cut(Path a, Path b) => Path.combine(PathOperation.difference, a, b);
Path _and(Path a, Path b) => Path.combine(PathOperation.intersect, a, b);

// قطاع حلقي بفراغ متوازي الجانبين
Path _sector(Offset c, double r0, double r1, double from, double to,
    [double gap = 0]) {
  final outer = gap / 2 / r1 * 180 / pi;
  final inner = r0 <= 0.01 ? 0.0 : gap / 2 / r0 * 180 / pi;
  final big = Rect.fromCircle(center: c, radius: r1);
  final path = Path()
    ..arcTo(big, _rad(from + outer), _rad(to - from - 2 * outer), true);
  if (r0 <= 0.01) {
    path.lineTo(c.dx, c.dy);
  } else {
    final small = Rect.fromCircle(center: c, radius: r0);
    final sweep = max(0.5, to - from - 2 * inner);
    path.arcTo(small, _rad(from + inner + sweep), _rad(-sweep), false);
  }
  return path..close();
}

List<Path> _ring(Offset c, int n, double r0, double r1, double gap,
        {double from = -90, double sweep = 360}) =>
    [
      for (var i = 0; i < n; i++)
        _sector(c, r0, r1, from + sweep / n * i, from + sweep / n * (i + 1), gap)
    ];

CollageLayout _wheel(String id, String name, int n, double inner,
        {bool centre = true}) =>
    CollageLayout(
        id,
        name,
        'دوائر',
        (g) => [
              if (centre) _circle(0.5, 0.5, inner - g),
              ..._ring(_c, n, inner, 0.49, g),
            ]);

// شرفة مقوسة من قطاعات
CollageLayout _arch(String id, String name, int n, double from, double to,
        double r0, double r1, double cy) =>
    CollageLayout(
        id,
        name,
        'أقواس',
        (g) => _ring(Offset(0.5, cy), n, r0, r1, g,
            from: from, sweep: to - from));

// بتلات دائرية حول مركز
List<Path> _petals(int n, double orbit, double r, double core, double g) => [
      _circle(0.5, 0.5, core),
      for (var i = 0; i < n; i++)
        () {
          final deg = -90 + 360 / n * i;
          final p = _at(_c, orbit, deg);
          return _and(
              _cut(_circle(p.dx, p.dy, r), _circle(0.5, 0.5, core + g)),
              _sector(_c, 0, 2, deg - 180 / n, deg + 180 / n, g));
        }(),
    ];

// شفرات ملتوية حول مركز
List<Path> _blades(int n, double r0, double r1, double twist, double g) => [
      for (var i = 0; i < n; i++)
        () {
          final a = -90 + 360 / n * i, step = 360 / n;
          final trim = g / r1 * 180 / pi;
          final path = Path();
          final p0 = _at(_c, r0, a);
          final p1 = _at(_c, r1, a + twist);
          final p2 = _at(_c, r1, a + twist + step - trim);
          final p3 = _at(_c, r0, a + step - trim);
          final m1 = _at(_c, (r0 + r1) / 2, a + twist * 0.1);
          final m2 = _at(_c, (r0 + r1) / 2, a + step - trim + twist * 0.1);
          path
            ..moveTo(p0.dx, p0.dy)
            ..quadraticBezierTo(m1.dx, m1.dy, p1.dx, p1.dy)
            ..arcTo(Rect.fromCircle(center: _c, radius: r1), _rad(a + twist),
                _rad(step - trim), false)
            ..lineTo(p2.dx, p2.dy)
            ..quadraticBezierTo(m2.dx, m2.dy, p3.dx, p3.dy)
            ..close();
          return path;
        }(),
    ];

Path _heart() => Path()
  ..moveTo(0.5, 0.22)
  ..cubicTo(0.62, 0.0, 1.0, 0.02, 0.98, 0.34)
  ..cubicTo(0.97, 0.6, 0.7, 0.78, 0.5, 0.97)
  ..cubicTo(0.3, 0.78, 0.03, 0.6, 0.02, 0.34)
  ..cubicTo(0.0, 0.02, 0.38, 0.0, 0.5, 0.22)
  ..close();

// شريط عريض على منحنى، لقطع الفراغ داخل شكل
Path _band(Offset a, Offset c1, Offset c2, Offset b, double width) {
  final left = <Offset>[], right = <Offset>[];
  Offset point(double t) {
    final u = 1 - t;
    return a * (u * u * u) +
        c1 * (3 * u * u * t) +
        c2 * (3 * u * t * t) +
        b * (t * t * t);
  }

  for (var i = 0; i <= 40; i++) {
    final t = i / 40;
    var d = point(min(1, t + 0.01)) - point(max(0, t - 0.01));
    d = d / max(1e-6, d.distance);
    final n = Offset(-d.dy, d.dx) * (width / 2);
    left.add(point(t) + n);
    right.add(point(t) - n);
  }
  return _poly([...left, ...right.reversed]);
}

// يقسم شكلاً بمنحنيات إلى قطع
List<Path> _split(Path shape, List<Path> regions, List<Path> cuts) => [
      for (final r in regions)
        cuts.fold(_and(shape, r), (piece, c) => _cut(piece, c))
    ];

Path _rect(double l, double t, double r, double b) =>
    Path()..addRect(Rect.fromLTRB(l, t, r, b));

Path _round(double l, double t, double r, double b, double radius) => Path()
  ..addRRect(RRect.fromRectAndRadius(
      Rect.fromLTRB(l, t, r, b), Radius.circular(radius)));

Path _hexagon(Offset c, double r) =>
    _poly([for (var i = 0; i < 6; i++) _at(c, r, 60.0 * i)]);

Path _leaf(Offset a, Offset b, double bulge) {
  final m = (a + b) / 2, d = b - a;
  final n = Offset(-d.dy, d.dx) * bulge;
  return Path()
    ..moveTo(a.dx, a.dy)
    ..quadraticBezierTo((m + n).dx, (m + n).dy, b.dx, b.dy)
    ..quadraticBezierTo((m - n).dx, (m - n).dy, a.dx, a.dy)
    ..close();
}

final collageLayouts = <CollageLayout>[
  // ───── دوائر ─────
  _wheel('wheel6', 'دولاب 6', 6, 0.23),
  _wheel('wheel8', 'دولاب 8', 8, 0.24),
  _wheel('wheel10', 'دولاب 10', 10, 0.26),
  _wheel('wheel12', 'دولاب 12', 12, 0.27),
  _wheel('ring8', 'حلقة 8', 8, 0.28, centre: false),
  _wheel('ring6', 'حلقة 6', 6, 0.24, centre: false),
  CollageLayout('pie6', 'دائرة مقسمة', 'دوائر', (g) => _ring(_c, 6, 0, 0.49, g)),
  CollageLayout(
      'tworings',
      'حلقتان',
      'دوائر',
      (g) => [
            _circle(0.5, 0.5, 0.15 - g),
            ..._ring(_c, 5, 0.15, 0.31, g),
            ..._ring(_c, 10, 0.31, 0.49, g, from: -72),
          ]),
  // ───── أقواس ─────
  _arch('arch5', 'قوس 5', 5, 180, 360, 0.25, 0.49, 0.72),
  _arch('arch7', 'قوس 7', 7, 180, 360, 0.28, 0.49, 0.72),
  _arch('fan4', 'مروحة 4', 4, 215, 325, 0.24, 0.59, 0.84),
  _arch('fan6', 'مروحة 6', 6, 205, 335, 0.22, 0.53, 0.79),
  _arch('c6', 'حرف C', 6, 45, 315, 0.24, 0.49, 0.5),
  _arch('cright', 'هلال يمين', 5, -90, 90, 0.27, 0.49, 0.5),
  CollageLayout(
      'cring',
      'قوس ودائرة',
      'أقواس',
      (g) => [
            _circle(0.56, 0.5, 0.3),
            ..._ring(const Offset(0.54, 0.5), 7, 0.31, 0.49, g,
                from: 60, sweep: 240),
          ]),
  CollageLayout(
      'sunrise',
      'شروق',
      'أقواس',
      (g) => [
            _sector(const Offset(0.5, 0.82), 0, 0.3, 180, 360),
            ..._ring(const Offset(0.5, 0.82), 7, 0.3 + g, 0.5, g,
                from: 180, sweep: 180),
          ]),
  CollageLayout(
      'bands3',
      'شرائط مقوسة',
      'أقواس',
      (g) => [
            for (var i = 0; i < 3; i++)
              _sector(const Offset(0.5, 1.35), 1.03 - i * 0.27,
                  1.28 - i * 0.27 - g, 249, 291)
          ]),
  CollageLayout(
      'parens',
      'أقواس محيطة',
      'أقواس',
      (g) => [
            _circle(0.5, 0.5, 0.27),
            _sector(_c, 0.3, 0.38, 110, 250),
            _sector(_c, 0.3, 0.38, -70, 70),
            _sector(_c, 0.41, 0.49, 125, 235),
            _sector(_c, 0.41, 0.49, -55, 55),
          ]),
  CollageLayout(
      'crescents',
      'أهلّة متتالية',
      'أقواس',
      (g) => [
            _circle(0.63, 0.5, 0.33),
            _cut(_circle(0.5, 0.5, 0.42), _circle(0.6, 0.5, 0.39 + g)),
            _cut(_circle(0.42, 0.5, 0.42), _circle(0.52, 0.5, 0.41 + g)),
          ]),
  CollageLayout(
      'orbit',
      'مدار',
      'أقواس',
      (g) => [
            _circle(0.42, 0.52, 0.28),
            _cut(_circle(0.42, 0.52, 0.41), _circle(0.48, 0.52, 0.37)),
            for (var i = 0; i < 5; i++)
              () {
                final p =
                    _at(const Offset(0.44, 0.52), 0.43, -60 + 30.0 * i);
                return _circle(p.dx, p.dy, 0.085 - g / 2);
              }(),
          ]),
  // ───── زهور ونجوم ─────
  CollageLayout(
      'flower6', 'زهرة 6', 'زهور', (g) => _petals(6, 0.33, 0.165, 0.2, g)),
  CollageLayout(
      'flower8', 'زهرة 8', 'زهور', (g) => _petals(8, 0.36, 0.14, 0.23, g)),
  CollageLayout(
      'flower4', 'زهرة 4', 'زهور', (g) => _petals(4, 0.28, 0.215, 0.2, g)),
  CollageLayout(
      'sun8',
      'نجمة مشعة',
      'زهور',
      (g) => [
            _circle(0.5, 0.5, 0.23),
            for (var i = 0; i < 8; i++)
              _cut(
                  _poly([
                    _at(_c, 0.23, -90 + 45.0 * i - 22),
                    _at(_c, 0.34, -90 + 45.0 * i - 16),
                    _at(_c, 0.5, -90 + 45.0 * i),
                    _at(_c, 0.34, -90 + 45.0 * i + 16),
                    _at(_c, 0.23, -90 + 45.0 * i + 22),
                  ]),
                  _circle(0.5, 0.5, 0.23 + g)),
          ]),
  CollageLayout('star6', 'نجمة', 'زهور', (g) {
    const c = Offset(0.5, 0.53);
    Offset inner(int i) => _at(c, 0.2, -54 + 72.0 * i);
    return [
      _poly([for (var i = 0; i < 5; i++) inner(i)]),
      for (var i = 0; i < 5; i++)
        _poly([
          _at(inner((i + 4) % 5), g, -90 + 72.0 * i),
          _at(c, 0.52, -90 + 72.0 * i),
          _at(inner(i), g, -90 + 72.0 * i),
        ]),
    ];
  }),
  // ───── دوامات ─────
  CollageLayout(
      'swirl5', 'دوامة 5', 'دوامات', (g) => _blades(5, 0.13, 0.49, 85, g * 1.4)),
  CollageLayout(
      'swirl10',
      'دوامة وقلب',
      'دوامات',
      (g) => [
            _circle(0.5, 0.5, 0.22 - g),
            ..._blades(10, 0.22, 0.49, 55, g),
          ]),
  CollageLayout(
      'shutter',
      'عدسة الكاميرا',
      'دوامات',
      (g) => [
            _circle(0.5, 0.5, 0.2),
            for (var i = 0; i < 8; i++)
              _cut(
                  _poly([
                    _at(_c, 0.2 + g, 45.0 * i),
                    _at(_c, 0.49, 45.0 * i + 38),
                    _at(_c, 0.49, 45.0 * i + 80),
                    _at(_c, 0.2 + g, 45.0 * i + 45 - g * 200),
                  ]),
                  _circle(0.5, 0.5, 0.2 + g)),
          ]),
  CollageLayout(
      'hexshutter',
      'سداسي ملتف',
      'دوامات',
      (g) => [
            _hexagon(_c, 0.24),
            for (var i = 0; i < 6; i++)
              _cut(
                  _poly([
                    _at(_c, 0.25 + g, 60.0 * i),
                    _at(_c, 0.5, 60.0 * i),
                    _at(_c, 0.5, 60.0 * i + 60 - g * 150),
                  ]),
                  _hexagon(_c, 0.24 + g)),
          ]),
  // ───── أشكال ─────
  CollageLayout('heart', 'قلب', 'أشكال', (g) {
    final cut1 = _band(const Offset(0.72, 0.0), const Offset(0.5, 0.35),
        const Offset(0.78, 0.6), const Offset(0.35, 1.0), g * 1.4);
    final left = _poly(const [
      Offset(0, 0), Offset(0.72, 0), Offset(0.6, 0.4), Offset(0.62, 0.62),
      Offset(0.35, 1), Offset(0, 1)
    ]);
    final right = _cut(_rect(0, 0, 1, 1), left);
    final low = _poly(const [
      Offset(0.5, 0.62), Offset(1, 0.5), Offset(1, 1), Offset(0.3, 1)
    ]);
    return _split(
        _heart(),
        [left, _cut(right, low), _and(right, low)],
        [cut1, _band(const Offset(0.52, 0.68), const Offset(0.65, 0.56),
            const Offset(0.8, 0.62), const Offset(1.05, 0.45), g * 1.4)]);
  }),
  CollageLayout('yinyang', 'موجة S', 'أشكال', (g) {
    final left = Path()
      ..moveTo(0, 0)
      ..lineTo(0.5, 0)
      ..cubicTo(0.9, 0.3, 0.1, 0.7, 0.5, 1)
      ..lineTo(0, 1)
      ..close();
    final s = _band(const Offset(0.5, 0), const Offset(0.9, 0.3),
        const Offset(0.1, 0.7), const Offset(0.5, 1), g * 2);
    return _split(_circle(0.5, 0.5, 0.49),
        [left, _cut(_rect(0, 0, 1, 1), left)], [s]);
  }),
  CollageLayout(
      'swoosh',
      'دائرتان وشريط',
      'أشكال',
      (g) => [
            _circle(0.34, 0.33, 0.27),
            _circle(0.71, 0.73, 0.23),
            _cut(
                _band(const Offset(0.62, 0.04), const Offset(1.05, 0.5),
                    const Offset(0.05, 0.55), const Offset(0.4, 0.97), 0.1),
                Path.combine(
                    PathOperation.union,
                    _circle(0.34, 0.33, 0.29),
                    _circle(0.71, 0.73, 0.25))),
          ]),
  CollageLayout('waves', 'ثلاث موجات', 'أشكال', (g) {
    final shape = _circle(0.5, 0.5, 0.49);
    final a = _band(const Offset(0.75, 0), const Offset(0.2, 0.25),
        const Offset(0.6, 0.6), const Offset(0.02, 0.8), g * 2);
    final b = _band(const Offset(1, 0.2), const Offset(0.45, 0.4),
        const Offset(0.9, 0.75), const Offset(0.3, 1), g * 2);
    final one = Path()
      ..moveTo(0, 0)
      ..lineTo(0.75, 0)
      ..cubicTo(0.2, 0.25, 0.6, 0.6, 0.02, 0.8)
      ..lineTo(0, 0.8)
      ..close();
    final three = Path()
      ..moveTo(1, 0.2)
      ..cubicTo(0.45, 0.4, 0.9, 0.75, 0.3, 1)
      ..lineTo(1, 1)
      ..close();
    return _split(shape,
        [one, _cut(_cut(_rect(0, 0, 1, 1), one), three), three], [a, b]);
  }),
  CollageLayout(
      'leaves',
      'أوراق',
      'أشكال',
      (g) => [
            _leaf(const Offset(0.5, 0.96), const Offset(0.62, 0.04), 0.55),
            _leaf(Offset(0.46 - g, 0.96), const Offset(0.06, 0.2), -0.42),
            _leaf(Offset(0.54 + g, 0.96), const Offset(0.96, 0.4), 0.4),
          ]),
  CollageLayout(
      'infinity',
      'اللانهاية',
      'أشكال',
      (g) => [
            _circle(0.26, 0.5, 0.215),
            _circle(0.74, 0.5, 0.215),
            _cut(_circle(0.26, 0.5, 0.26), _circle(0.26, 0.5, 0.215 + g)),
            _cut(_circle(0.74, 0.5, 0.26),
                _circle(0.74, 0.5, 0.215 + g)),
          ]),
  CollageLayout('sletter', 'حرف S', 'أشكال', (g) {
    const top = Offset(0.5, 0.275), bottom = Offset(0.5, 0.725);
    return [
      ..._ring(top, 3, 0.09, 0.26, g, from: 90, sweep: 235),
      ..._ring(bottom, 3, 0.09, 0.26, g, from: -90, sweep: 235),
    ];
  }),
  // ───── شبكات ─────
  CollageLayout('honey', 'خلية نحل', 'شبكات', (g) {
    const r = 0.17;
    return [
      _hexagon(_c, r - g / 2),
      for (var i = 0; i < 6; i++)
        _hexagon(_at(_c, r * sqrt(3), 30 + 60.0 * i), r - g / 2),
    ];
  }),
  CollageLayout('diamonds', 'معينات', 'شبكات', (g) {
    Path diamond(double x, double y, double r) => _poly([
          Offset(x, y - r),
          Offset(x + r, y),
          Offset(x, y + r),
          Offset(x - r, y)
        ]);
    return [
      diamond(0.5, 0.5, 0.25),
      for (final p in const [
        Offset(0.5, 0.13),
        Offset(0.87, 0.5),
        Offset(0.5, 0.87),
        Offset(0.13, 0.5),
        Offset(0.27, 0.27),
        Offset(0.73, 0.27),
        Offset(0.73, 0.73),
        Offset(0.27, 0.73),
      ])
        diamond(p.dx, p.dy, 0.125 - g),
    ];
  }),
  CollageLayout('frame12', 'إطار مستدير', 'شبكات', (g) {
    final ring = _cut(_round(0.02, 0.02, 0.98, 0.98, 0.22),
        _round(0.23, 0.23, 0.77, 0.77, 0.16));
    const cuts = [0.0, 0.34, 0.66, 1.0];
    return [
      _round(0.23 + g, 0.23 + g, 0.77 - g, 0.77 - g, 0.15),
      for (var row = 0; row < 3; row++)
        for (var col = 0; col < 3; col++)
          if (row != 1 || col != 1)
            _and(
                ring,
                _rect(cuts[col] + g / 2, cuts[row] + g / 2,
                    cuts[col + 1] - g / 2, cuts[row + 1] - g / 2)),
    ];
  }),
  CollageLayout(
      'capsules',
      'كبسولات',
      'شبكات',
      (g) => [
            for (var i = 0; i < 4; i++)
              _round(0.06, 0.03 + i * 0.24 + g / 2, 0.94,
                  0.25 + i * 0.24 - g / 2, 0.11),
          ]),
  CollageLayout(
      'around',
      'حول الدائرة',
      'شبكات',
      (g) => [
            _circle(0.5, 0.5, 0.2),
            for (final r in const [
              Rect.fromLTRB(0.02, 0.06, 0.47, 0.3),
              Rect.fromLTRB(0.53, 0.06, 0.98, 0.3),
              Rect.fromLTRB(0.02, 0.36, 0.29, 0.64),
              Rect.fromLTRB(0.71, 0.36, 0.98, 0.64),
              Rect.fromLTRB(0.02, 0.7, 0.47, 0.94),
              Rect.fromLTRB(0.53, 0.7, 0.98, 0.94),
            ])
              _cut(
                  _round(r.left + g / 2, r.top, r.right - g / 2, r.bottom, 0.07),
                  _circle(0.5, 0.5, 0.2 + g * 1.5)),
          ]),
  CollageLayout(
      'stack',
      'صورة ومصغرات',
      'شبكات',
      (g) => [
            _round(0.03, 0.08, 0.72, 0.92, 0.08),
            for (var i = 0; i < 3; i++)
              _round(0.75 + g, 0.08 + i * 0.285 + g / 2, 0.97,
                  0.35 + i * 0.285 - g / 2, 0.06),
          ]),
];

// الحدود الفعلية للمسار: getBounds تشمل نقاط التحكم فتخرج عن الشكل
Rect tightBounds(Path path) {
  Rect? box;
  for (final m in path.computeMetrics()) {
    for (var i = 0; i <= 48; i++) {
      final p = m.getTangentForOffset(m.length * i / 48)!.position;
      final dot = Rect.fromPoints(p, p);
      box = box?.expandToInclude(dot) ?? dot;
    }
  }
  return box ?? path.getBounds();
}

CollageLayout layoutById(String? id) => collageLayouts.firstWhere(
    (l) => l.id == id,
    orElse: () => collageLayouts.first);
