import 'dart:math';

import 'package:flutter/material.dart';

const shapeGroups = <String, Map<String, String>>{
  'الخطوط': {
    'line': 'خط',
    'dashed': 'خط متقطع',
    'dotted': 'خط منقط',
    'double_line': 'خط مزدوج',
    'line_dots': 'خط بدوائر',
    'line_squares': 'خط بمربعات',
    'line_arrow': 'خط بسهم',
    'wave': 'خط متموج',
    'zigzag': 'خط متعرج',
    'dash_dot': 'شرطة ونقطة',
    'thick_thin': 'سميك ورفيع',
    'triple_line': 'خط ثلاثي',
    'line_diamond': 'خط بمعين',
    'line_star': 'خط بنجمة',
    'scallop': 'خط مقوس',
  },
  'الأساسية': {
    'rect': 'مربع',
    'rounded': 'مربع دائري',
    'circle': 'دائرة',
    'triangle': 'مثلث',
    'triangle_down': 'مثلث مقلوب',
    'diamond': 'معين',
    'semicircle': 'نصف دائرة',
    'ring': 'حلقة',
    'right_triangle': 'مثلث قائم',
    'arch': 'قوس باب',
    'quarter': 'ربع دائرة',
    'square_ring': 'إطار مربع',
    'cut_corners': 'زوايا مقصوصة',
    'l_shape': 'حرف L',
    'oval_half': 'نصف دائرة جانبي',
  },
  'المضلعات': {
    'pentagon': 'خماسي',
    'hexagon': 'سداسي',
    'heptagon': 'سباعي',
    'octagon': 'ثماني',
    'nonagon': 'تساعي',
    'decagon': 'عشاري',
    'dodecagon': 'اثنا عشري',
  },
  'النجوم': {
    'star4': 'نجمة رباعية',
    'star': 'نجمة خماسية',
    'star6': 'نجمة سداسية',
    'star8': 'نجمة ثمانية',
    'burst': 'انفجار عرض',
    'seal': 'ختم',
    'star10': 'نجمة عشارية',
    'star12': 'نجمة 12',
    'star_thin': 'نجمة نحيفة',
    'sparkle': 'بريق',
    'burst24': 'انفجار كثيف',
    'burst10': 'انفجار حاد',
  },
  'الأسهم': {
    'arrow': 'سهم يمين',
    'arrow_left': 'سهم يسار',
    'arrow_up': 'سهم أعلى',
    'arrow_down': 'سهم أسفل',
    'arrow_both': 'سهم مزدوج',
    'chevron': 'سهم عريض',
    'arrow_notched': 'سهم مشقوق',
    'arrow_pentagon': 'سهم لافتة',
    'chevrons': 'سهمين',
    'chevrons3': 'ثلاثة أسهم',
    'arrow_bent': 'سهم منعطف',
    'arrow_thin': 'سهم رفيع',
  },
  'خريطة التدفق': {
    'pill': 'كبسولة',
    'parallelogram': 'متوازي أضلاع',
    'trapezoid': 'شبه منحرف',
    'hex_flat': 'سداسي ممدود',
    'document': 'مستند',
    'cylinder': 'أسطوانة',
    'delay': 'تأخير',
    'manual_input': 'إدخال يدوي',
    'off_page': 'صفحة أخرى',
  },
  'فقاعات الكلام': {
    'bubble': 'فقاعة',
    'bubble_round': 'فقاعة دائرية',
    'bubble_oval': 'فقاعة بيضاوية',
    'cloud': 'غيمة',
    'bubble_left': 'فقاعة يسار',
    'bubble_thought': 'فقاعة تفكير',
    'bubble_burst': 'صيحة',
  },
  'البانرات': {
    'ribbon': 'شريط',
    'bookmark': 'علامة',
    'pennant': 'راية',
    'tag': 'بطاقة سعر',
    'ribbon_left': 'شريط بذيل',
    'ribbon_ends': 'شريط طرفين',
    'banner_wave': 'راية متموجة',
    'ticket': 'تذكرة',
    'scroll': 'لفافة',
    'price_round': 'لافتة دائرية',
    'corner_band': 'شريط زاوية',
  },
  'متنوعة': {
    'heart': 'قلب',
    'drop': 'قطرة',
    'gear': 'ترس',
    'flower': 'زهرة',
    'plus': 'زائد',
    'cross': 'علامة خطأ',
    'asterisk': 'نجمة خطوط',
    'moon': 'هلال',
    'lightning': 'برق',
    'shield': 'درع',
    'crown': 'تاج',
    'pin': 'موقع',
    'check': 'صح',
    'play': 'تشغيل',
    'leaf': 'ورقة شجر',
    'sun': 'شمس',
    'house': 'منزل',
    'envelope': 'ظرف',
    'megaphone': 'مكبر صوت',
    'trophy': 'كأس',
  },
};

Path _polygon(Size s, List<double> v) {
  final path = Path()..moveTo(v[0] * s.width, v[1] * s.height);
  for (var i = 2; i < v.length; i += 2) {
    path.lineTo(v[i] * s.width, v[i + 1] * s.height);
  }
  return path..close();
}

// نقاط حول دائرة، ثم تمديدها لتملأ المربع
Path _radial(Size s, int count, [double inner = 1]) {
  final points = <Offset>[];
  final total = inner == 1 ? count : count * 2;
  for (var i = 0; i < total; i++) {
    final r = inner == 1 || i.isEven ? 1.0 : inner;
    final a = -pi / 2 + i * 2 * pi / total;
    points.add(Offset(r * cos(a), r * sin(a)));
  }
  final left = points.map((p) => p.dx).reduce(min);
  final top = points.map((p) => p.dy).reduce(min);
  final w = points.map((p) => p.dx).reduce(max) - left;
  final h = points.map((p) => p.dy).reduce(max) - top;
  return _polygon(s, [
    for (final p in points) ...[(p.dx - left) / w, (p.dy - top) / h],
  ]);
}

