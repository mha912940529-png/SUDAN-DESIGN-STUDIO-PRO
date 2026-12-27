import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

// رسومات الافتتاحية: كلها مرسومة بالكود

const paperSize = Size(150, 210); // صفحة واحدة
const cardSize = Size(240, 140);
const photoSize = Size(200, 250);

TextStyle introText(double size,
        [Color color = Colors.white, FontWeight weight = FontWeight.w700]) =>
    TextStyle(
      fontFamily: 'Cairo',
      fontSize: size,
      color: color,
      height: 1.3,
      fontWeight: weight,
      fontVariations: [
        ui.FontVariation('wght', ((weight.index + 1) * 100).toDouble())
      ],
      decoration: TextDecoration.none,
    );

const _ink = Color(0xFF141414);
const introNight = Color(0xFF0A0620);
const introPurple = Color(0xFF7B2FF7);
const introPink = Color(0xFFFF2F9A);
const introBlue = Color(0xFF1AA7FF);
const introGold = Color(0xFFFFC233);
const introGreen = Color(0xFF2FCB6B);

Widget _lines(int count, double width) => SizedBox(
      width: width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < count; i++)
            Container(
              height: 2.4,
              width: i == count - 1 ? width * 0.6 : width,
              margin: const EdgeInsets.only(bottom: 3.6),
              color: const Color(0xFF9A9A9A),
            ),
        ],
      ),
    );

Widget _picture(double width, double height) => Container(
      width: width,
      height: height,
      color: const Color(0xFF6FC3FF),
      child: CustomPaint(painter: _HillsPainter()),
    );

class _HillsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawCircle(Offset(s.width * 0.75, s.height * 0.3), s.height * 0.13,
        Paint()..color = introGold);
    final hill = Path()
      ..moveTo(0, s.height)
      ..lineTo(0, s.height * 0.7)
      ..quadraticBezierTo(
          s.width * 0.3, s.height * 0.3, s.width * 0.6, s.height * 0.75)
      ..quadraticBezierTo(
          s.width * 0.8, s.height * 0.55, s.width, s.height * 0.7)
      ..lineTo(s.width, s.height)
      ..close();
    canvas.drawPath(hill, Paint()..color = introGreen);
  }

  @override
  bool shouldRepaint(_HillsPainter old) => false;
}

enum PaperSide { cover, insideRight, insideLeft }

// صفحة من الجريدة بعناوين تجريبية
class NewsPage extends StatelessWidget {
  const NewsPage(this.side, {super.key});
  final PaperSide side;

  Widget _head(String text, [double size = 12, Color color = _ink]) => Text(
      text,
      textAlign: TextAlign.center,
      style: introText(size, color, FontWeight.w900));

  Widget _columns(int lines) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [_lines(lines, 63), _lines(lines, 63)],
      );

  @override
  Widget build(BuildContext context) {
    final content = switch (side) {
      PaperSide.cover => [
          Container(
            width: double.infinity,
            color: const Color(0xFFD7263D),
            child: _head('صحيفة الصباح', 17, Colors.white),
          ),
          Container(height: 2, color: introGold),
          const SizedBox(height: 2),
          Text('عدد تجريبي',
              style: introText(7, const Color(0xFF555555))),
          _head('الإبداع يفتح صفحة جديدة'),
          const SizedBox(height: 4),
          _picture(134, 66),
          const SizedBox(height: 6),
          _columns(8),
        ],
      PaperSide.insideRight => [
          _head('ثقافة وفنون', 9, introPurple),
          Container(height: 2, color: introPurple),
          _head('معرض للتصميم يجذب الزوار', 11),
          const SizedBox(height: 4),
          _picture(134, 54),
          const SizedBox(height: 6),
          _columns(12),
        ],
      PaperSide.insideLeft => [
          _head('مجتمع', 9, const Color(0xFF0B63D6)),
          Container(height: 2, color: const Color(0xFF0B63D6)),
          _head('شباب يصنعون أفكارهم', 11),
          const SizedBox(height: 4),
          _columns(7),
          const SizedBox(height: 4),
          _picture(134, 50),
          const SizedBox(height: 6),
          _columns(6),
        ],
    };
    return Container(
      width: paperSize.width,
      height: paperSize.height,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: side == PaperSide.insideRight
              ? Alignment.centerLeft
              : Alignment.centerRight,
          end: side == PaperSide.insideRight
              ? Alignment.centerRight
              : Alignment.centerLeft,
          colors: const [
            Color(0xFFD8CDBD),
            Color(0xFFFFFCF5),
            Color(0xFFF4EDE0)
          ],
          stops: const [0, 0.16, 1],
        ),
      ),
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topCenter,
          maxHeight: double.infinity,
          child: Column(mainAxisSize: MainAxisSize.min, children: content),
        ),
      ),
    );
  }
}

