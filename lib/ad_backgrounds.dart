import 'dart:math';

import 'package:flutter/material.dart';

// الاسم، اللون الأساسي، اللون الثاني
const adBackgrounds = <(String, int, int)>[
  ('تدرج ناعم', 0xFF6C5CE7, 0xFF2D7FF9),
  ('أشعة العرض', 0xFFFFC107, 0xFFFF7043),
  ('دوائر مضيئة', 0xFF1F3A93, 0xFF64B5F6),
  ('شريط مائل', 0xFFF5F5F5, 0xFFC0392B),
  ('موجة', 0xFFFFFFFF, 0xFF007A3D),
  ('زوايا', 0xFFFFFDF5, 0xFFE67E22),
  ('نقاط طباعة', 0xFFFFEB3B, 0xFFF57F17),
  ('ورق جرائد', 0xFFF3EBD8, 0xFF6D5F48),
  ('خطوط مائلة', 0xFFE91E63, 0xFFAD1457),
  ('إطار فخم', 0xFF101820, 0xFFD4AF37),
  ('هالة', 0xFF311B92, 0xFFB388FF),
  ('قسمين', 0xFF0D47A1, 0xFFFFC107),
  ('رأس وتذييل', 0xFFFFFFFF, 0xFF0E1116),
  ('شبكة', 0xFF00695C, 0xFF4DB6AC),
  ('احتفال', 0xFFFFFFFF, 0xFF8E24AA),
  ('السودان', 0xFFD21034, 0xFF007229),
  ('أقواس', 0xFFE3F2FD, 0xFF1565C0),
  ('معينات', 0xFF263238, 0xFF546E7A),
  ('المدينة', 0xFFFFCC80, 0xFF4E342E),
  ('شريط جانبي', 0xFFFFFFFF, 0xFFB71C1C),
];

class AdBackdropPainter extends CustomPainter {
  AdBackdropPainter(this.id, this.a, this.b);
  final int id;
  final Color a;
  final Color b;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final full = Offset.zero & size;
    final s = size.shortestSide;
    final fill = Paint()..color = b;
    Paint soft(double opacity) => Paint()..color = b.withOpacity(opacity);
    Paint line(double width, [Color? color]) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color ?? b;
    Path poly(List<double> v) {
      final p = Path()..moveTo(v[0] * w, v[1] * h);
      for (var i = 2; i < v.length; i += 2) {
        p.lineTo(v[i] * w, v[i + 1] * h);
      }
      return p..close();
    }

    canvas.save();
    canvas.clipRect(full);
    canvas.drawRect(full, Paint()..color = a);