Path shapePath(String type, Size s, double t) {
  final w = s.width;
  final h = s.height;
  final r = Offset.zero & s;
  final mid = h / 2;
  Path bar(double y, [double? height]) => Path()
    ..addRect(Rect.fromCenter(
        center: Offset(w / 2, y), width: w, height: height ?? t));
  Path oval(double x, double y, double rx, double ry) => Path()
    ..addOval(Rect.fromCenter(
        center: Offset(x * w, y * h), width: rx * w * 2, height: ry * h * 2));
  Path round(Rect rect, double radius) =>
      Path()..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));
  Path join(Path a, Path b) => Path.combine(PathOperation.union, a, b);
  const arrow = <double>[
    0, 0.3, 0.6, 0.3, 0.6, 0, 1, 0.5, 0.6, 1, 0.6, 0.7, 0, 0.7,
  ];
  List<double> turned(double Function(double, double) x,
          double Function(double, double) y) =>
      [
        for (var i = 0; i < arrow.length; i += 2) ...[
          x(arrow[i], arrow[i + 1]),
          y(arrow[i], arrow[i + 1]),
        ],
      ];

  switch (type) {
    case 'line':
      return bar(mid);
    case 'dashed':
      final p = Path();
      for (var x = 0.0; x < w; x += t * 4) {
        p.addRect(Rect.fromLTWH(x, mid - t / 2, min(t * 2.5, w - x), t));
      }
      return p;
    case 'dotted':
      final p = Path();
      for (var x = t / 2; x < w; x += t * 2) {
        p.addOval(Rect.fromCircle(center: Offset(x, mid), radius: t / 2));
      }
      return p;
    case 'double_line':
      return bar(mid - t)..addPath(bar(mid + t), Offset.zero);
    case 'line_dots':
      return join(
          bar(mid),
          Path()
            ..addOval(
                Rect.fromCircle(center: Offset(t * 1.5, mid), radius: t * 1.5))
            ..addOval(Rect.fromCircle(
                center: Offset(w - t * 1.5, mid), radius: t * 1.5)));
    case 'line_squares':
      return join(
          bar(mid),
          Path()
            ..addRect(Rect.fromLTWH(0, mid - t * 1.5, t * 3, t * 3))
            ..addRect(Rect.fromLTWH(w - t * 3, mid - t * 1.5, t * 3, t * 3)));
    case 'line_arrow':
      return join(
          Path()..addRect(Rect.fromLTWH(t * 2, mid - t / 2, w - t * 2, t)),
          Path()
            ..moveTo(0, mid)
            ..lineTo(t * 4, mid - t * 2)
            ..lineTo(t * 4, mid + t * 2)
            ..close());
    case 'wave':
      final p = Path()..moveTo(0, mid - t / 2);
      for (var x = 0.0; x <= w; x += 4) {
        p.lineTo(x, mid + sin(x / w * pi * 6) * h * 0.25 - t / 2);
      }
      for (var x = w; x >= 0; x -= 4) {
        p.lineTo(x, mid + sin(x / w * pi * 6) * h * 0.25 + t / 2);
      }
      return p..close();
    case 'circle':
      return Path()..addOval(r);
    case 'rounded':
      return round(r, 28);
    case 'triangle':
      return _polygon(s, [0.5, 0, 1, 1, 0, 1]);
    case 'triangle_down':
      return _polygon(s, [0, 0, 1, 0, 0.5, 1]);
    case 'diamond':
      return _polygon(s, [0.5, 0, 1, 0.5, 0.5, 1, 0, 0.5]);
    case 'semicircle':
      return Path()
        ..addArc(Rect.fromLTWH(0, 0, w, h * 2), pi, pi)
        ..close();
    case 'ring':
      return Path()
        ..fillType = PathFillType.evenOdd
        ..addOval(r)
        ..addOval(r.deflate(s.shortestSide * 0.18));
    case 'pentagon':
      return _radial(s, 5);
    case 'hexagon':
      return _polygon(s, [0.25, 0, 0.75, 0, 1, 0.5, 0.75, 1, 0.25, 1, 0, 0.5]);
    case 'heptagon':
      return _radial(s, 7);
    case 'octagon':
      return _polygon(s,
          [0.3, 0, 0.7, 0, 1, 0.3, 1, 0.7, 0.7, 1, 0.3, 1, 0, 0.7, 0, 0.3]);
    case 'star4':
      return _radial(s, 4, 0.38);
    case 'star':
      return _radial(s, 5, 0.44);
    case 'star6':
      return _radial(s, 6, 0.55);
    case 'star8':
      return _radial(s, 8, 0.65);
    case 'burst':
      return _radial(s, 16, 0.72);
    case 'seal':
      return _radial(s, 24, 0.88);
    case 'arrow':
      return _polygon(s, arrow);
    case 'arrow_left':
      return _polygon(s, turned((x, y) => 1 - x, (x, y) => y));
    case 'arrow_up':
      return _polygon(s, turned((x, y) => y, (x, y) => 1 - x));
    case 'arrow_down':
      return _polygon(s, turned((x, y) => y, (x, y) => x));
    case 'arrow_both':
      return _polygon(s, [
        0, 0.5, 0.3, 0, 0.3, 0.3, 0.7, 0.3, 0.7, 0, //
        1, 0.5, 0.7, 1, 0.7, 0.7, 0.3, 0.7, 0.3, 1,
      ]);
    case 'chevron':
      return _polygon(
          s, [0, 0, 0.6, 0, 1, 0.5, 0.6, 1, 0, 1, 0.4, 0.5]);
    case 'pill':
      return round(r, h / 2);
    case 'parallelogram':
      return _polygon(s, [0.2, 0, 1, 0, 0.8, 1, 0, 1]);
    case 'trapezoid':
      return _polygon(s, [0.2, 0, 0.8, 0, 1, 1, 0, 1]);
    case 'hex_flat':
      return _polygon(
          s, [0.15, 0, 0.85, 0, 1, 0.5, 0.85, 1, 0.15, 1, 0, 0.5]);
    case 'document':
      return Path()
        ..lineTo(w, 0)
        ..lineTo(w, h * 0.85)
        ..cubicTo(w * 0.7, h * 0.65, w * 0.4, h * 1.15, 0, h * 0.9)
        ..close();
    case 'bubble':
      return join(Path()..addRect(Rect.fromLTWH(0, 0, w, h * 0.75)),
          _polygon(s, [0.2, 0.7, 0.45, 0.7, 0.2, 1]));
    case 'bubble_round':
      return join(round(Rect.fromLTWH(0, 0, w, h * 0.75), h * 0.2),
          _polygon(s, [0.2, 0.7, 0.45, 0.7, 0.2, 1]));
    case 'bubble_oval':
      return join(oval(0.5, 0.4, 0.5, 0.4),
          _polygon(s, [0.2, 0.65, 0.45, 0.75, 0.15, 1]));
    case 'cloud':
      var p = round(Rect.fromLTWH(0, h * 0.45, w, h * 0.45), h * 0.22);
      p = join(p, oval(0.32, 0.48, 0.2, 0.3));
      return join(p, oval(0.62, 0.4, 0.24, 0.36));
    case 'ribbon':
      return _polygon(s, [0, 0, 1, 0, 0.88, 0.5, 1, 1, 0, 1, 0.12, 0.5]);
    case 'bookmark':
      return _polygon(s, [0, 0, 1, 0, 1, 1, 0.5, 0.78, 0, 1]);
    case 'pennant':
      return _polygon(s, [0, 0, 1, 0, 1, 0.75, 0.5, 1, 0, 0.75]);
    case 'tag':
      return _polygon(s, [0, 0, 0.75, 0, 1, 0.5, 0.75, 1, 0, 1]);
    case 'heart':
      return Path()
        ..moveTo(w / 2, h)
        ..cubicTo(-w * 0.35, h * 0.45, w * 0.15, -h * 0.25, w / 2, h * 0.25)
        ..cubicTo(w * 0.85, -h * 0.25, w * 1.35, h * 0.45, w / 2, h)
        ..close();
    case 'drop':
      return Path()
        ..moveTo(w / 2, 0)
        ..cubicTo(w * 0.7, h * 0.3, w, h * 0.45, w, h * 0.67)
        ..cubicTo(w, h * 1.11, 0, h * 1.11, 0, h * 0.67)
        ..cubicTo(0, h * 0.45, w * 0.3, h * 0.3, w / 2, 0)
        ..close();
    case 'gear':
      final p = Path();
      for (var i = 0; i < 40; i++) {
        final radius = (i % 4 < 2) ? 0.5 : 0.39;
        final a = i * pi / 20;
        final x = w / 2 + radius * cos(a) * w;
        final y = h / 2 + radius * sin(a) * h;
        i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
      }
      return p
        ..close()
        ..fillType = PathFillType.evenOdd
        ..addOval(Rect.fromCenter(
            center: r.center, width: w * 0.35, height: h * 0.35));
    case 'flower':
      var p = oval(0.5, 0.5, 0.2, 0.2);
      for (var i = 0; i < 6; i++) {
        final a = i * pi / 3;
        p = join(p, oval(0.5 + 0.3 * cos(a), 0.5 + 0.3 * sin(a), 0.2, 0.2));
      }
      return p;
    case 'plus':
      return _polygon(s, [
        0.35, 0, 0.65, 0, 0.65, 0.35, 1, 0.35, 1, 0.65, 0.65, 0.65, //
        0.65, 1, 0.35, 1, 0.35, 0.65, 0, 0.65, 0, 0.35, 0.35, 0.35,
      ]);
    case 'cross':
      return _polygon(s, [
        0.2, 0, 0.5, 0.3, 0.8, 0, 1, 0.2, 0.7, 0.5, 1, 0.8, //
        0.8, 1, 0.5, 0.7, 0.2, 1, 0, 0.8, 0.3, 0.5, 0, 0.2,
      ]);
    case 'asterisk':
      return _radial(s, 8, 0.2);
    case 'moon':
      return Path.combine(PathOperation.difference, Path()..addOval(r),
          Path()..addOval(r.shift(Offset(w * 0.35, -h * 0.1))));
    case 'zigzag':
      final p = Path()..moveTo(0, mid);
      final step = max(t * 3, 6.0);
      var up = true;
      for (var x = step; x < w; x += step) {
        p.lineTo(x, mid + (up ? -step / 2 : step / 2));
        up = !up;
      }
      p.lineTo(w, mid);
      p.lineTo(w, mid + t);
      for (var x = w - step; x > 0; x -= step) {
        up = !up;
        p.lineTo(x, mid + (up ? -step / 2 : step / 2) + t);
      }
      return p
        ..lineTo(0, mid + t)
        ..close();
    case 'dash_dot':
      final p = Path();
      for (var x = 0.0; x < w; x += t * 7) {
        p.addRect(Rect.fromLTWH(x, mid - t / 2, min(t * 4, w - x), t));
        if (x + t * 5.5 < w) {
          p.addOval(Rect.fromCircle(
              center: Offset(x + t * 5.5, mid), radius: t / 2));
        }
      }
      return p;
    case 'thick_thin':
      return bar(mid - t, t * 2)..addPath(bar(mid + t * 1.5, t / 2), Offset.zero);
    case 'triple_line':
      return bar(mid - t * 1.8)
        ..addPath(bar(mid), Offset.zero)
        ..addPath(bar(mid + t * 1.8), Offset.zero);
    case 'line_diamond':
      return join(
          bar(mid),
          Path()
            ..moveTo(w / 2, mid - t * 3)
            ..lineTo(w / 2 + t * 3, mid)
            ..lineTo(w / 2, mid + t * 3)
            ..lineTo(w / 2 - t * 3, mid)
            ..close());
    case 'line_star':
      return join(
          bar(mid),
          _radial(Size(t * 8, t * 8), 5, 0.44)
              .shift(Offset(w / 2 - t * 4, mid - t * 4)));
    case 'scallop':
      final p = Path();
      final step = max(t * 5, 10.0);
      for (var x = 0.0; x + step <= w + 0.5; x += step) {
        p.addArc(Rect.fromLTWH(x, mid - step / 2, step, step), 0, pi);
        p.arcTo(Rect.fromLTWH(x + t, mid - step / 2 + t, step - t * 2,
            step - t * 2), pi, -pi, false);
        p.close();
      }
      return p;
    case 'right_triangle':
      return _polygon(s, [0, 0, 1, 1, 0, 1]);
    case 'arch':
      return Path()
        ..moveTo(0, h)
        ..lineTo(0, h * 0.4)
        ..cubicTo(0, -h * 0.13, w, -h * 0.13, w, h * 0.4)
        ..lineTo(w, h)
        ..close();
    case 'quarter':
      return Path()
        ..moveTo(0, h)
        ..lineTo(0, 0)
        ..cubicTo(w * 0.55, 0, w, h * 0.45, w, h)
        ..close();
    case 'square_ring':
      return Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(r)
        ..addRect(r.deflate(s.shortestSide * 0.14));
    case 'cut_corners':
      return _polygon(s, [
        0.15, 0, 0.85, 0, 1, 0.15, 1, 0.85, //
        0.85, 1, 0.15, 1, 0, 0.85, 0, 0.15,
      ]);
    case 'l_shape':
      return _polygon(s, [0, 0, 0.35, 0, 0.35, 0.65, 1, 0.65, 1, 1, 0, 1]);
    case 'oval_half':
      return Path()
        ..addArc(Rect.fromLTWH(-w, 0, w * 2, h), -pi / 2, pi)
        ..close();
    case 'nonagon':
      return _radial(s, 9);
    case 'decagon':
      return _radial(s, 10);
    case 'dodecagon':
      return _radial(s, 12);
    case 'star10':
      return _radial(s, 10, 0.66);
    case 'star12':
      return _radial(s, 12, 0.7);
    case 'star_thin':
      return _radial(s, 5, 0.25);
    case 'sparkle':
      return Path()
        ..moveTo(w / 2, 0)
        ..quadraticBezierTo(w * 0.56, h * 0.44, w, h / 2)
        ..quadraticBezierTo(w * 0.56, h * 0.56, w / 2, h)
        ..quadraticBezierTo(w * 0.44, h * 0.56, 0, h / 2)
        ..quadraticBezierTo(w * 0.44, h * 0.44, w / 2, 0)
        ..close();
    case 'burst24':
      return _radial(s, 32, 0.82);
    case 'burst10':
      return _radial(s, 10, 0.5);
    case 'arrow_notched':
      return _polygon(s, [
        0, 0.3, 0.6, 0.3, 0.6, 0, 1, 0.5, 0.6, 1, 0.6, 0.7, 0, 0.7, 0.15, 0.5,
      ]);
    case 'arrow_pentagon':
      return _polygon(s, [0, 0, 0.7, 0, 1, 0.5, 0.7, 1, 0, 1]);
    case 'chevrons':
    case 'chevrons3':
      final n = type == 'chevrons' ? 2 : 3;
      final p = Path();
      for (var i = 0; i < n; i++) {
        final x = i / n;
        final d = 1 / n;
        p.addPath(
            _polygon(s, [
              x, 0, x + d * 0.45, 0, x + d, 0.5, x + d * 0.45, 1, //
              x, 1, x + d * 0.55, 0.5,
            ]),
            Offset.zero);
      }
      return p;
    case 'arrow_bent':
      return _polygon(s, [
        0, 1, 0, 0.2, 0.62, 0.2, 0.62, 0, 1, 0.34, 0.62, 0.68, //
        0.62, 0.48, 0.28, 0.48, 0.28, 1,
      ]);
    case 'arrow_thin':
      return _polygon(s, [
        0, 0.44, 0.72, 0.44, 0.72, 0.2, 1, 0.5, 0.72, 0.8, 0.72, 0.56, 0, 0.56,
      ]);
    case 'cylinder':
      return join(
          join(Path()..addRect(Rect.fromLTWH(0, h * 0.15, w, h * 0.7)),
              oval(0.5, 0.15, 0.5, 0.15)),
          oval(0.5, 0.85, 0.5, 0.15));
    case 'delay':
      return Path()
        ..lineTo(w * 0.5, 0)
        ..cubicTo(w * 1.16, 0, w * 1.16, h, w * 0.5, h)
        ..lineTo(0, h)
        ..close();
    case 'manual_input':
      return _polygon(s, [0, 0.3, 1, 0, 1, 1, 0, 1]);
    case 'off_page':
      return _polygon(s, [0, 0, 1, 0, 1, 0.65, 0.5, 1, 0, 0.65]);
    case 'bubble_left':
      return join(round(Rect.fromLTWH(w * 0.14, 0, w * 0.86, h), h * 0.16),
          _polygon(s, [0, 0.55, 0.16, 0.4, 0.16, 0.7]));
    case 'bubble_thought':
      return oval(0.54, 0.38, 0.46, 0.38)
        ..addPath(oval(0.22, 0.82, 0.09, 0.08), Offset.zero)
        ..addPath(oval(0.08, 0.95, 0.05, 0.045), Offset.zero);
    case 'bubble_burst':
      return join(_radial(Size(w, h * 0.88), 14, 0.76),
          _polygon(s, [0.25, 0.7, 0.45, 0.75, 0.1, 1]));
    case 'ribbon_left':
      return _polygon(s, [0, 0, 1, 0, 1, 1, 0, 1, 0.15, 0.5]);
    case 'ribbon_ends':
      return _polygon(s, [
        0, 0.25, 0.14, 0.25, 0.14, 0, 0.86, 0, 0.86, 0.25, 1, 0.25, 0.92, //
        0.62, 1, 1, 0.72, 1, 0.72, 0.75, 0.28, 0.75, 0.28, 1, 0, 1, 0.08, 0.62,
      ]);
    case 'banner_wave':
      return Path()
        ..moveTo(0, h * 0.2)
        ..cubicTo(w * 0.3, -h * 0.1, w * 0.65, h * 0.4, w, h * 0.1)
        ..lineTo(w, h * 0.8)
        ..cubicTo(w * 0.65, h * 1.1, w * 0.3, h * 0.6, 0, h * 0.9)
        ..close();
    case 'ticket':
      return Path.combine(
          PathOperation.difference,
          Path()..addRect(r),
          Path()
            ..addOval(Rect.fromCircle(center: Offset(0, mid), radius: h * 0.18))
            ..addOval(
                Rect.fromCircle(center: Offset(w, mid), radius: h * 0.18)));
    case 'scroll':
      return join(
          join(Path()..addRect(Rect.fromLTWH(w * 0.08, h * 0.12, w * 0.84,
                  h * 0.76)),
              round(Rect.fromLTWH(0, 0, w * 0.92, h * 0.2), h * 0.1)),
          round(Rect.fromLTWH(w * 0.08, h * 0.8, w * 0.92, h * 0.2), h * 0.1));
    case 'price_round':
      return Path.combine(PathOperation.difference, _radial(s, 30, 0.9),
          oval(0.5, 0.14, 0.05, 0.05));
    case 'corner_band':
      return _polygon(s, [0, 0, 0.4, 0, 1, 0.6, 1, 1]);
    case 'lightning':
      return _polygon(
          s, [0.55, 0, 0.1, 0.58, 0.45, 0.58, 0.35, 1, 0.9, 0.38, 0.55, 0.38, 0.75, 0]);
    case 'shield':
      return Path()
        ..moveTo(w / 2, 0)
        ..lineTo(w, h * 0.15)
        ..cubicTo(w, h * 0.65, w * 0.8, h * 0.85, w / 2, h)
        ..cubicTo(w * 0.2, h * 0.85, 0, h * 0.65, 0, h * 0.15)
        ..close();
    case 'crown':
      return _polygon(s,
          [0, 0.2, 0.27, 0.55, 0.5, 0, 0.73, 0.55, 1, 0.2, 0.86, 1, 0.14, 1]);
    case 'pin':
      return Path.combine(
          PathOperation.difference,
          Path()
            ..moveTo(w / 2, h)
            ..cubicTo(w * 0.1, h * 0.55, 0, h * 0.5, 0, h * 0.34)
            ..cubicTo(0, -h * 0.11, w, -h * 0.11, w, h * 0.34)
            ..cubicTo(w, h * 0.5, w * 0.9, h * 0.55, w / 2, h)
            ..close(),
          oval(0.5, 0.33, 0.18, 0.13));
    case 'check':
      return _polygon(
          s, [0, 0.55, 0.17, 0.38, 0.38, 0.6, 0.83, 0.12, 1, 0.3, 0.38, 0.92]);
    case 'play':
      return Path.combine(PathOperation.difference, Path()..addOval(r),
          _polygon(s, [0.36, 0.26, 0.76, 0.5, 0.36, 0.74]));
    case 'leaf':
      return Path()
        ..moveTo(0, h)
        ..quadraticBezierTo(0, 0, w, 0)
        ..quadraticBezierTo(w, h, 0, h)
        ..close();
    case 'sun':
      return join(_radial(s, 14, 0.66), oval(0.5, 0.5, 0.36, 0.36));
    case 'house':
      return _polygon(s, [
        0.5, 0, 1, 0.45, 0.86, 0.45, 0.86, 1, 0.6, 1, 0.6, 0.65, //
        0.4, 0.65, 0.4, 1, 0.14, 1, 0.14, 0.45, 0, 0.45,
      ]);
    case 'envelope':
      return _polygon(s, [0, 0.18, 0.5, 0.6, 1, 0.18, 1, 1, 0, 1])
        ..addPath(_polygon(s, [0, 0, 1, 0, 0.5, 0.45]), Offset.zero);
    case 'megaphone':
      return join(
          _polygon(s, [0, 0.35, 0.3, 0.35, 1, 0, 1, 0.8, 0.3, 0.6, 0, 0.6]),
          _polygon(s, [0.14, 0.55, 0.34, 0.55, 0.42, 1, 0.24, 1]));
    case 'trophy':
      return join(
          join(
              Path()
                ..moveTo(w * 0.2, 0)
                ..lineTo(w * 0.8, 0)
                ..cubicTo(w * 0.8, h * 0.72, w * 0.2, h * 0.72, w * 0.2, 0)
                ..close(),
              _polygon(s, [0.44, 0.45, 0.56, 0.45, 0.6, 0.85, 0.4, 0.85])),
          _polygon(s, [0.26, 0.84, 0.74, 0.84, 0.74, 1, 0.26, 1]));
    default:
      return Path()..addRect(r);
  }
}

