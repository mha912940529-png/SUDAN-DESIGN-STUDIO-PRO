import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

// الأقنعة: كل قناع مسارات Bézier قابلة للتعديل نقطة نقطة.
// العقدة ست قيم بنسب من مربع العنصر: النقطة، ثم مقبض الدخول، ثم مقبض الخروج

typedef Node = List<double>;
typedef MaskContour = List<Node>;

const _kappa = 0.5522847498;

Node corner(double x, double y) => [x, y, x, y, x, y];

MaskContour polygon(List<double> xy) =>
    [for (var i = 0; i < xy.length; i += 2) corner(xy[i], xy[i + 1])];

MaskContour ellipse(double cx, double cy, double rx, double ry) {
  final kx = rx * _kappa, ky = ry * _kappa;
  return [
    [cx, cy - ry, cx - kx, cy - ry, cx + kx, cy - ry],
    [cx + rx, cy, cx + rx, cy - ky, cx + rx, cy + ky],
    [cx, cy + ry, cx + kx, cy + ry, cx - kx, cy + ry],
    [cx - rx, cy, cx - rx, cy + ky, cx - rx, cy - ky],
  ];
}

// قوس من زاوية إلى أخرى (بالدرجات، 0 يمين و90 أسفل) على قطع لا تتجاوز 90
MaskContour _arc(
    double cx, double cy, double rx, double ry, double from, double to) {
  final count = max(1, ((to - from).abs() / 90).ceil());
  final step = (to - from) / count * pi / 180;
  final k = 4 / 3 * tan(step / 4);
  final out = <Node>[];
  for (var i = 0; i <= count; i++) {
    final a = from * pi / 180 + step * i;
    final x = cx + rx * cos(a), y = cy + ry * sin(a);
    final tx = -rx * sin(a) * k, ty = ry * cos(a) * k;
    out.add([
      x,
      y,
      i == 0 ? x : x - tx,
      i == 0 ? y : y - ty,
      i == count ? x : x + tx,
      i == count ? y : y + ty,
    ]);
  }
  return out;
}

// قطاع حلقي: قوس خارجي ثم داخلي بالعكس
MaskContour band(double cx, double cy, double outer, double inner, double from,
        double to,
        [double squash = 1]) =>
    [
      ..._arc(cx, cy, outer, outer * squash, from, to),
      ..._arc(cx, cy, inner, inner * squash, to, from),
    ];

// منحنى ناعم يمر بالنقاط كلها
MaskContour smooth(List<Offset> points) {
  final n = points.length;
  return [
    for (var i = 0; i < n; i++)
      () {
        final p = points[i];
        final t = (points[(i + 1) % n] - points[(i - 1 + n) % n]) / 6;
        return [p.dx, p.dy, p.dx - t.dx, p.dy - t.dy, p.dx + t.dx, p.dy + t.dy];
      }()
  ];
}

MaskContour _blob(int seed, int count) {
  final random = Random(seed);
  return smooth([
    for (var i = 0; i < count; i++)
      () {
        final a = 2 * pi * i / count;
        final r = 0.34 + random.nextDouble() * 0.14;
        return Offset(0.5 + r * cos(a), 0.5 + r * sin(a));
      }()
  ]);
}

MaskContour _regular(int sides) => polygon([
      for (var i = 0; i < sides; i++) ...[
        0.5 + 0.5 * cos(-pi / 2 + 2 * pi * i / sides),
        0.5 + 0.5 * sin(-pi / 2 + 2 * pi * i / sides),
      ]
    ]);

// حافة موجية تمر بالنقاط: المماس أفقي عند القمم، والطرفان يتصلان بالأضلاع
// المستقيمة. المقابض تتبع اتجاه السير (من اليمين لليسار أو العكس)
MaskContour _wave(List<Offset> points) => [
      for (var i = 0; i < points.length; i++)
        () {
          final p = points[i];
          final back = i == 0 ? 0.0 : (points[i - 1].dx - p.dx) * 0.45;
          final next = i == points.length - 1
              ? 0.0
              : (points[i + 1].dx - p.dx) * 0.45;
          return [p.dx, p.dy, p.dx + back, p.dy, p.dx + next, p.dy];
        }()
    ];

