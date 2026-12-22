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
  },
  'المضلعات': {
    'pentagon': 'خماسي',
    'hexagon': 'سداسي',
    'heptagon': 'سباعي',
    'octagon': 'ثماني',
  },
  'النجوم': {
    'star4': 'نجمة رباعية',
    'star': 'نجمة خماسية',
    'star6': 'نجمة سداسية',
    'star8': 'نجمة ثمانية',
    'burst': 'انفجار عرض',
    'seal': 'ختم',
  },
  'الأسهم': {
    'arrow': 'سهم يمين',
    'arrow_left': 'سهم يسار',
    'arrow_up': 'سهم أعلى',
    'arrow_down': 'سهم أسفل',
    'arrow_both': 'سهم مزدوج',
    'chevron': 'سهم عريض',
  },
  'خريطة التدفق': {
    'pill': 'كبسولة',
    'parallelogram': 'متوازي أضلاع',
    'trapezoid': 'شبه منحرف',
    'hex_flat': 'سداسي ممدود',
    'document': 'مستند',
  },
  'فقاعات الكلام': {
    'bubble': 'فقاعة',
    'bubble_round': 'فقاعة دائرية',
    'bubble_oval': 'فقاعة بيضاوية',
    'cloud': 'غيمة',
  },
  'البانرات': {
    'ribbon': 'شريط',
    'bookmark': 'علامة',
    'pennant': 'راية',
    'tag': 'بطاقة سعر',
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
    default:
      return Path()..addRect(r);
  }
}

bool isLineShape(String type) => shapeGroups['الخطوط']!.containsKey(type);

Future<String?> pickShape(BuildContext context) {
  var query = '';
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.65,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  style: const TextStyle(color: Colors.black),
                  onChanged: (v) => setSheet(() => query = v.trim()),
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search, color: Colors.black54),
                    hintText: 'البحث عن أشكال',
                    hintStyle: TextStyle(color: Colors.black45),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (final group in shapeGroups.entries)
                      if (group.key.contains(query) ||
                          group.value.values
                              .any((n) => n.contains(query))) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(group.key,
                              style: const TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                        ),
                        Wrap(
                          spacing: 14,
                          runSpacing: 14,
                          children: [
                            for (final e in group.value.entries)
                              if (group.key.contains(query) ||
                                  e.value.contains(query))
                                Tooltip(
                                  message: e.value,
                                  child: InkWell(
                                    onTap: () => Navigator.pop(ctx, e.key),
                                    child: SizedBox(
                                      width: 52,
                                      height: 52,
                                      child: CustomPaint(
                                        painter: ShapePainter(
                                            e.key, Colors.black, true, 4),
                                      ),
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ],
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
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
};

Future<String?> pickFrame(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => GridView.count(
      crossAxisCount: 2,
      padding: const EdgeInsets.all(12),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      children: [
        for (final e in _frameNames.entries)
          InkWell(
            onTap: () => Navigator.pop(ctx, e.key),
            child: Column(
              children: [
                Expanded(
                  child: FittedBox(
                    child: SizedBox(
                      width: 200,
                      height: 200,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: e.key == 'circle'
                                ? const ClipOval(
                                    child: CustomPaint(
                                        painter: _ScenePainter()))
                                : const CustomPaint(painter: _ScenePainter()),
                          ),
                          CustomPaint(
                            painter: FramePainter(
                                e.key, const Color(0xFFD4AF37), 18),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Text(e.value),
              ],
            ),
          ),
      ],
    ),
  );
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFF87CEEB));
    canvas.drawCircle(
        Offset(w * 0.72, h * 0.28), w * 0.1, Paint()..color = Colors.amber);
    canvas.drawPath(
      _polygon(size, [0, 1, 0.35, 0.4, 0.6, 0.75, 0.75, 0.55, 1, 1]),
      Paint()..color = const Color(0xFF2E7D32),
    );
  }

  @override
  bool shouldRepaint(_ScenePainter old) => false;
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
