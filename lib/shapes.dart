import 'dart:math';

import 'package:flutter/material.dart';

import 'tools_data.dart';

Future<String?> _pickGrid(BuildContext context, Iterable<String> keys,
    Widget Function(String) preview) {
  return showModalBottomSheet<String>(
    context: context,
    builder: (ctx) => GridView.count(
      crossAxisCount: 3,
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
                padding: const EdgeInsets.all(16),
                child: FittedBox(
                  child: SizedBox(width: 200, height: 200, child: preview(k)),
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
    );

Future<String?> pickFrame(BuildContext context) => _pickGrid(
      context,
      frames.keys,
      (k) => Stack(
        fit: StackFit.expand,
        children: [
          const Padding(
            padding: EdgeInsets.all(48),
            child: FittedBox(child: Icon(Icons.image, color: Colors.white38)),
          ),
          CustomPaint(
            painter: FramePainter(k, const Color(0xFFD4AF37), 14),
          ),
        ],
      ),
    );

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

  @override
  void paint(Canvas canvas, Size size) {
    _size = size;
    final r = (Offset.zero & size).deflate(thickness / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..color = color;
    if (type == 'gold') {
      paint.shader = const LinearGradient(colors: [
        Color(0xFF8A6E2F),
        Color(0xFFFCF6BA),
        Color(0xFFBF953F),
        Color(0xFFFBF5B7),
        Color(0xFF8A6E2F),
      ]).createShader(r);
    }
    if (type == 'circle') {
      canvas.drawOval(r, paint);
    } else if (type == 'rounded') {
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(32)), paint);
    } else {
      canvas.drawRect(r, paint);
      if (type == 'double' || type == 'gold') {
        paint.strokeWidth = thickness / 3;
        canvas.drawRect(r.deflate(thickness * 1.3), paint);
      }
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
