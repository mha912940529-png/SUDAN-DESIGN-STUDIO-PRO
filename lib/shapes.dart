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
    'arrow_line': 'خط بسهمين',
    'bracket_line': 'خط بحدين',
    'dots_big': 'نقاط كبيرة',
    'slashes': 'خط مائل',
    'taper': 'خط انسيابي',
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
    'squircle': 'مربع ناعم',
    'blob1': 'بقعة ١',
    'blob2': 'بقعة ٢',
    'blob3': 'بقعة ٣',
    'capsule_v': 'كبسولة طولية',
    'leaf_corner': 'ركنان دائريان',
    'half_bottom': 'قبة مقلوبة',
  },
  'المضلعات': {
    'pentagon': 'خماسي',
    'hexagon': 'سداسي',
    'heptagon': 'سباعي',
    'octagon': 'ثماني',
    'nonagon': 'تساعي',
    'decagon': 'عشاري',
    'dodecagon': 'اثنا عشري',
    'hex_tall': 'سداسي طولي',
    'kite': 'طائرة ورقية',
    'gem': 'جوهرة',
    'house_poly': 'خماسي بيت',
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
    'star16': 'نجمة 16',
    'wavy_circle': 'دائرة مموجة',
    'petals': 'بتلات',
    'twinkle': 'لمعتان',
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
    'arrow_curve': 'سهم مقوس',
    'arrow_tail': 'سهم بذيل',
    'arrow_triangle': 'رأس سهم',
    'arrow_double_up': 'صعود مزدوج',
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
    'bubble_square': 'فقاعة مربعة',
    'bubble_right': 'فقاعة يمين',
    'bubble_quote': 'فقاعة اقتباس',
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
    'banner_slant': 'لافتة مائلة',
    'banner_fold': 'شريط مطوي',
    'banner_drop': 'راية متدلية',
    'banner_arch': 'لافتة مقوسة',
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
    'bell': 'جرس',
    'bag': 'كيس تسوق',
    'gift': 'هدية',
    'fire': 'لهب',
    'music': 'نغمة',
    'star_circle': 'وسام نجمة',
    'ribbon_award': 'وسام بشريط',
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
    case 'arrow_line':
      return join(
          Path()..addRect(Rect.fromLTWH(t * 3, mid - t / 2, w - t * 6, t)),
          _polygon(s, [0, 0.5, t * 4 / w, 0.5 - t * 2 / h, t * 4 / w, 0.5 + t * 2 / h])
            ..addPath(
                _polygon(s, [1, 0.5, 1 - t * 4 / w, 0.5 - t * 2 / h, 1 - t * 4 / w, 0.5 + t * 2 / h]),
                Offset.zero));
    case 'bracket_line':
      return bar(mid)
        ..addRect(Rect.fromLTWH(0, mid - t * 2.5, t, t * 5))
        ..addRect(Rect.fromLTWH(w - t, mid - t * 2.5, t, t * 5));
    case 'dots_big':
      final p = Path();
      for (var x = t; x < w; x += t * 3.4) {
        p.addOval(Rect.fromCircle(center: Offset(x, mid), radius: t));
      }
      return p;
    case 'slashes':
      final p = Path();
      for (var x = 0.0; x + t * 2 < w; x += t * 2.4) {
        p
          ..moveTo(x + t, mid - t * 1.5)
          ..lineTo(x + t * 2, mid - t * 1.5)
          ..lineTo(x + t, mid + t * 1.5)
          ..lineTo(x, mid + t * 1.5)
          ..close();
      }
      return p;
    case 'taper':
      return Path()
        ..moveTo(0, mid)
        ..quadraticBezierTo(w / 2, mid - t * 2, w, mid)
        ..quadraticBezierTo(w / 2, mid + t * 2, 0, mid)
        ..close();
    case 'squircle':
      return Path()
        ..moveTo(w / 2, 0)
        ..cubicTo(w * 0.93, 0, w, h * 0.07, w, mid)
        ..cubicTo(w, h * 0.93, w * 0.93, h, w / 2, h)
        ..cubicTo(w * 0.07, h, 0, h * 0.93, 0, mid)
        ..cubicTo(0, h * 0.07, w * 0.07, 0, w / 2, 0)
        ..close();
    case 'blob1':
    case 'blob2':
    case 'blob3':
      final seed = int.parse(type.substring(4));
      final points = [
        for (var i = 0; i < 8; i++)
          Offset.fromDirection(
                  i * pi / 4, 0.36 + 0.14 * ((i * (seed * 2 + 1) + seed) % 4) / 3)
              .scale(w, h) +
              Offset(w / 2, h / 2)
      ];
      Offset half(int i) => (points[i % 8] + points[(i + 1) % 8]) / 2;
      final p = Path()..moveTo(half(0).dx, half(0).dy);
      for (var i = 1; i <= 8; i++) {
        p.quadraticBezierTo(
            points[i % 8].dx, points[i % 8].dy, half(i).dx, half(i).dy);
      }
      return p..close();
    case 'capsule_v':
      return round(Rect.fromLTWH(w * 0.22, 0, w * 0.56, h), w * 0.28);
    case 'leaf_corner':
      return Path()
        ..addRRect(RRect.fromRectAndCorners(r,
            topLeft: Radius.circular(w * 0.45),
            bottomRight: Radius.circular(w * 0.45)));
    case 'half_bottom':
      return Path()
        ..moveTo(0, 0)
        ..lineTo(w, 0)
        ..cubicTo(w, h * 1.33, 0, h * 1.33, 0, 0)
        ..close();
    case 'hex_tall':
      return _polygon(s, [0.5, 0, 1, 0.22, 1, 0.78, 0.5, 1, 0, 0.78, 0, 0.22]);
    case 'kite':
      return _polygon(s, [0.5, 0, 1, 0.36, 0.5, 1, 0, 0.36]);
    case 'gem':
      return _polygon(s, [0.22, 0.08, 0.78, 0.08, 1, 0.36, 0.5, 0.96, 0, 0.36]);
    case 'house_poly':
      return _polygon(s, [0.5, 0, 1, 0.38, 1, 1, 0, 1, 0, 0.38]);
    case 'star16':
      return _radial(s, 16, 0.72);
    case 'wavy_circle':
      final p = Path();
      for (var i = 0; i <= 120; i++) {
        final a = i * pi / 60;
        final k = 0.46 + 0.04 * cos(a * 12);
        final x = w / 2 + cos(a) * k * w, y = h / 2 + sin(a) * k * h;
        i == 0 ? p.moveTo(x, y) : p.lineTo(x, y);
      }
      return p..close();
    case 'petals':
      var p = Path();
      for (var i = 0; i < 6; i++) {
        final a = i * pi / 3;
        p = join(p, oval(0.5 + cos(a) * 0.27, 0.5 + sin(a) * 0.27, 0.23, 0.23));
      }
      return join(p, oval(0.5, 0.5, 0.2, 0.2));
    case 'twinkle':
      Path spark(double x, double y, double k) => Path()
        ..moveTo(x * w, (y - k) * h)
        ..quadraticBezierTo(x * w, y * h, (x + k) * w, y * h)
        ..quadraticBezierTo(x * w, y * h, x * w, (y + k) * h)
        ..quadraticBezierTo(x * w, y * h, (x - k) * w, y * h)
        ..quadraticBezierTo(x * w, y * h, x * w, (y - k) * h)
        ..close();
      return spark(0.38, 0.6, 0.38)..addPath(spark(0.76, 0.24, 0.23), Offset.zero);
    case 'arrow_curve':
      return Path()
        ..moveTo(0, h)
        ..quadraticBezierTo(0, h * 0.2, w * 0.66, h * 0.2)
        ..lineTo(w * 0.66, 0)
        ..lineTo(w, h * 0.32)
        ..lineTo(w * 0.66, h * 0.64)
        ..lineTo(w * 0.66, h * 0.44)
        ..quadraticBezierTo(w * 0.3, h * 0.44, 0, h)
        ..close();
    case 'arrow_tail':
      return _polygon(s, [
        0, 0.2, 0.16, 0.36, 0.62, 0.36, 0.62, 0.06, 1, 0.5, 0.62, 0.94, //
        0.62, 0.64, 0.16, 0.64, 0, 0.8, 0.1, 0.5,
      ]);
    case 'arrow_triangle':
      return _polygon(s, [0.1, 0, 1, 0.5, 0.1, 1, 0.34, 0.5]);
    case 'arrow_double_up':
      return _polygon(s, [0.5, 0, 1, 0.4, 0.82, 0.54, 0.5, 0.28, 0.18, 0.54, 0, 0.4])
        ..addPath(
            _polygon(s, [0.5, 0.44, 1, 0.84, 0.82, 0.98, 0.5, 0.72, 0.18, 0.98, 0, 0.84]),
            Offset.zero);
    case 'bubble_square':
      return join(round(Rect.fromLTWH(0, 0, w, h * 0.78), w * 0.05),
          _polygon(s, [0.38, 0.75, 0.62, 0.75, 0.5, 1]));
    case 'bubble_right':
      return join(round(Rect.fromLTWH(0, 0, w, h * 0.76), h * 0.2),
          _polygon(s, [0.62, 0.7, 0.86, 0.7, 0.92, 1]));
    case 'bubble_quote':
      return join(
          round(Rect.fromLTWH(0, h * 0.14, w, h * 0.66), h * 0.33),
          join(oval(0.16, 0.16, 0.14, 0.14),
              _polygon(s, [0.2, 0.7, 0.42, 0.76, 0.14, 1])));
    case 'banner_slant':
      return _polygon(s, [0.08, 0.15, 1, 0, 0.92, 0.85, 0, 1]);
    case 'banner_fold':
      return Path()
        ..addRect(Rect.fromLTWH(w * 0.14, h * 0.1, w * 0.72, h * 0.62))
        ..addPath(_polygon(s, [0, 0.28, 0.12, 0.28, 0.12, 0.9, 0, 0.9, 0.06, 0.59]), Offset.zero)
        ..addPath(_polygon(s, [1, 0.28, 0.88, 0.28, 0.88, 0.9, 1, 0.9, 0.94, 0.59]), Offset.zero)
        ..addPath(_polygon(s, [0.14, 0.75, 0.24, 0.75, 0.14, 0.9]), Offset.zero)
        ..addPath(_polygon(s, [0.86, 0.75, 0.76, 0.75, 0.86, 0.9]), Offset.zero);
    case 'banner_drop':
      return _polygon(s, [0.16, 0, 0.84, 0, 0.84, 1, 0.5, 0.78, 0.16, 1]);
    case 'banner_arch':
      return Path()
        ..moveTo(0, h * 0.34)
        ..quadraticBezierTo(w / 2, -h * 0.14, w, h * 0.34)
        ..lineTo(w, h * 0.84)
        ..quadraticBezierTo(w / 2, h * 0.36, 0, h * 0.84)
        ..close();
    case 'bell':
      return join(
          Path()
            ..moveTo(0, h * 0.78)
            ..quadraticBezierTo(w * 0.18, h * 0.66, w * 0.18, h * 0.42)
            ..cubicTo(w * 0.18, h * 0.02, w * 0.82, h * 0.02, w * 0.82, h * 0.42)
            ..quadraticBezierTo(w * 0.82, h * 0.66, w, h * 0.78)
            ..close(),
          join(oval(0.5, 0.86, 0.13, 0.12), oval(0.5, 0.09, 0.08, 0.08)));
    case 'bag':
      return join(
          _polygon(s, [0.12, 0.3, 0.88, 0.3, 1, 1, 0, 1]),
          Path.combine(PathOperation.difference, oval(0.5, 0.3, 0.25, 0.29),
              oval(0.5, 0.3, 0.16, 0.2)));
    case 'gift':
      return Path()
        ..addRect(Rect.fromLTWH(0, h * 0.24, w * 0.44, h * 0.18))
        ..addRect(Rect.fromLTWH(w * 0.56, h * 0.24, w * 0.44, h * 0.18))
        ..addRect(Rect.fromLTWH(w * 0.07, h * 0.48, w * 0.37, h * 0.52))
        ..addRect(Rect.fromLTWH(w * 0.56, h * 0.48, w * 0.37, h * 0.52))
        ..addPath(oval(0.34, 0.13, 0.15, 0.1), Offset.zero)
        ..addPath(oval(0.66, 0.13, 0.15, 0.1), Offset.zero);
    case 'fire':
      return Path()
        ..moveTo(w * 0.5, 0)
        ..cubicTo(w * 0.58, h * 0.24, w, h * 0.38, w * 0.9, h * 0.68)
        ..cubicTo(w * 0.8, h * 1.1, w * 0.2, h * 1.1, w * 0.1, h * 0.68)
        ..cubicTo(w * 0.04, h * 0.5, w * 0.16, h * 0.34, w * 0.28, h * 0.26)
        ..cubicTo(w * 0.28, h * 0.42, w * 0.36, h * 0.48, w * 0.44, h * 0.5)
        ..cubicTo(w * 0.34, h * 0.32, w * 0.4, h * 0.14, w * 0.5, 0)
        ..close();
    case 'music':
      return join(
          join(oval(0.24, 0.82, 0.2, 0.15), oval(0.76, 0.72, 0.2, 0.15)),
          join(
              _polygon(s, [0.34, 0.16, 0.44, 0.14, 0.44, 0.82, 0.34, 0.82]),
              join(
                  _polygon(s, [0.86, 0.06, 0.96, 0.04, 0.96, 0.72, 0.86, 0.72]),
                  _polygon(s, [0.34, 0.16, 0.96, 0.02, 0.96, 0.22, 0.34, 0.36]))));
    case 'star_circle':
      return Path.combine(PathOperation.difference, Path()..addOval(r),
          _radial(Size(w * 0.66, h * 0.63), 5, 0.44).shift(Offset(w * 0.17, h * 0.15)));
    case 'ribbon_award':
      return join(
          join(oval(0.5, 0.36, 0.36, 0.36),
              _polygon(s, [0.24, 0.6, 0.46, 0.68, 0.32, 1, 0.27, 0.86, 0.12, 0.9])),
          _polygon(s, [0.76, 0.6, 0.54, 0.68, 0.68, 1, 0.73, 0.86, 0.88, 0.9]));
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
                Row(children: [
                  IconButton(
                      tooltip: 'رجوع',
                      onPressed: () => Navigator.pop(ctx),
                      icon:
                          const Icon(Icons.arrow_back, color: Colors.black)),
                  const Text('الأشكال',
                      style: TextStyle(
                          color: Colors.black, fontWeight: FontWeight.bold)),
                ]),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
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
  'neon': 'نيون',
  'neon_double': 'نيون مزدوج',
  'grad_sunset': 'غروب متدرج',
  'grad_ocean': 'بحر متدرج',
  'grad_violet': 'بنفسج متدرج',
  'grad_round': 'متدرج دائري',
  'brackets': 'أقواس',
  'offset': 'مزاح',
  'sides': 'جانبان',
  'corner_tri': 'مثلثات الأركان',
  'corner_dots': 'نقاط الأركان',
  'corner_blocks': 'مربعات الأركان',
  'arch': 'محراب',
  'hex_frame': 'سداسي',
  'squircle_frame': 'مربع ناعم',
  'phone': 'شاشة هاتف',
  'window': 'نافذة',
  'tape': 'شريط لاصق',
  'ticket_frame': 'تذكرة',
  'confetti': 'قصاصات احتفال',
  'balloons': 'بالونات',
  'crescent': 'هلال ونجوم',
  'floral': 'ورود',
  'leaves': 'أغصان',
};