// العلامة: قلم داخل مربع ناعم
class StudioMark extends StatelessWidget {
  const StudioMark({super.key, this.size = 76});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(size * 0.28),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [introBlue, introPurple, introPink],
          ),
          boxShadow: [
            BoxShadow(
                color: introPurple.withValues(alpha: 0.6),
                blurRadius: size * 0.35),
          ],
        ),
        child: Icon(Icons.design_services_outlined,
            size: size * 0.56, color: Colors.white),
      );
}

class CardFace extends StatelessWidget {
  const CardFace({super.key, required this.front});
  final bool front;

  @override
  Widget build(BuildContext context) => Container(
        width: cardSize.width,
        height: cardSize.height,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: front
                ? const [Color(0xFF5B21D6), Color(0xFF1B1446)]
                : const [Color(0xFFFFFFFF), Color(0xFFFFE7F3)],
          ),
          border: Border.all(color: introGold, width: 0.8),
          boxShadow: const [
            BoxShadow(
                color: Color(0x807B2FF7),
                blurRadius: 18,
                offset: Offset(0, 8)),
          ],
        ),
        child: front
            ? Row(
                textDirection: TextDirection.rtl,
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('اسمك هنا',
                            style: introText(22, Colors.white, FontWeight.w800)),
                        Text('مصمم إبداعي',
                            style: introText(11, introGold)),
                        const SizedBox(height: 8),
                        Container(width: 44, height: 2, color: introPink),
                        const SizedBox(height: 8),
                        Text('0900 000 000',
                            textDirection: TextDirection.ltr,
                            style: introText(10, const Color(0xFFD6CCFF))),
                      ],
                    ),
                  ),
                  const StudioMark(size: 54),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.design_services_outlined,
                      size: 42, color: introPink),
                  const SizedBox(height: 6),
                  Text('استوديو الإبداع',
                      style: introText(18, const Color(0xFF3A12B8), FontWeight.w900)),
                ],
              ),
      );
}

// حدود الشخصية داخل الصورة
Path personPath(Size s) {
  final w = s.width, h = s.height;
  return Path()
    ..moveTo(w * 0.12, h)
    ..cubicTo(w * 0.14, h * 0.76, w * 0.28, h * 0.68, w * 0.41, h * 0.64)
    ..lineTo(w * 0.41, h * 0.57)
    ..cubicTo(w * 0.29, h * 0.50, w * 0.25, h * 0.36, w * 0.29, h * 0.25)
    ..cubicTo(w * 0.33, h * 0.11, w * 0.67, h * 0.11, w * 0.71, h * 0.25)
    ..cubicTo(w * 0.75, h * 0.36, w * 0.71, h * 0.50, w * 0.59, h * 0.57)
    ..lineTo(w * 0.59, h * 0.64)
    ..cubicTo(w * 0.72, h * 0.68, w * 0.86, h * 0.76, w * 0.88, h)
    ..close();
}