const _lower = [
  Offset(1, 0.86),
  Offset(0.73, 0.74),
  Offset(0.28, 0.98),
  Offset(0, 0.86),
];
const _upper = [
  Offset(0, 0.14),
  Offset(0.28, 0.02),
  Offset(0.73, 0.26),
  Offset(1, 0.14),
];

MaskContour _waveBottom() => [corner(0, 0), corner(1, 0), ..._wave(_lower)];

MaskContour _mirrorY(MaskContour c) => [
      for (final n in c) [n[0], 1 - n[1], n[2], 1 - n[3], n[4], 1 - n[5]]
    ];

MaskContour _turn(MaskContour c) =>
    [for (final n in c) [n[1], n[0], n[3], n[2], n[5], n[4]]];

final maskCatalog = <String, Map<String, List<MaskContour> Function()>>{
  'أقواس': {
    'نافذة مقوسة': () => [
          [
            corner(0, 1),
            ..._arc(0.5, 0.5, 0.5, 0.5, 180, 360),
            corner(1, 1),
          ]
        ],
    'قوس سفلي': () => [
          _mirrorY([
            corner(0, 1),
            ..._arc(0.5, 0.5, 0.5, 0.5, 180, 360),
            corner(1, 1),
          ])
        ],
    'قوس عريض': () => [band(0.5, 0.95, 0.5, 0.26, 180, 360, 1.85)],
    'قوس رفيع': () => [band(0.5, 0.95, 0.5, 0.4, 180, 360, 1.85)],
    'قوس جانبي': () => [_turn(band(0.5, 0.95, 0.5, 0.28, 180, 360, 1.85))],
    'ربع قوس': () => [band(1, 1, 1, 0.58, 180, 270)],
    'حلقة': () => [ellipse(0.5, 0.5, 0.5, 0.5), ellipse(0.5, 0.5, 0.3, 0.3)],
  },
  'دوائر': {
    'دائرة': () => [ellipse(0.5, 0.5, 0.5, 0.5)],
    'بيضاوي': () => [ellipse(0.5, 0.5, 0.36, 0.5)],
    'نصف علوي': () => [_arc(0.5, 1, 0.5, 1, 180, 360)],
    'نصف سفلي': () => [_arc(0.5, 0, 0.5, 1, 0, 180)],
    'نصف أيمن': () => [_arc(0, 0.5, 1, 0.5, -90, 90)],
    'نصف أيسر': () => [_arc(1, 0.5, 1, 0.5, 90, 270)],
    'ربع دائرة': () => [
          [corner(1, 1), ..._arc(1, 1, 1, 1, 180, 270)]
        ],
    'دوائر متقاطعة': () =>
        [ellipse(0.34, 0.5, 0.34, 0.5), ellipse(0.66, 0.5, 0.34, 0.5)],
  },
  'هندسية': {
    'مثلث': () => [polygon([0.5, 0, 1, 1, 0, 1])],
    'مثلث مقلوب': () => [polygon([0, 0, 1, 0, 0.5, 1])],
    'معين': () => [_regular(4)],
    'خماسي': () => [_regular(5)],
    'سداسي': () => [_regular(6)],
    'ثماني': () => [_regular(8)],
    'إطار متداخل': () => [
          polygon([0, 0, 1, 0, 1, 1, 0, 1]),
          polygon([0.12, 0.12, 0.88, 0.12, 0.88, 0.88, 0.12, 0.88]),
          polygon([0.22, 0.22, 0.78, 0.22, 0.78, 0.78, 0.22, 0.78]),
        ],
  },
  'مائلة': {
    'مائل يمين': () => [polygon([0.22, 0, 1, 0, 0.78, 1, 0, 1])],
    'مائل يسار': () => [polygon([0, 0, 0.78, 0, 1, 1, 0.22, 1])],
    'قطع سفلي': () => [polygon([0, 0, 1, 0, 1, 0.75, 0, 1])],
    'قطع علوي': () => [polygon([0, 0.25, 1, 0, 1, 1, 0, 1])],
    'شبه منحرف': () => [polygon([0.18, 0, 0.82, 0, 1, 1, 0, 1])],
    'رأس سهم': () =>
        [polygon([0, 0, 0.75, 0, 1, 0.5, 0.75, 1, 0, 1, 0.25, 0.5])],
  },
  'موجات': {
    'موجة سفلية': () => [_waveBottom()],
    'موجة علوية': () => [_mirrorY(_waveBottom())],
    'موجة جانبية': () => [_turn(_waveBottom())],
    'موجتان': () => [
          [..._wave(_upper), ..._wave(_lower)]
        ],
    'حافة متعرجة': () => [
          polygon([
            0, 0, 1, 0, 1, 0.86, //
            for (var i = 11; i >= 0; i--) ...[i / 12, i.isOdd ? 1.0 : 0.86],
          ])
        ],
  },
  'عضوية': {
    'شكل حر ١': () => [_blob(3, 7)],
    'شكل حر ٢': () => [_blob(11, 8)],
    'شكل حر ٣': () => [_blob(29, 6)],
    'شكل حر ٤': () => [_blob(47, 9)],
    'قطرة': () => [
          [
            [0.5, 0, 0.5, 0, 0.5, 0],
            [0.86, 0.66, 0.7, 0.3, 0.98, 0.86],
            [0.5, 1, 0.75, 1, 0.25, 1],
            [0.14, 0.66, 0.02, 0.86, 0.3, 0.3],
          ]
        ],
    'ورقة': () => [
          [
            [0, 1, 0, 0.45, 0, 1],
            [1, 0, 0.45, 0, 1, 0.55],
            [0, 1, 0.55, 1, 0, 1],
          ]
        ],
  },
  'شرائط': {
    'شريط منحني': () => [
          [
            [0, 0.55, 0, 0.55, 0.3, 0.05],
            [1, 0.1, 0.65, 0.75, 1, 0.1],
            [1, 0.45, 1, 0.45, 0.65, 1.0],
            [0, 0.9, 0.3, 0.45, 0, 0.9],
          ]
        ],
    'حرف S': () => [
          smooth(const [
            Offset(0.35, 0.02),
            Offset(0.92, 0.12),
            Offset(0.62, 0.45),
            Offset(0.95, 0.78),
            Offset(0.62, 0.98),
            Offset(0.08, 0.86),
            Offset(0.4, 0.55),
            Offset(0.06, 0.22),
          ])
        ],
    'ثلاث شرائح': () => [
          polygon([0.08, 0, 0.36, 0, 0.28, 1, 0, 1]),
          polygon([0.42, 0, 0.7, 0, 0.62, 1, 0.34, 1]),
          polygon([0.76, 0, 1, 0, 0.96, 1, 0.68, 1]),
        ],
    'شرائط أفقية': () => [
          polygon([0, 0, 1, 0, 1, 0.3, 0, 0.3]),
          polygon([0, 0.35, 1, 0.35, 1, 0.65, 0, 0.65]),
          polygon([0, 0.7, 1, 0.7, 1, 1, 0, 1]),
        ],
    'شرائط متعرجة': () => [
          for (final x in const [0.0, 0.35, 0.7])
            polygon([
              x, 0, x + 0.18, 0, x + 0.3, 0.33, x + 0.18, 0.66, x + 0.3, 1, //
              x + 0.12, 1, x, 0.66, x + 0.12, 0.33,
            ]),
        ],
  },
};

