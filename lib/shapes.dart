import 'dart:math';

import 'package:flutter/material.dart';

import 'tools_data.dart';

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

Future<String?> _pickGrid(BuildContext context, Iterable<String> keys,
    Widget Function(String) preview,
    {required int columns, Map<String, String>? labels}) {
  return showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => GridView.count(
      crossAxisCount: columns,
      padding: const EdgeInsets.all(12),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      children: [
        for (final k in keys)
          Material(
            color: const Color(0xFF151A22),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: () => Navigator.pop(ctx, k),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  children: [
                    Expanded(
                      child: FittedBox(
                        child: SizedBox(
                            width: 200, height: 200, child: preview(k)),
                      ),
                    ),
                    if (labels != null) Text(labels[k]!),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

Future<String?> pickShape(BuildContext context) => _pickGrid(
      context,
      shapes.keys,
      (k) => CustomPaint(
        painter: ShapePainter(k, const Color(0xFF6C5CE7), true, 24),
      ),
      columns: 3,
    );

Future<String?> pickFrame(BuildContext context) => _pickGrid(
      context,
      _frameNames.keys,
      (k) => Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: k == 'circle'
                ? const ClipOval(child: CustomPaint(painter: _ScenePainter()))
                : const CustomPaint(painter: _ScenePainter()),
          ),
          CustomPaint(
            painter: FramePainter(k, const Color(0xFFD4AF37), 18),
          ),
        ],
      ),
      columns: 2,
      labels: _frameNames,
    );

// منظر طبيعي لمعاينة البرواز
class _ScenePainter extends CustomPainter {
  const _ScenePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF87CEEB));
    canvas.drawCircle(
        Offset(w * 0.72, h * 0.28), w * 0.1, Paint()..color = Colors.amber);
    canvas.drawPath(
      Path()
        ..moveTo(0, h)
        ..lineTo(w * 0.35, h * 0.4)
        ..lineTo(w * 0.6, h * 0.75)
        ..lineTo(w * 0.75, h * 0.55)
        ..lineTo(w, h)
        ..close(),
      Paint()..color = const Color(0xFF2E7D32),
    );
  }

  @override
  bool shouldRepaint(_ScenePainter old) => false;
}

// مربعات توضح أن الخلفية شفافة (لا تظهر في التصدير)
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

  Path _polygon(Size s, List<double> v) {
    final path = Path()..moveTo(v[0] * s.width, v[1] * s.height);
    for (var i = 2; i < v.length; i += 2) {
      path.lineTo(v[i] * s.width, v[i + 1] * s.height);
    }
    return path..close();
  }

  Path _path(Size s) {
    final r = Offset.zero & s;
    switch (type) {
      case 'circle':
        return Path()..addOval(r);
      case 'rounded':
        return Path()
          ..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(28)));
      case 'triangle':
        return _polygon(s, [0.5, 0, 1, 1, 0, 1]);
      case 'diamond':
        return _polygon(s, [0.5, 0, 1, 0.5, 0.5, 1, 0, 0.5]);
      case 'hexagon':
        return _polygon(
            s, [0.25, 0, 0.75, 0, 1, 0.5, 0.75, 1, 0.25, 1, 0, 0.5]);
      case 'arrow':
        return _polygon(
            s, [0, 0.3, 0.6, 0.3, 0.6, 0, 1, 0.5, 0.6, 1, 0.6, 0.7, 0, 0.7]);
      case 'star':
        final v = <double>[];
        for (var i = 0; i < 10; i++) {
          final radius = i.isEven ? 0.5 : 0.22;
          final a = -pi / 2 + i * pi / 5;
          v.addAll([0.5 + radius * cos(a), 0.5 + radius * sin(a)]);
        }
        return _polygon(s, v);
      case 'heart':
        final w = s.width;
        final h = s.height;
        return Path()
          ..moveTo(w / 2, h)
          ..cubicTo(-w * 0.35, h * 0.45, w * 0.15, -h * 0.25, w / 2, h * 0.25)
          ..cubicTo(w * 0.85, -h * 0.25, w * 1.35, h * 0.45, w / 2, h)
          ..close();
      case 'line':
        return Path()
          ..addRect(Rect.fromCenter(
              center: r.center, width: s.width, height: thickness));
      default:
        return Path()..addRect(r);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _path(size),
      Paint()
        ..color = color
        ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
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
        final path = Path()..addRect(r);
        for (final m in path.computeMetrics()) {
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

  // اللمس على الإطار فقط، حتى يمكن تحديد ما بداخله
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