bool isLineShape(String type) => shapeGroups['الخطوط']!.containsKey(type);

Future<String?> pickShape(BuildContext context) {
  var query = '';
  var section = 'الكل';
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        final columns = max(4, (MediaQuery.of(ctx).size.width / 84).floor());
        final slivers = <Widget>[];
        for (final group in shapeGroups.entries) {
          if (section != 'الكل' && section != group.key) continue;
          final items = [
            for (final e in group.value.entries)
              if (group.key.contains(query) || e.value.contains(query)) e,
          ];
          if (items.isEmpty) continue;
          slivers.add(SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Text('${group.key} (${items.length})',
                  style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 15)),
            ),
          ));
          slivers.add(SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            sliver: SliverGrid.count(
              crossAxisCount: columns,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                for (final e in items)
                  InkWell(
                    onTap: () => Navigator.pop(ctx, e.key),
                    child: Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F2F7),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFD9DCE8)),
                      ),
                      child: Column(
                        children: [
                          Expanded(
                            child: Center(
                              child: AspectRatio(
                                aspectRatio: 1,
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: CustomPaint(
                                    painter: ShapePainter(e.key,
                                        const Color(0xFF232A4D), true, 3),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Text(e.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.black87, fontSize: 9)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ));
        }
        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.75,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
                  child: TextField(
                    style: const TextStyle(color: Colors.black),
                    onChanged: (v) => setSheet(() => query = v.trim()),
                    decoration: const InputDecoration(
                      isDense: true,
                      prefixIcon: Icon(Icons.search, color: Colors.black54),
                      hintText: 'البحث عن أشكال',
                      hintStyle: TextStyle(color: Colors.black45),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    children: [
                      for (final name in ['الكل', ...shapeGroups.keys])
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: InkWell(
                            onTap: () => setSheet(() => section = name),
                            child: Container(
                              alignment: Alignment.center,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: section == name
                                    ? const Color(0xFF1E6BFF)
                                    : const Color(0xFFE8EAF2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(name,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: section == name
                                          ? Colors.white
                                          : Colors.black87)),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(child: CustomScrollView(slivers: slivers)),
              ],
            ),
          ),
        );
      },
    ),
  );
}