// ───── أشكال إضافية ─────

MaskContour _star(int points, double inner) => polygon([
      for (var i = 0; i < points * 2; i++) ...[
        0.5 + (i.isEven ? 0.5 : 0.5 * inner) * cos(-pi / 2 + pi * i / points),
        0.5 + (i.isEven ? 0.5 : 0.5 * inner) * sin(-pi / 2 + pi * i / points),
      ]
    ]);

MaskContour _heart() => [
      [0.5, 0.24, 0.5, 0.24, 0.5, 0.24],
      [0.76, 0.03, 0.6, 0.03, 0.92, 0.03],
      [1, 0.31, 1, 0.14, 1, 0.56],
      [0.5, 1, 0.78, 0.76, 0.22, 0.76],
      [0, 0.31, 0, 0.56, 0, 0.14],
      [0.24, 0.03, 0.08, 0.03, 0.4, 0.03],
    ];

MaskContour _cloud() => smooth(const [
      Offset(0.28, 0.24),
      Offset(0.48, 0.06),
      Offset(0.68, 0.2),
      Offset(0.9, 0.3),
      Offset(0.97, 0.58),
      Offset(0.82, 0.82),
      Offset(0.6, 0.78),
      Offset(0.42, 0.94),
      Offset(0.2, 0.8),
      Offset(0.04, 0.6),
      Offset(0.1, 0.36),
    ]);