// أقسام البراويز في نافذة الاختيار
const frameGroups = <String, List<String>>{
  'حديثة': [
    'brackets', 'offset', 'sides', 'corner_blocks', 'corner_tri', 'phone', //
    'window', 'squircle_frame', 'hex_frame', 'tape', 'corner_dots',
  ],
  'متدرجة ونيون': [
    'neon', 'neon_double', 'grad_sunset', 'grad_ocean', 'grad_violet', //
    'grad_round', 'gold', 'silver', 'copper',
  ],
  'كلاسيكية': [
    'rect', 'rounded', 'circle', 'double', 'double_thin', 'triple', 'thin', //
    'thick', 'inset', 'corners', 'corner_round', 'notch', 'shadow_box',
  ],
  'زخرفية': [
    'ornament', 'arch', 'floral', 'leaves', 'scallop_frame', 'dashed', //
    'dotted_frame', 'dash_dot_frame', 'zigzag_frame', 'wave_frame', 'wood',
  ],
  'مناسبات وإعلانات': [
    'confetti', 'balloons', 'crescent', 'stars', 'polaroid', 'film', //
    'stamp', 'ticket_frame', 'news', 'tab', 'sudan', 'mourning',
  ],
};

Future<String?> pickFrame(BuildContext context) {
  var section = frameGroups.keys.first;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF151A22),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.5,
          child: Column(children: [
            Row(children: [
              IconButton(
                  tooltip: 'رجوع',
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.arrow_back, color: Colors.white)),
              const Text('البراويز',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ]),
            SizedBox(
              height: 40,
              child: ListView(
                key: const ValueKey('frame-groups'),
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (final g in frameGroups.keys)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                          label: Text(g),
                          selected: section == g,
                          onSelected: (_) => setSheet(() => section = g)),
                    ),
                ],
              ),
            ),
            Expanded(
              child: GridView.count(
                key: ValueKey(section),
                crossAxisCount:
                    max(4, (MediaQuery.of(ctx).size.width / 84).floor()),
                childAspectRatio: 0.82,
                padding: const EdgeInsets.all(10),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  for (final id in frameGroups[section]!)
                    InkWell(
                      onTap: () => Navigator.pop(ctx, id),
                      child: Column(
                        children: [
                          Expanded(
                            child: FittedBox(
                              child: Container(
                                width: 200,
                                height: 200,
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                    color: const Color(0xFFF4F5FA),
                                    borderRadius: BorderRadius.circular(24)),
                                child: CustomPaint(
                                  painter: FramePainter(
                                      id, const Color(0xFF3A2FA8), 12),
                                ),
                              ),
                            ),
                          ),
                          Text(_frameNames[id]!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 10)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ]),
        ),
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
      case 'neon':
      case 'neon_double':
        final round = RRect.fromRectAndRadius(
            full.deflate(t * 1.2), Radius.circular(t * 2));
        canvas.drawRRect(
            round,
            _stroke(color, t * 1.4)
              ..maskFilter = MaskFilter.blur(BlurStyle.normal, t * 0.7));
        canvas.drawRRect(round, _stroke(color, t / 2));
        canvas.drawRRect(round, _stroke(Colors.white, t / 6));
        if (type == 'neon_double') {
          final inner = round.deflate(t * 1.6);
          canvas.drawRRect(
              inner,
              _stroke(color, t * 0.8)
                ..maskFilter = MaskFilter.blur(BlurStyle.normal, t * 0.4));
          canvas.drawRRect(inner, _stroke(color, t / 4));
        }
      case 'grad_sunset':
      case 'grad_ocean':
      case 'grad_violet':
      case 'grad_round':
        final tones = switch (type) {
          'grad_sunset' => const [0xFFFF512F, 0xFFF09819, 0xFFDD2476],
          'grad_ocean' => const [0xFF00C6FF, 0xFF0072FF, 0xFF00F2A0],
          'grad_violet' => const [0xFF7F00FF, 0xFFE100FF, 0xFF00D4FF],
          _ => const [0xFFEC008C, 0xFFFFC107, 0xFF00BCD4],
        };
        paint.shader = LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [for (final c in tones) Color(c)]).createShader(full);
        if (type == 'grad_round') {
          canvas.drawOval(r, paint);
        } else {
          canvas.drawRRect(
              RRect.fromRectAndRadius(r, Radius.circular(t * 1.6)), paint);
        }
      case 'brackets':
        final len = size.height * 0.16;
        final pen = _stroke(color, t * 0.8);
        for (final (x, dx) in [(t / 2, 1.0), (size.width - t / 2, -1.0)]) {
          canvas.drawPath(
              Path()
                ..moveTo(x + dx * len, t / 2)
                ..lineTo(x, t / 2)
                ..lineTo(x, size.height - t / 2)
                ..lineTo(x + dx * len, size.height - t / 2),
              pen);
        }
      case 'offset':
        canvas.drawRect(Rect.fromLTRB(t * 2, t * 2, size.width, size.height),
            _stroke(color.withOpacity(0.35), t * 0.7));
        canvas.drawRect(
            Rect.fromLTRB(0, 0, size.width - t * 2, size.height - t * 2)
                .deflate(t * 0.35),
            _stroke(color, t * 0.7));
      case 'sides':
        final fill = Paint()..color = color;
        canvas.drawRect(Rect.fromLTWH(0, 0, t, size.height), fill);
        canvas.drawRect(
            Rect.fromLTWH(size.width - t, 0, t, size.height), fill);
        canvas.drawRect(Rect.fromLTWH(t * 2, 0, t / 4, size.height), fill);
        canvas.drawRect(
            Rect.fromLTWH(size.width - t * 2.25, 0, t / 4, size.height), fill);
      case 'corner_tri':
      case 'corner_blocks':
      case 'corner_dots':
        final k = t * 3.4;
        final fill = Paint()..color = color;
        canvas.drawRect(full.deflate(t / 8), _stroke(color, t / 4));
        for (final (c, dx, dy) in [
          (full.topLeft, 1.0, 1.0),
          (full.topRight, -1.0, 1.0),
          (full.bottomLeft, 1.0, -1.0),
          (full.bottomRight, -1.0, -1.0),
        ]) {
          if (type == 'corner_tri') {
            canvas.drawPath(
                Path()
                  ..moveTo(c.dx, c.dy)
                  ..lineTo(c.dx + dx * k, c.dy)
                  ..lineTo(c.dx, c.dy + dy * k)
                  ..close(),
                fill);
          } else if (type == 'corner_blocks') {
            canvas.drawRect(
                Rect.fromPoints(c, c + Offset(dx * t * 2, dy * t * 2)), fill);
            canvas.drawRect(
                Rect.fromPoints(c + Offset(dx * t * 2.3, dy * t * 2.3),
                    c + Offset(dx * t * 3.3, dy * t * 3.3)),
                fill);
          } else {
            for (var i = 0; i < 4; i++) {
              for (var j = 0; j < 4 - i; j++) {
                canvas.drawCircle(
                    c + Offset(dx * (t * 0.9 + i * t), dy * (t * 0.9 + j * t)),
                    t * 0.3,
                    fill);
              }
            }
          }
        }
      case 'arch':
        for (final (inset, width) in [(t / 2, t * 0.7), (t * 1.8, t / 5)]) {
          final q = full.deflate(inset);
          final radius = q.width / 2;
          canvas.drawPath(
              Path()
                ..moveTo(q.left, q.bottom)
                ..lineTo(q.left, q.top + radius)
                ..arcToPoint(Offset(q.right, q.top + radius),
                    radius: Radius.circular(radius))
                ..lineTo(q.right, q.bottom)
                ..close(),
              _stroke(color, width));
        }
      case 'hex_frame':
        canvas.drawPath(shapePath('hex_flat', r.size, t).shift(r.topLeft), paint);
      case 'squircle_frame':
        canvas.drawPath(shapePath('squircle', r.size, t).shift(r.topLeft), paint);
      case 'phone':
        final body = RRect.fromRectAndRadius(r, Radius.circular(t * 3));
        canvas.drawRRect(body, paint);
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(
                    center: Offset(size.width / 2, t * 1.3),
                    width: size.width * 0.3,
                    height: t * 0.9),
                Radius.circular(t)),
            Paint()..color = color);
      case 'window':
        canvas.drawRRect(
            RRect.fromRectAndRadius(r, Radius.circular(t)),
            _stroke(color, t / 2));
        canvas.drawRect(
            Rect.fromLTWH(t / 2, t / 2, size.width - t, t * 2),
            Paint()..color = color);
        for (final (i, c) in [0xFFFF5F57, 0xFFFEBC2E, 0xFF28C840].indexed) {
          canvas.drawCircle(Offset(t * 1.5 + i * t * 1.3, t * 1.5), t * 0.45,
              Paint()..color = Color(c));
        }
      case 'tape':
        canvas.drawRect(full.deflate(t), _stroke(Colors.white, t));
        canvas.drawRect(full.deflate(t / 2), _stroke(color, t / 10));
        for (final (x, y, a) in [
          (t * 1.4, t * 1.4, -pi / 4),
          (size.width - t * 1.4, t * 1.4, pi / 4),
          (t * 1.4, size.height - t * 1.4, pi / 4),
          (size.width - t * 1.4, size.height - t * 1.4, -pi / 4),
        ]) {
          canvas
            ..save()
            ..translate(x, y)
            ..rotate(a)
            ..drawRect(
                Rect.fromCenter(
                    center: Offset.zero, width: t * 4.5, height: t * 1.4),
                Paint()..color = color.withOpacity(0.55))
            ..restore();
        }
      case 'ticket_frame':
        var path = Path()..addRect(r);
        for (final c in [
          r.topLeft,
          r.topRight,
          r.bottomLeft,
          r.bottomRight,
          r.centerLeft,
          r.centerRight,
        ]) {
          path = Path.combine(PathOperation.difference, path,
              Path()..addOval(Rect.fromCircle(center: c, radius: t * 1.5)));
        }
        canvas.drawPath(path, _stroke(color, t / 2));
      case 'confetti':
      case 'balloons':
      case 'floral':
      case 'leaves':
        _scatter(canvas, size, t);
      case 'crescent':
        canvas.drawRect(full.deflate(t), _stroke(color, t / 4));
        final fill = Paint()..color = color;
        final moon = Path.combine(
            PathOperation.difference,
            Path()
              ..addOval(Rect.fromCircle(
                  center: Offset(t * 3, t * 3), radius: t * 2.4)),
            Path()
              ..addOval(Rect.fromCircle(
                  center: Offset(t * 4, t * 2.3), radius: t * 2)));
        canvas.drawPath(moon, fill);
        final star = _radial(Size(t * 1.4, t * 1.4), 5, 0.44);
        for (var x = t * 6; x < size.width - t; x += t * 3.2) {
          canvas.drawPath(star.shift(Offset(x, t * 0.3)), fill);
          canvas.drawPath(
              star.shift(Offset(size.width - x, size.height - t * 1.7)), fill);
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

  // زينة موزعة حول الأطراف
  void _scatter(Canvas canvas, Size size, double t) {
    final rect = (Offset.zero & size).deflate(t * 1.3);
    const party = [0xFFE91E63, 0xFFFFC107, 0xFF00BCD4, 0xFF7C4DFF, 0xFF4CAF50];
    if (type == 'floral' || type == 'leaves') {
      canvas.drawRect(rect, _stroke(color.withOpacity(0.7), t / 6));
    }
    for (final m in (Path()..addRect(rect)).computeMetrics()) {
      final step = t * (type == 'confetti' ? 1.6 : 3.4);
      var i = 0;
      for (var d = step / 2; d < m.length; d += step, i++) {
        final at = m.getTangentForOffset(d)!.position;
        final turn = (i * 37 % 100) / 100 * pi * 2;
        canvas
          ..save()
          ..translate(at.dx + sin(i * 2.3) * t * 0.5,
              at.dy + cos(i * 1.7) * t * 0.5)
          ..rotate(turn);
        final tone = Paint()..color = Color(party[i % party.length]);
        switch (type) {
          case 'confetti':
            i.isEven
                ? canvas.drawRect(
                    Rect.fromCenter(
                        center: Offset.zero, width: t * 0.9, height: t * 0.35),
                    tone)
                : canvas.drawCircle(Offset.zero, t * 0.28, tone);
          case 'balloons':
            canvas.rotate(-turn);
            canvas.drawOval(
                Rect.fromCenter(
                    center: Offset.zero, width: t * 1.5, height: t * 1.9),
                tone);
            canvas.drawLine(Offset(0, t * 0.95), Offset(t * 0.25, t * 1.9),
                _stroke(Colors.black45, t / 12));
          case 'floral':
            for (var k = 0; k < 5; k++) {
              canvas.drawCircle(
                  Offset.fromDirection(k * pi * 2 / 5, t * 0.55),
                  t * 0.45,
                  Paint()..color = color);
            }
            canvas.drawCircle(
                Offset.zero, t * 0.35, Paint()..color = const Color(0xFFFFD54F));
          default:
            final leaf = Path()
              ..moveTo(-t, 0)
              ..quadraticBezierTo(0, -t * 0.9, t, 0)
              ..quadraticBezierTo(0, t * 0.9, -t, 0);
            canvas.drawPath(leaf, Paint()..color = color);
        }
        canvas.restore();
      }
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
