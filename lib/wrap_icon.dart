import 'package:flutter/material.dart';

// أيقونة مصغرة: سطور النص حول العنصر حسب وضع الالتفاف
class WrapIcon extends StatelessWidget {
  const WrapIcon(this.mode, {super.key, this.size = 34});
  final String mode;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _WrapPainter(mode));
}

class _WrapPainter extends CustomPainter {
  _WrapPainter(this.mode);
  final String mode;

  @override
  void paint(Canvas canvas, Size size) {
    final u = size.width / 32;
    final text = Paint()
      ..color = const Color(0xFF17233D)
      ..strokeWidth = 1.6 * u;
    final shape = Paint()..color = const Color(0xFF0F52D9);
    for (var i = 0; i < 8; i++) {
      final y = (2.5 + i * 3.9) * u;
      final middle = i >= 2 && i <= 5;
      void line(double a, double b) =>
          canvas.drawLine(Offset(a * u, y), Offset(b * u, y), text);
      if (!middle || mode == 'none') {
        line(1, 31);
      } else if (mode == 'square') {
        line(1, 7);
        line(25, 31);
      } else if (mode == 'tight') {
        // الفراغ يتبع شكل الدائرة
        final edge = i == 2 || i == 5 ? 11.0 : 8.0;
        line(1, edge);
        line(32 - edge, 31);
      } else if (mode == 'right') {
        line(21, 31);
      } else if (mode == 'left') {
        line(1, 11);
      }
    }
    final box = switch (mode) {
      'right' => Rect.fromLTWH(1 * u, 9 * u, 17 * u, 16 * u),
      'left' => Rect.fromLTWH(14 * u, 9 * u, 17 * u, 16 * u),
      _ => Rect.fromLTWH(9.5 * u, 9 * u, 13 * u, 16 * u),
    };
    if (mode == 'tight') {
      canvas.drawCircle(box.center, 7.5 * u, shape);
    } else if (mode == 'none') {
      canvas.drawRect(box, shape..color = shape.color.withOpacity(0.55));
    } else {
      canvas.drawRect(box, shape);
    }
  }

  @override
  bool shouldRepaint(_WrapPainter old) => old.mode != mode;
}