// حافة ورق ممزق: أسنان غير منتظمة ثابتة لكل رقم
MaskContour _torn(int seed, {bool top = false, bool bottom = true}) {
  final random = Random(seed);
  double jag() => random.nextDouble() * 0.07;
  return polygon([
    if (top)
      for (var i = 0; i <= 22; i++) ...[i / 22, jag()]
    else ...[0, 0, 1, 0],
    if (bottom)
      for (var i = 22; i >= 0; i--) ...[i / 22, 1 - jag()]
    else ...[1, 1, 0, 1],
  ]);
}

final extraMasks = <String, Map<String, List<MaskContour> Function()>>{
  'أقواس': {
    'قوسان متقابلان': () => [
          band(0.5, 0.48, 0.5, 0.3, 180, 360, 0.95),
          band(0.5, 0.52, 0.5, 0.3, 0, 180, 0.95),
        ],
    'قوس أيسر': () => [
          _mirrorX(_turn(band(0.5, 0.95, 0.5, 0.28, 180, 360, 1.85)))
        ],
    'أقواس متتالية': () => [
          band(0.5, 1, 0.5, 0.4, 180, 360, 1.9),
          band(0.5, 1, 0.33, 0.23, 180, 360, 1.9),
          band(0.5, 1, 0.16, 0.06, 180, 360, 1.9),
        ],
    'بوابة': () => [
          [corner(0, 1), ..._arc(0.5, 0.38, 0.5, 0.38, 180, 360), corner(1, 1)],
          [
            corner(0.22, 1),
            ..._arc(0.5, 0.45, 0.28, 0.24, 180, 360),
            corner(0.78, 1)
          ],
        ],
  },
  'قلوب ونجوم': {
    'قلب': () => [_heart()],
    'نجمة خماسية': () => [_star(5, 0.45)],
    'نجمة ثمانية': () => [_star(8, 0.7)],
    'انفجار خبر': () => [_star(14, 0.76)],
    'ختم': () => [_star(28, 0.9)],
    'سحابة': () => [_cloud()],
    'فقاعة كلام': () => [
          polygon([
            0, 0, 1, 0, 1, 0.76, 0.42, 0.76, 0.2, 1, 0.24, 0.76, 0, 0.76 //
          ])
        ],
    'درع': () => [
          [
            corner(0, 0),
            corner(1, 0),
            [1, 0.55, 1, 0.55, 1, 0.78],
            [0.5, 1, 0.8, 0.94, 0.2, 0.94],
            [0, 0.55, 0, 0.78, 0, 0.55],
          ]
        ],
  },
  'هندسية': {
    'زائد': () => [
          polygon([
            0.32, 0, 0.68, 0, 0.68, 0.32, 1, 0.32, 1, 0.68, 0.68, 0.68, //
            0.68, 1, 0.32, 1, 0.32, 0.68, 0, 0.68, 0, 0.32, 0.32, 0.32,
          ])
        ],
    'حرف L': () => [polygon([0, 0, 0.45, 0, 0.45, 0.55, 1, 0.55, 1, 1, 0, 1])],
    'سهم': () => [
          polygon([0, 0.28, 0.6, 0.28, 0.6, 0, 1, 0.5, 0.6, 1, 0.6, 0.72, 0, 0.72])
        ],
  },
  'موجات': {
    'ورق ممزق سفلي': () => [_torn(5)],
    'ورق ممزق علوي': () => [_torn(9, top: true, bottom: false)],
    'ورق ممزق من الجهتين': () => [_torn(13, top: true)],
  },
  'عضوية': {
    'شكل حر ٥': () => [_blob(61, 7)],
    'شكل حر ٦': () => [_blob(73, 10)],
    'شكل حر ٧': () => [_blob(89, 5)],
    'شكل حر ٨': () => [_blob(97, 8)],
  },
  'تقسيمات': {
    'شبكة ٤': () => [
          for (final y in const [0.0, 0.52])
            for (final x in const [0.0, 0.52])
              polygon([x, y, x + .48, y, x + .48, y + .48, x, y + .48]),
        ],
    'أربع دوائر': () => [
          for (final y in const [0.25, 0.75])
            for (final x in const [0.25, 0.75]) ellipse(x, y, 0.24, 0.24),
        ],
    'رئيسية وثلاث': () => [
          polygon([0, 0, 1, 0, 1, 0.64, 0, 0.64]),
          for (final x in const [0.0, 0.345, 0.69])
            polygon([x, .68, x + .31, .68, x + .31, 1, x, 1]),
        ],
    'تقسيم مائل': () => [
          polygon([0, 0, 0.62, 0, 0.36, 1, 0, 1]),
          polygon([0.66, 0, 1, 0, 1, 1, 0.4, 1]),
        ],
    'دائرة وحلقة': () => [
          ellipse(0.5, 0.5, 0.5, 0.5),
          ellipse(0.5, 0.5, 0.4, 0.4),
          ellipse(0.5, 0.5, 0.34, 0.34),
        ],
    'مثلثات متقابلة': () => [
          polygon([0, 0, 0.47, 0.5, 0, 1]),
          polygon([0.04, 0, 0.96, 0, 0.5, 0.47]),
          polygon([1, 0, 1, 1, 0.53, 0.5]),
          polygon([0.04, 1, 0.5, 0.53, 0.96, 1]),
        ],
  },
};