    switch (id) {
      case 0:
        canvas.drawRect(
          full,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [a, b],
            ).createShader(full),
        );
      case 1:
        final rect =
            Rect.fromCircle(center: full.center, radius: size.longestSide);
        for (var i = 0; i < 24; i += 2) {
          canvas.drawArc(rect, i * pi / 12, pi / 12, true, soft(0.55));
        }
      case 2:
        final r = Random(3);
        for (var i = 0; i < 26; i++) {
          canvas.drawCircle(Offset(r.nextDouble() * w, r.nextDouble() * h),
              s * (0.04 + r.nextDouble() * 0.14), soft(0.25));
        }
      case 3:
        canvas.drawPath(poly([0, 0.68, 1, 0.42, 1, 0.66, 0, 0.92]), fill);
        canvas.drawPath(
            poly([0, 0.95, 1, 0.69, 1, 0.74, 0, 1]), soft(0.45));
      case 4:
        for (final (top, paint) in [(0.66, soft(0.4)), (0.76, fill)]) {
          canvas.drawPath(
            Path()
              ..moveTo(0, h * top)
              ..cubicTo(w * 0.3, h * (top - 0.14), w * 0.65, h * (top + 0.14),
                  w, h * (top - 0.06))
              ..lineTo(w, h)
              ..lineTo(0, h)
              ..close(),
            paint,
          );
        }
      case 5:
        canvas.drawPath(poly([0, 0, 0.45, 0, 0, 0.3]), fill);
        canvas.drawPath(poly([1, 1, 0.55, 1, 1, 0.7]), fill);
        canvas.drawPath(poly([0, 0, 0.6, 0, 0, 0.4]), soft(0.3));
        canvas.drawPath(poly([1, 1, 0.4, 1, 1, 0.6]), soft(0.3));
      case 6:
        final step = s / 18;
        for (var x = step / 2; x < w; x += step) {
          for (var y = step / 2; y < h; y += step) {
            final k = (x / w + y / h) / 2;
            canvas.drawCircle(Offset(x, y), step * 0.42 * k, fill);
          }
        }
      case 7:
        final r = Random(7);
        for (var i = 0; i < 2500; i++) {
          canvas.drawCircle(Offset(r.nextDouble() * w, r.nextDouble() * h),
              r.nextDouble() * 0.9, soft(0.3));
        }
        canvas.drawRect(full.deflate(s * 0.04), line(1));
      case 8:
        final step = s / 8;
        for (var x = -h; x < w; x += step) {
          canvas.drawLine(
              Offset(x, h), Offset(x + h, 0), line(step * 0.4, b));
        }
      case 9:
        canvas.drawRect(full.deflate(s * 0.05), line(s * 0.014));
        canvas.drawRect(full.deflate(s * 0.08), line(s * 0.005));
        for (final c in [
          full.topLeft,
          full.topRight,
          full.bottomLeft,
          full.bottomRight,
        ]) {
          canvas.drawCircle(c, s * 0.13, fill);
          canvas.drawCircle(c, s * 0.09, Paint()..color = a);
        }
      case 10:
        canvas.drawRect(
          full,
          Paint()
            ..shader = RadialGradient(colors: [b, a], radius: 0.75)
                .createShader(full),
        );
      case 11:
        canvas.drawPath(poly([0, 0.62, 1, 0.38, 1, 1, 0, 1]), fill);
      case 12:
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.18), fill);
        canvas.drawRect(Rect.fromLTWH(0, h * 0.86, w, h * 0.14), fill);
        canvas.drawRect(Rect.fromLTWH(0, h * 0.195, w, h * 0.008), fill);
        canvas.drawRect(Rect.fromLTWH(0, h * 0.837, w, h * 0.008), fill);
      case 13:
        final step = s / 10;
        for (var x = 0.0; x <= w; x += step) {
          canvas.drawLine(Offset(x, 0), Offset(x, h), line(1, b));
        }
        for (var y = 0.0; y <= h; y += step) {
          canvas.drawLine(Offset(0, y), Offset(w, y), line(1, b));
        }
      case 14:
        final r = Random(11);
        const colors = [0xFFFFC107, 0xFFE91E63, 0xFF2D7FF9, 0xFF2ECC71];
        for (var i = 0; i < 90; i++) {
          // القصاصات حول الأطراف ليبقى الوسط للنص
          final x = r.nextDouble() * w;
          final y = i.isEven
              ? r.nextDouble() * h * 0.22
              : h - r.nextDouble() * h * 0.22;
          canvas.save();
          canvas.translate(x, y);
          canvas.rotate(r.nextDouble() * pi);
          canvas.drawRect(
              Rect.fromLTWH(0, 0, s * 0.035, s * 0.015),
              Paint()..color = i % 5 == 0 ? b : Color(colors[i % 4]));
          canvas.restore();
        }
      case 15:
        canvas.drawRect(Rect.fromLTWH(0, 0, w, h / 3), Paint()..color = a);
        canvas.drawRect(
            Rect.fromLTWH(0, h / 3, w, h / 3), Paint()..color = Colors.white);
        canvas.drawRect(Rect.fromLTWH(0, h * 2 / 3, w, h / 3),
            Paint()..color = Colors.black);
        canvas.drawPath(poly([0, 0, 0.32, 0.5, 0, 1]), fill);
      case 16:
        for (var i = 3; i >= 1; i--) {
          canvas.drawCircle(full.topRight, s * 0.16 * i, soft(0.22));
          canvas.drawCircle(full.bottomLeft, s * 0.16 * i, soft(0.22));
        }
      case 17:
        final step = s / 7;
        for (var row = 0; row * step / 2 <= h + step; row++) {
          for (var x = row.isEven ? 0.0 : step / 2; x <= w + step; x += step) {
            final y = row * step / 2;
            canvas.drawPath(
              Path()
                ..moveTo(x, y - step * 0.3)
                ..lineTo(x + step * 0.3, y)
                ..lineTo(x, y + step * 0.3)
                ..lineTo(x - step * 0.3, y)
                ..close(),
              soft(0.6),
            );
          }
        }
      case 18:
        final r = Random(5);
        var x = 0.0;
        while (x < w) {
          final bw = w * (0.06 + r.nextDouble() * 0.08);
          final bh = h * (0.1 + r.nextDouble() * 0.24);
          canvas.drawRect(Rect.fromLTWH(x, h - bh, bw, bh), fill);
          x += bw + 2;
        }
        canvas.drawCircle(Offset(w * 0.8, h * 0.18), s * 0.09,
            Paint()..color = Colors.white70);
      default:
        canvas.drawRect(Rect.fromLTWH(w * 0.8, 0, w * 0.2, h), fill);
        canvas.drawRect(Rect.fromLTWH(w * 0.76, 0, w * 0.02, h), soft(0.5));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(AdBackdropPainter old) =>
      old.id != id || old.a != a || old.b != b;
}

Future<int?> pickAdBackground(BuildContext context) {
  return showModalBottomSheet<int>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF151C30),
    builder: (ctx) => SizedBox(
      height: MediaQuery.of(ctx).size.height * 0.7,
      child: GridView.count(
        crossAxisCount: MediaQuery.of(ctx).size.width > 600 ? 5 : 3,
        childAspectRatio: 0.8,
        padding: const EdgeInsets.all(10),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: [
          for (var i = 0; i < adBackgrounds.length; i++)
            InkWell(
              onTap: () => Navigator.pop(ctx, i),
              child: Column(
                children: [
                  Expanded(
                    child: SizedBox.expand(
                      child: CustomPaint(
                        painter: AdBackdropPainter(
                            i,
                            Color(adBackgrounds[i].$2),
                            Color(adBackgrounds[i].$3)),
                      ),
                    ),
                  ),
                  Text(adBackgrounds[i].$1,
                      maxLines: 1,
                      style: const TextStyle(
                          fontSize: 10, color: Colors.white)),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