const _frameNames = <String, String>{
  'rect': 'مستطيل',
  'rounded': 'دائري الحواف',
  'circle': 'دائري',
  'double': 'مزدوج',
  'gold': 'ذهبي',
  'wood': 'خشبي',
  'ornament': 'زخرفي',
  'dashed': 'متقطع',
  'polaroid': 'بولارويد',
  'triple': 'ثلاثي',
  'thin': 'رفيع',
  'thick': 'عريض',
  'double_thin': 'مزدوج رفيع',
  'inset': 'داخلي',
  'corners': 'زوايا',
  'corner_round': 'زوايا دائرية',
  'scallop_frame': 'مقوس',
  'dotted_frame': 'منقط',
  'dash_dot_frame': 'شرطة ونقطة',
  'film': 'شريط سينما',
  'stamp': 'طابع بريد',
  'news': 'إعلان صحفي',
  'shadow_box': 'بظل',
  'silver': 'فضي',
  'copper': 'نحاسي',
  'sudan': 'ألوان العلم',
  'zigzag_frame': 'متعرج',
  'wave_frame': 'متموج',
  'tab': 'بشريط عنوان',
  'notch': 'زوايا مقعرة',
  'stars': 'نجوم',
  'mourning': 'نعي',
};

Future<String?> pickFrame(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => SizedBox(
      height: MediaQuery.of(ctx).size.height * 0.6,
      child: GridView.count(
        crossAxisCount: max(4, (MediaQuery.of(ctx).size.width / 90).floor()),
        childAspectRatio: 0.82,
        padding: const EdgeInsets.all(10),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: [
          for (final e in _frameNames.entries)
            InkWell(
              onTap: () => Navigator.pop(ctx, e.key),
              child: Column(
                children: [
                  Expanded(
                    child: FittedBox(
                      child: Container(
                        width: 200,
                        height: 200,
                        color: const Color(0xFFF1F2F7),
                        padding: const EdgeInsets.all(8),
                        child: CustomPaint(
                          painter: FramePainter(
                              e.key, const Color(0xFF232A4D), 16),
                        ),
                      ),
                    ),
                  ),
                  Text(e.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10)),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

// مربعات توضح أن الخلفية شفافة
class CheckerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final grey = Paint()..color = const Color(0xFFCCCCCC);
    const cell = 20.0;
    for (var y = 0; y * cell < size.height; y++) {
      for (var x = y % 2; x * cell < size.width; x += 2) {
        canvas.drawRect(
          Rect.fromLTWH(x * cell, y * cell, cell, cell)
              .intersect(Offset.zero & size),
          grey,
        );
      }
    }
  }

  @override
  bool shouldRepaint(CheckerPainter old) => false;
}

class ShapePainter extends CustomPainter {
  ShapePainter(this.type, this.color, this.filled, this.thickness);
  final String type;
  final Color color;
  final bool filled;
  final double thickness;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      shapePath(type, size, thickness),
      Paint()
        ..color = color
        ..style = filled || isLineShape(type)
            ? PaintingStyle.fill
            : PaintingStyle.stroke
        ..strokeWidth = thickness,
    );
  }

  @override
  bool shouldRepaint(ShapePainter old) => true;
}

class FramePainter extends CustomPainter {
  FramePainter(this.type, this.color, this.thickness);
  final String type;
  final Color color;
  final double thickness;
  Size _size = Size.zero;

  Paint _stroke(Color c, double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..color = c;

  @override
  void paint(Canvas canvas, Size size) {
    _size = size;
    final full = Offset.zero & size;
    final t = thickness;
    final r = full.deflate(t / 2);
    final paint = _stroke(color, t);

    switch (type) {
      case 'circle':
        canvas.drawOval(r, paint);
      case 'rounded':
        canvas.drawRRect(
            RRect.fromRectAndRadius(r, const Radius.circular(32)), paint);
      case 'double':
        canvas.drawRect(r, paint);
        canvas.drawRect(r.deflate(t * 1.3), _stroke(color, t / 3));
      case 'gold':
        paint.shader = const LinearGradient(colors: [
          Color(0xFF8A6E2F),
          Color(0xFFFCF6BA),
          Color(0xFFBF953F),
          Color(0xFFFBF5B7),
          Color(0xFF8A6E2F),
        ]).createShader(r);
        canvas.drawRect(r, paint);
        paint.strokeWidth = t / 3;
        canvas.drawRect(r.deflate(t * 1.3), paint);
      case 'wood':
        canvas.drawRect(r, _stroke(const Color(0xFF6D4C2F), t));
        for (var i = 1; i < 4; i++) {
          canvas.drawRect(full.deflate(t * i / 4),
              _stroke(const Color(0xFF4E342E), t / 12));
        }
        canvas.drawRect(
            full.deflate(t), _stroke(const Color(0xFFD7B98E), t / 6));
      case 'ornament':
        canvas.drawRect(r.deflate(t / 2), _stroke(color, t / 4));
        final dot = Paint()..color = color;
        for (final c in [
          full.topLeft,
          full.topRight,
          full.bottomLeft,
          full.bottomRight,
        ]) {
          final dx = c.dx == 0 ? 1.0 : -1.0;
          final dy = c.dy == 0 ? 1.0 : -1.0;
          final corner = c + Offset(dx * t, dy * t);
          canvas.drawCircle(corner, t * 0.8, dot);
          canvas.drawCircle(corner + Offset(dx * t * 1.6, 0), t * 0.4, dot);
          canvas.drawCircle(corner + Offset(0, dy * t * 1.6), t * 0.4, dot);
        }
      case 'dashed':
        for (final m in (Path()..addRect(r)).computeMetrics()) {
          for (var d = 0.0; d < m.length; d += t * 3) {
            canvas.drawPath(m.extractPath(d, d + t * 1.8), paint);
          }
        }
      case 'polaroid':
        final hole = Rect.fromLTRB(t, t, size.width - t, size.height - t * 3.5);
        canvas.drawPath(
          Path.combine(PathOperation.difference, Path()..addRect(full),
              Path()..addRect(hole)),
          Paint()..color = Colors.white,
        );
      case 'triple':
        for (var i = 0; i < 3; i++) {
          canvas.drawRect(
              full.deflate(t / 6 + i * t * 0.7), _stroke(color, t / 3));
        }
      case 'thin':
        canvas.drawRect(full.deflate(t / 8), _stroke(color, t / 4));
      case 'thick':
        canvas.drawRect(full.deflate(t), _stroke(color, t * 2));
      case 'double_thin':
        canvas.drawRect(full.deflate(t / 8), _stroke(color, t / 4));
        canvas.drawRect(full.deflate(t), _stroke(color, t / 4));
      case 'inset':
        canvas.drawRect(full.deflate(t * 1.5), _stroke(color, t / 3));
      case 'corners':
      case 'corner_round':
        final len = size.shortestSide * 0.22;
        final pen = _stroke(color, t);
        if (type == 'corner_round') pen.strokeCap = StrokeCap.round;
        for (final (c, dx, dy) in [
          (r.topLeft, 1.0, 1.0),
          (r.topRight, -1.0, 1.0),
          (r.bottomLeft, 1.0, -1.0),
          (r.bottomRight, -1.0, -1.0),
        ]) {
          final p = Path()..moveTo(c.dx, c.dy + dy * len);
          if (type == 'corner_round') {
            p.quadraticBezierTo(c.dx, c.dy, c.dx + dx * len, c.dy);
          } else {
            p
              ..lineTo(c.dx, c.dy)
              ..lineTo(c.dx + dx * len, c.dy);
          }
          canvas.drawPath(p, pen);
        }
      case 'scallop_frame':
      case 'stamp':
        final dot = Paint()..color = color;
        final step = t * (type == 'stamp' ? 2.0 : 1.5);
        final radius = t * (type == 'stamp' ? 0.6 : 0.8);
        for (var x = t; x <= size.width - t; x += step) {
          canvas.drawCircle(Offset(x, t), radius, dot);
          canvas.drawCircle(Offset(x, size.height - t), radius, dot);
        }
        for (var y = t; y <= size.height - t; y += step) {
          canvas.drawCircle(Offset(t, y), radius, dot);
          canvas.drawCircle(Offset(size.width - t, y), radius, dot);
        }
        if (type == 'stamp') {
          canvas.drawRect(full.deflate(t * 2.2), _stroke(color, t / 4));
        }
      case 'dotted_frame':
      case 'dash_dot_frame':
        final round = _stroke(color, t * 0.6)..strokeCap = StrokeCap.round;
        for (final m in (Path()..addRect(r)).computeMetrics()) {
          var d = 0.0;
          while (d < m.length) {
            if (type == 'dash_dot_frame') {
              canvas.drawPath(m.extractPath(d, d + t * 1.6), round);
              d += t * 2.6;
            }
            canvas.drawPath(m.extractPath(d, d + 0.1), round);
            d += t * 1.3;
          }
        }
      case 'film':
        final band = _stroke(color, t * 2);
        canvas.drawRect(full.deflate(t), band);
        final hole = Paint()..color = Colors.white;
        for (var x = t * 2.5; x < size.width - t * 3; x += t * 2) {
          for (final y in [t * 0.5, size.height - t * 1.5]) {
            canvas.drawRect(Rect.fromLTWH(x, y, t, t), hole);
          }
        }
      case 'news':
        final fill = Paint()..color = color;
        canvas.drawRect(Rect.fromLTWH(0, 0, size.width, t), fill);
        canvas.drawRect(
            Rect.fromLTWH(0, size.height - t, size.width, t), fill);
        canvas.drawRect(full.deflate(t * 1.6), _stroke(color, t / 5));
      case 'shadow_box':
        canvas.drawRect(
            Rect.fromLTRB(t, size.height - t, size.width, size.height),
            Paint()..color = color.withOpacity(0.45));
        canvas.drawRect(
            Rect.fromLTRB(size.width - t, t, size.width, size.height - t),
            Paint()..color = color.withOpacity(0.45));
        canvas.drawRect(
            Rect.fromLTRB(0, 0, size.width - t, size.height - t)
                .deflate(t / 6),
            _stroke(color, t / 3));
      case 'silver':
      case 'copper':
        final tones = type == 'silver'
            ? const [0xFF707070, 0xFFF5F5F5, 0xFF9E9E9E]
            : const [0xFF7B3F00, 0xFFF3C19B, 0xFFB87333];
        paint.shader = LinearGradient(colors: [
          for (final c in [...tones, ...tones.reversed]) Color(c),
        ]).createShader(r);
        canvas.drawRect(r, paint);
      case 'sudan':
        const flag = [0xFFD21034, 0xFFFFFFFF, 0xFF000000, 0xFF007229];
        for (var i = 0; i < flag.length; i++) {
          canvas.drawRect(full.deflate(t / 4 + i * t / 2),
              _stroke(Color(flag[i]), t / 2));
        }
      case 'zigzag_frame':
      case 'wave_frame':
        final step = t * 1.5;
        for (final m in (Path()..addRect(full.deflate(t))).computeMetrics()) {
          final p = Path();
          var i = 0;
          for (var d = 0.0; d <= m.length; d += step, i++) {
            final tan = m.getTangentForOffset(d)!;
            final normal = Offset(-tan.vector.dy, tan.vector.dx);
            final point =
                tan.position + normal * (i.isEven ? t * 0.6 : -t * 0.6);
            if (i == 0) {
              p.moveTo(point.dx, point.dy);
            } else if (type == 'zigzag_frame') {
              p.lineTo(point.dx, point.dy);
            } else {
              final before = m.getTangentForOffset(d - step / 2)!.position;
              p.quadraticBezierTo(before.dx, before.dy, point.dx, point.dy);
            }
          }
          canvas.drawPath(p..close(), _stroke(color, t / 3));
        }
      case 'tab':
        canvas.drawRect(r, _stroke(color, t / 2));
        canvas.drawRect(
            Rect.fromLTWH(
                size.width * 0.25, 0, size.width * 0.5, t * 2.4),
            Paint()..color = color);
      case 'notch':
        final n = t * 2;
        final q = full.deflate(t / 4);
        canvas.drawPath(
          Path()
            ..moveTo(q.left + n, q.top)
            ..lineTo(q.right - n, q.top)
            ..quadraticBezierTo(q.right - n, q.top + n, q.right, q.top + n)
            ..lineTo(q.right, q.bottom - n)
            ..quadraticBezierTo(
                q.right - n, q.bottom - n, q.right - n, q.bottom)
            ..lineTo(q.left + n, q.bottom)
            ..quadraticBezierTo(q.left + n, q.bottom - n, q.left, q.bottom - n)
            ..lineTo(q.left, q.top + n)
            ..quadraticBezierTo(q.left + n, q.top + n, q.left + n, q.top)
            ..close(),
          _stroke(color, t / 2),
        );
      case 'stars':
        final fill = Paint()..color = color;
        final star = _radial(Size(t * 1.6, t * 1.6), 5, 0.44);
        for (var x = 0.0; x <= size.width - t * 1.6; x += t * 2.4) {
          canvas.drawPath(star.shift(Offset(x, 0)), fill);
          canvas.drawPath(star.shift(Offset(x, size.height - t * 1.6)), fill);
        }
        for (var y = t * 2.4; y <= size.height - t * 4; y += t * 2.4) {
          canvas.drawPath(star.shift(Offset(0, y)), fill);
          canvas.drawPath(star.shift(Offset(size.width - t * 1.6, y)), fill);
        }
      case 'mourning':
        canvas.drawRect(r, _stroke(Colors.black, t));
        canvas.drawPath(
          Path()
            ..moveTo(size.width - t * 4, 0)
            ..lineTo(size.width - t * 2, 0)
            ..lineTo(size.width, t * 2)
            ..lineTo(size.width, t * 4)
            ..close(),
          Paint()..color = Colors.black,
        );
      default:
        canvas.drawRect(r, paint);
    }
  }

  // اللمس على الإطار فقط
  @override
  bool? hitTest(Offset position) {
    final edge = thickness * 2 + 12;
    if (type == 'circle') {
      final dx = (position.dx / _size.width - 0.5) * 2;
      final dy = (position.dy / _size.height - 0.5) * 2;
      return sqrt(dx * dx + dy * dy) > 1 - 2 * edge / _size.shortestSide;
    }
    return !(Offset.zero & _size).deflate(edge).contains(position);
  }

  @override
  bool shouldRepaint(FramePainter old) => true;
}