MaskContour _mirrorX(MaskContour c) => [
      for (final n in c) [1 - n[0], n[1], 1 - n[2], n[3], 1 - n[4], n[5]]
    ];

// المكتبة كاملة: الأساسية ثم الإضافية داخل أقسامها
final allMasks = <String, Map<String, List<MaskContour> Function()>>{
  for (final group in {...maskCatalog.keys, ...extraMasks.keys})
    group: {...?maskCatalog[group], ...?extraMasks[group]},
};

Map<String, dynamic> namedMask(String name) => maskOf(
    name, allMasks.values.firstWhere((g) => g.containsKey(name))[name]!());

Map<String, dynamic> maskOf(String name, List<MaskContour> paths) =>
    <String, dynamic>{'name': name, 'paths': paths};

// نسخة قابلة للتعديل من مسارات قناع محفوظ
List<MaskContour> contoursOf(Map mask) => [
      for (final c in mask['paths'] as List)
        [
          for (final n in c as List)
            [for (final v in n as List) (v as num).toDouble()]
        ]
    ];

Path contourPath(List<MaskContour> paths, Size s) {
  final path = Path()..fillType = PathFillType.evenOdd;
  for (final c in paths) {
    if (c.length < 2) continue;
    path.moveTo(c[0][0] * s.width, c[0][1] * s.height);
    for (var i = 0; i < c.length; i++) {
      final a = c[i], b = c[(i + 1) % c.length];
      path.cubicTo(a[4] * s.width, a[5] * s.height, b[2] * s.width,
          b[3] * s.height, b[0] * s.width, b[1] * s.height);
    }
    path.close();
  }
  return path;
}

Path maskPath(Map mask, Size s) {
  final path = contourPath(contoursOf(mask), s);
  // القناع المعكوس: يظهر ما خارج الشكل
  if (mask['invert'] == true) path.addRect(Offset.zero & s);
  return path;
}