// مشهد القص: select رسم التحديد، cut اختفاء الخلفية، done علامة النجاح
class CutoutPainter extends CustomPainter {
  CutoutPainter(this.select, this.cut, this.done);
  final double select, cut, done;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = Offset.zero & size;
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(frame, const Radius.circular(12)));
    // شبكة الشفافية
    final light = Paint()..color = const Color(0xFF5A5A5A);
    final dark = Paint()..color = const Color(0xFF3C3C3C);
    canvas.drawRect(frame, dark);
    const cell = 12.5;
    for (var x = 0; x * cell < size.width; x++) {
      for (var y = 0; y * cell < size.height; y++) {
        if ((x + y).isEven) {
          canvas.drawRect(
              Rect.fromLTWH(x * cell, y * cell, cell, cell), light);
        }
      }
    }
    // خلفية الصورة الأصلية تنسحب من الأعلى للأسفل
    if (cut < 1) {
      canvas.save();
      canvas.clipRect(
          Rect.fromLTRB(0, size.height * cut, size.width, size.height));
      canvas.drawRect(
          frame,
          Paint()
            ..shader = ui.Gradient.linear(Offset.zero,
                Offset(0, size.height), const [
              Color(0xFFFF9A5A),
              Color(0xFF6FC3FF),
            ]));
      _HillsPainter().paint(canvas, size);
      canvas.restore();
      if (cut > 0) {
        canvas.drawRect(
            Rect.fromLTWH(0, size.height * cut - 1.5, size.width, 3),
            Paint()..color = Colors.white);
      }
    }
    final person = personPath(size);
    if (cut > 0) {
      canvas.drawShadow(person, Colors.black, 10 * cut, true);
    }
    // القميص ثم الوجه والرقبة بلون البشرة
    canvas.drawPath(
        person,
        Paint()
          ..shader = ui.Gradient.linear(Offset(0, size.height * 0.6),
              Offset(size.width, size.height), const [
            Color(0xFF17B8B0),
            Color(0xFF0A4F7A),
          ]));
    canvas.save();
    canvas.clipPath(person);
    canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, size.height * 0.645),
        Paint()
          ..shader = ui.Gradient.radial(
              Offset(size.width * 0.42, size.height * 0.28),
              size.height * 0.45, const [
            Color(0xFFD99A6C),
            Color(0xFF8A5636),
          ]));
    canvas.restore();
    _portrait(canvas, size);
    if (done > 0) {
      // لمعة تمر على الشخصية
      canvas.save();
      canvas.clipPath(person);
      final x = -60 + (size.width + 120) * done;
      canvas.drawRect(
          Rect.fromLTWH(x - 25, 0, 50, size.height),
          Paint()
            ..shader = ui.Gradient.linear(Offset(x - 25, 0), Offset(x + 25, 0), [
              const Color(0x00FFFFFF),
              const Color(0x88FFFFFF),
              const Color(0x00FFFFFF),
            ], [
              0,
              0.5,
              1
            ]));
      canvas.restore();
    }
    canvas.restore();
    if (select > 0) _selection(canvas, size, person);
  }

  // ملامح بسيطة: شعر وحاجبان وعينان وفم وياقة
  void _portrait(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final hair = Path()
      ..moveTo(w * 0.29, h * 0.31)
      ..cubicTo(w * 0.27, h * 0.10, w * 0.73, h * 0.10, w * 0.71, h * 0.31)
      ..cubicTo(w * 0.66, h * 0.22, w * 0.58, h * 0.20, w * 0.50, h * 0.215)
      ..cubicTo(w * 0.40, h * 0.23, w * 0.33, h * 0.23, w * 0.29, h * 0.31)
      ..close();
    canvas.drawPath(hair, Paint()..color = const Color(0xFF23140D));
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..color = const Color(0xFF3A3A3A);
    for (final x in [0.41, 0.59]) {
      canvas.drawLine(Offset(w * (x - 0.045), h * 0.315),
          Offset(w * (x + 0.045), h * 0.315), line);
      canvas.drawCircle(Offset(w * x, h * 0.35), 3,
          Paint()..color = const Color(0xFF222222));
    }
    canvas.drawPath(
        Path()
          ..moveTo(w * 0.50, h * 0.36)
          ..lineTo(w * 0.485, h * 0.42)
          ..lineTo(w * 0.51, h * 0.425),
        line..strokeWidth = 1.6);
    canvas.drawPath(
        Path()
          ..moveTo(w * 0.43, h * 0.47)
          ..quadraticBezierTo(w * 0.50, h * 0.505, w * 0.57, h * 0.47),
        line..strokeWidth = 2.4);
    final collar = Path()
      ..moveTo(w * 0.40, h * 0.645)
      ..lineTo(w * 0.50, h * 0.79)
      ..lineTo(w * 0.60, h * 0.645)
      ..lineTo(w * 0.59, h * 0.62)
      ..lineTo(w * 0.50, h * 0.70)
      ..lineTo(w * 0.41, h * 0.62)
      ..close();
    canvas.drawPath(collar, Paint()..color = const Color(0xFFE8E8E8));
  }

  void _selection(Canvas canvas, Size size, Path person) {
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..color = introGold;
    final shade = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..color = Colors.black54;
    for (final m in person.computeMetrics()) {
      final end = m.length * select;
      for (var d = 0.0; d < end; d += 11) {
        final part = m.extractPath(d, min(d + 7, end));
        canvas.drawPath(part, shade);
        canvas.drawPath(part, dash);
      }
      final tip = m.getTangentForOffset(end.clamp(0, m.length))?.position;
      if (tip != null && select < 1) {
        canvas.drawCircle(tip, 6, Paint()..color = Colors.white);
        canvas.drawCircle(tip, 10, dash);
      }
    }
    // مقابض الإطار
    final box = person.getBounds().inflate(5);
    for (final corner in [
      box.topLeft,
      box.topRight,
      box.bottomLeft,
      box.bottomRight
    ]) {
      final handle = Rect.fromCircle(center: corner, radius: 4);
      canvas.drawRect(handle, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(CutoutPainter old) =>
      old.select != select || old.cut != cut || old.done != done;
}

// شعاع الضوء والغبار الخفيف
class BeamPainter extends CustomPainter {
  BeamPainter(this.strength, this.sway);
  final double strength, sway;

  @override
  void paint(Canvas canvas, Size size) {
    if (strength <= 0) return;
    final top = Offset(size.width * (0.82 + sway * 0.06), -30);
    final beam = Path()
      ..moveTo(top.dx - 14, top.dy)
      ..lineTo(top.dx + 18, top.dy)
      ..lineTo(size.width * 0.72, size.height * 0.78)
      ..lineTo(size.width * 0.02, size.height * 0.62)
      ..close();
    canvas.drawPath(
        beam,
        Paint()
          ..shader = ui.Gradient.linear(
              top, Offset(size.width * 0.3, size.height * 0.7), [
            const Color(0xFFB79CFF).withValues(alpha: 0.38 * strength),
            introBlue.withValues(alpha: 0),
          ]));
    final floor = Offset(size.width / 2, size.height * 0.5);
    canvas.drawCircle(
        floor,
        size.width * 0.75,
        Paint()
          ..shader = ui.Gradient.radial(floor, size.width * 0.75, [
            introPurple.withValues(alpha: 0.30 * strength),
            introPurple.withValues(alpha: 0),
          ]));
  }

  @override
  bool shouldRepaint(BeamPainter old) =>
      old.strength != strength || old.sway != sway;
}

// ───── الكروت المتساقطة ─────

class FallingCard {
  const FallingCard(this.x, this.offset, this.speed, this.width, this.style,
      this.phase, this.spin);
  final double x, offset, speed, width, phase, spin;
  final int style;

  // يبدأ فوق الشاشة وينزل، ثم يعود من الأعلى
  double y(double ms, double height) {
    const margin = 140.0; // أكبر من نصف ارتفاع أكبر كرت
    var y = ms / 1000 * speed - offset;
    if (y > height + margin) {
      y = -margin + (y - height - margin) % (height + margin * 2);
    }
    return y;
  }
}

List<FallingCard> fallingCards(int count, int seed,
    {double small = 46, double big = 76}) {
  final r = Random(seed);
  return [
    for (var i = 0; i < count; i++)
      FallingCard(
        // موزعة على عرض الشاشة كله
        (i + r.nextDouble()) / count,
        20 + r.nextDouble() * 420,
        190 + r.nextDouble() * 230,
        small + r.nextDouble() * (big - small),
        r.nextInt(6),
        r.nextDouble() * pi * 2,
        1.2 + r.nextDouble() * 2.2,
      ),
  ];
}

const _fallColors = <(Color, Color)>[
  (Color(0xFF7B2FF7), Color(0xFF3A12B8)),
  (Color(0xFFFF2F9A), Color(0xFFC4006A)),
  (Color(0xFF1EB5FF), Color(0xFF0B63D6)),
  (Color(0xFFFFB020), Color(0xFFF26B00)),
  (Color(0xFF5BD35B), Color(0xFF1E9E3A)),
  (Color(0xFF17B8B0), Color(0xFF077C86)),
];

class FallingCardsPainter extends CustomPainter {
  FallingCardsPainter(this.cards, this.ms, this.strength);
  final List<FallingCard> cards;
  final double ms, strength;

  @override
  void paint(Canvas canvas, Size size) {
    if (strength <= 0.01) return;
    for (final c in cards) {
      final t = ms / 1000;
      final h = c.width * 1.4;
      final rect = Rect.fromCenter(
          center: Offset.zero, width: c.width, height: h);
      final flip = cos(c.phase + t * c.spin);
      canvas.save();
      canvas.translate(c.x * size.width + sin(c.phase + t * 2) * 14,
          c.y(ms, size.height));
      canvas.rotate(sin(c.phase + t * c.spin * 0.6) * 0.6);
      // تقلّب الكرت حول محوره
      canvas.scale(flip.abs().clamp(0.12, 1.0), 1);
      final colors = _fallColors[c.style];
      final back = flip < 0;
      final shape = RRect.fromRectAndRadius(
          rect, Radius.circular(c.width * 0.12));
      canvas.drawRRect(
          shape,
          Paint()
            ..shader = ui.Gradient.linear(rect.topLeft, rect.bottomRight, [
              (back ? Colors.white : colors.$1).withValues(alpha: strength),
              (back ? const Color(0xFFDDD6F3) : colors.$2)
                  .withValues(alpha: strength),
            ]));
      // تفاصيل بسيطة: صورة وسطران
      final detail = Paint()
        ..color = (back ? colors.$1 : Colors.white)
            .withValues(alpha: strength * 0.85);
      canvas.drawCircle(Offset(0, -h * 0.18), c.width * 0.18, detail);
      for (var i = 0; i < 2; i++) {
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                Rect.fromCenter(
                    center: Offset(0, h * (0.14 + i * 0.14)),
                    width: c.width * (i == 0 ? 0.64 : 0.42),
                    height: c.width * 0.07),
                Radius.circular(c.width * 0.04)),
            detail);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(FallingCardsPainter old) =>
      old.ms != ms || old.strength != strength;
}