// نقطة جديدة في منتصف القطعة التالية للعقدة، دون تغيير الشكل
void splitNode(MaskContour c, int i) {
  final a = c[i], b = c[(i + 1) % c.length];
  Offset mid(Offset p, Offset q) => (p + q) / 2;
  final p0 = Offset(a[0], a[1]), p1 = Offset(a[4], a[5]);
  final p2 = Offset(b[2], b[3]), p3 = Offset(b[0], b[1]);
  final q0 = mid(p0, p1), q1 = mid(p1, p2), q2 = mid(p2, p3);
  final r0 = mid(q0, q1), r1 = mid(q1, q2);
  final m = mid(r0, r1);
  a[4] = q0.dx;
  a[5] = q0.dy;
  b[2] = q2.dx;
  b[3] = q2.dy;
  c.insert(i + 1, [m.dx, m.dy, r0.dx, r0.dy, r1.dx, r1.dy]);
}

// ناعمة ↔ زاوية حادة
void toggleSmooth(MaskContour c, int i) {
  final n = c[i];
  final sharp = n[0] == n[2] && n[1] == n[3] && n[0] == n[4] && n[1] == n[5];
  if (!sharp) {
    n
      ..[2] = n[0]
      ..[3] = n[1]
      ..[4] = n[0]
      ..[5] = n[1];
    return;
  }
  final prev = c[(i - 1 + c.length) % c.length], next = c[(i + 1) % c.length];
  final tx = (next[0] - prev[0]) / 6, ty = (next[1] - prev[1]) / 6;
  n
    ..[2] = n[0] - tx
    ..[3] = n[1] - ty
    ..[4] = n[0] + tx
    ..[5] = n[1] + ty;
}

// تبسيط رسم الإصبع (دوغلاس-بيكر)
List<Offset> simplify(List<Offset> points, double tolerance) {
  if (points.length < 3) return List.of(points);
  final a = points.first, b = points.last;
  final ab = b - a;
  var far = 0.0, at = 0;
  for (var i = 1; i < points.length - 1; i++) {
    final p = points[i] - a;
    final d = ab.distance < 1e-6
        ? p.distance
        : (ab.dx * p.dy - ab.dy * p.dx).abs() / ab.distance;
    if (d > far) {
      far = d;
      at = i;
    }
  }
  if (far <= tolerance) return [a, b];
  return [
    ...simplify(points.sublist(0, at + 1), tolerance),
    ...simplify(points.sublist(at), tolerance).skip(1),
  ];
}

// قناع من رسم الإصبع بنقاط بنسب المربع، أو null إن كان الرسم أصغر من شكل
Map<String, dynamic>? freehandMask(List<Offset> points) {
  if (points.length < 3) return null;
  final closed = [...points, points.first];
  // الرسم المغلق يبدأ وينتهي في النقطة نفسها: يبسط على نصفين
  final half = closed.length ~/ 2;
  final kept = [
    ...simplify(closed.sublist(0, half + 1), 0.015),
    ...simplify(closed.sublist(half), 0.015).skip(1),
  ]..removeLast();
  if (kept.length < 3) return null;
  return maskOf('رسم حر', [smooth(kept)]);
}

// ───── تنعيم الحواف ─────

final _soft = <String, ui.Image>{};

ui.Shader featherShader(Path path, Rect r, double sigma, String key) {
  final w = max(1, r.width.ceil()), h = max(1, r.height.ceil());
  final id = '$key|$w|$h|$sigma';
  var image = _soft[id];
  if (image == null) {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawPath(
        path,
        Paint()
          ..color = Colors.black
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma));
    final picture = recorder.endRecording();
    image = picture.toImageSync(w, h);
    picture.dispose();
    if (_soft.length > 12) _soft.remove(_soft.keys.first);
    _soft[id] = image;
  }
  return ui.ImageShader(
      image, TileMode.decal, TileMode.decal, Matrix4.identity().storage);
}

// أيقونة مصغرة للقناع
class MaskIcon extends CustomPainter {
  const MaskIcon(this.name, this.paths);
  final String name;
  final List<MaskContour> Function() paths;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
      contourPath(paths(), size), Paint()..color = Colors.white);

  @override
  bool shouldRepaint(MaskIcon old) => old.name != name;
}
