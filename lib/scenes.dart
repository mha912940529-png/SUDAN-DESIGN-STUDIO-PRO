import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

// صور توضيحية مرسومة لقوالب الصحف، يستبدلها المستخدم بصوره بضغطة
const sceneNames = <String, String>{
  'parliament': 'مبنى حكومي',
  'conference': 'مؤتمر صحفي',
  'football': 'مباراة كرة قدم',
  'trophy': 'تتويج',
  'nile': 'غروب على النيل',
  'pyramids': 'أهرامات وصحراء',
  'city': 'مدينة حديثة',
  'oldtown': 'مدينة قديمة',
  'market': 'سوق شعبي',
  'theater': 'مسرح',
  'books': 'مكتبة وكتب',
  'school': 'احتفال مدرسي',
  'graduation': 'تخريج',
  'portrait': 'صورة شخصية',
  'mountains': 'طبيعة وجبال',
  'sea': 'ميناء وبحر',
};

void paintScene(Canvas canvas, Size size, String name, [int seed = 0]) {
  final w = size.width, h = size.height;
  final random = Random(name.hashCode % 9973 + seed);
  Paint fill(int color) => Paint()..color = Color(color);
  void sky(int top, int bottom) => canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = ui.Gradient.linear(
            Offset.zero, Offset(0, h), [Color(top), Color(bottom)]));
  void rect(double x, double y, double rw, double rh, int color) =>
      canvas.drawRect(Rect.fromLTWH(x * w, y * h, rw * w, rh * h), fill(color));
  void circle(double x, double y, double r, int color) =>
      canvas.drawCircle(Offset(x * w, y * h), r * h, fill(color));
  void poly(List<double> p, int color) {
    final path = Path()..moveTo(p[0] * w, p[1] * h);
    for (var i = 2; i < p.length; i += 2) {
      path.lineTo(p[i] * w, p[i + 1] * h);
    }
    canvas.drawPath(path..close(), fill(color));
  }

  // شخص: رأس وكتفان، القدمان عند y
  void person(double x, double y, double tall, int shirt,
      [int skin = 0xFF8D5A3B]) {
    final t = tall * h;
    final c = Offset(x * w, y * h);
    canvas
      ..drawRRect(
          RRect.fromRectAndCorners(
              Rect.fromLTWH(c.dx - t * 0.19, c.dy - t * 0.66, t * 0.38, t * 0.66),
              topLeft: Radius.circular(t * 0.19),
              topRight: Radius.circular(t * 0.19)),
          fill(shirt))
      ..drawCircle(Offset(c.dx, c.dy - t * 0.83), t * 0.155, fill(skin));
  }

  void crowd(double y, double tall, List<int> shirts, int count) {
    for (var i = 0; i < count; i++) {
      person((i + 0.5) / count, y + random.nextDouble() * 0.03, tall,
          shirts[random.nextInt(shirts.length)],
          const [0xFF8D5A3B, 0xFF6B4226, 0xFFC68A62, 0xFFE0B08A]
              [random.nextInt(4)]);
    }
  }

  void palm(double x, double y, double tall) {
    final base = Offset(x * w, y * h), t = tall * h;
    final top = base + Offset(t * 0.1, -t);
    canvas.drawPath(
        Path()
          ..moveTo(base.dx, base.dy)
          ..quadraticBezierTo(base.dx - t * 0.04, base.dy - t * 0.5, top.dx, top.dy),
        Paint()
          ..color = const Color(0xFF2E1E12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = t * 0.06);
    for (var i = 0; i < 7; i++) {
      final a = -pi + i * pi / 6;
      final end = top + Offset(cos(a) * t * 0.42, sin(a) * t * 0.22 + t * 0.12);
      canvas.drawPath(
          Path()
            ..moveTo(top.dx, top.dy)
            ..quadraticBezierTo((top.dx + end.dx) / 2,
                min(top.dy, end.dy) - t * 0.16, end.dx, end.dy),
          Paint()
            ..color = const Color(0xFF1F4D2B)
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = t * 0.045);
    }
  }

  void windows(double x, double y, double bw, double bh, int color) {
    for (var row = 0.04; row < bh - 0.04; row += 0.07) {
      for (var col = 0.012; col < bw - 0.02; col += 0.028) {
        rect(x + col, y + row, 0.014, 0.035, color);
      }
    }
  }

  canvas.save();
  canvas.clipRect(Offset.zero & size);
  switch (name) {
    case 'parliament':
      sky(0xFF6FA8DC, 0xFFDCEBF7);
      rect(0.14, 0.45, 0.72, 0.35, 0xFFE9DFC9);
      poly([0.34, 0.45, 0.5, 0.29, 0.66, 0.45], 0xFFD9CCB0);
      canvas.drawArc(
          Rect.fromCenter(
              center: Offset(w * 0.5, h * 0.31), width: w * 0.18, height: h * 0.28),
          pi,
          pi,
          true,
          fill(0xFFB89B5E));
      rect(0.497, 0.06, 0.006, 0.12, 0xFF555555);
      rect(0.503, 0.06, 0.06, 0.05, 0xFFB03A2E);
      for (var i = 0; i < 10; i++) {
        rect(0.17 + i * 0.07, 0.5, 0.028, 0.27, 0xFFFAF4E6);
      }
      rect(0.1, 0.8, 0.8, 0.04, 0xFFC7B999);
      rect(0, 0.84, 1, 0.16, 0xFF7C8F5A);
      poly([0.42, 0.84, 0.58, 0.84, 0.72, 1, 0.28, 1], 0xFFBFB6A3);
      palm(0.07, 0.86, 0.45);
      palm(0.92, 0.86, 0.4);
    case 'conference':
      sky(0xFF1F3A5F, 0xFF3C5A80);
      for (var i = 0; i < 4; i++) {
        rect(0.06 + i * 0.245, 0.06, 0.16, 0.3, 0xFF2B4A73);
        circle(0.14 + i * 0.245, 0.18, 0.06, 0xFFC9A227);
      }
      for (final (x, c) in const [
        (0.22, 0xFF222222),
        (0.5, 0xFF0B1F3A),
        (0.78, 0xFF3A3A3A)
      ]) {
        person(x, 0.78, 0.52, c);
      }
      rect(0.04, 0.66, 0.92, 0.2, 0xFF6B4226);
      rect(0.04, 0.66, 0.92, 0.03, 0xFF8B5A33);
      for (var i = 0; i < 6; i++) {
        rect(0.3 + i * 0.08, 0.56, 0.005, 0.11, 0xFF111111);
        circle(0.3025 + i * 0.08, 0.555, 0.025, 0xFF222222);
      }
      crowd(1.12, 0.3, const [0xFF15243B, 0xFF101820], 9);
    case 'football':
      sky(0xFF0B1A33, 0xFF244A7C);
      for (final x in [0.08, 0.92]) {
        rect(x - 0.004, 0.06, 0.008, 0.3, 0xFF8899AA);
        circle(x, 0.07, 0.11, 0x44FFFFFF);
        circle(x, 0.07, 0.04, 0xFFFFF6C8);
      }
      rect(0, 0.28, 1, 0.24, 0xFF26324A);
      for (var i = 0; i < 260; i++) {
        circle(random.nextDouble(), 0.3 + random.nextDouble() * 0.2, 0.012,
            const [0xFFE74C3C, 0xFFF1C40F, 0xFFECF0F1, 0xFF3498DB]
                [random.nextInt(4)]);
      }
      for (var i = 0; i < 6; i++) {
        rect(0, 0.52 + i * 0.08, 1, 0.08, i.isEven ? 0xFF2E8B45 : 0xFF276F39);
      }
      final white = Paint()
        ..color = Colors.white70
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(1, h * 0.006);
      canvas
        ..drawOval(
            Rect.fromCenter(
                center: Offset(w * 0.5, h * 0.82), width: w * 0.36, height: h * 0.2),
            white)
        ..drawLine(Offset(w * 0.5, h * 0.52), Offset(w * 0.5, h), white);
      person(0.33, 0.9, 0.4, 0xFFC0392B, 0xFF6B4226);
      person(0.67, 0.86, 0.38, 0xFFF4F4F4, 0xFFC68A62);
      circle(0.46, 0.89, 0.045, 0xFFFFFFFF);
      circle(0.46, 0.89, 0.018, 0xFF222222);
    case 'trophy':
      sky(0xFF3B1466, 0xFF8E44AD);
      for (var i = 0; i < 140; i++) {
        rect(random.nextDouble(), random.nextDouble() * 0.9, 0.012, 0.02,
            const [0xFFF1C40F, 0xFFE74C3C, 0xFF2ECC71, 0xFFFFFFFF]
                [random.nextInt(4)]);
      }
      poly([0.38, 0.16, 0.62, 0.16, 0.57, 0.46, 0.43, 0.46], 0xFFF2C94C);
      rect(0.485, 0.45, 0.03, 0.14, 0xFFD4A72C);
      rect(0.43, 0.57, 0.14, 0.06, 0xFFB8871F);
      crowd(1.02, 0.42, const [0xFFC0392B, 0xFFE74C3C, 0xFF922B21], 7);
    case 'nile':
      sky(0xFFF39C4A, 0xFFFCE0A8);
      circle(0.68, 0.4, 0.13, 0xFFFFF1C1);
      poly([0, 0.55, 0.2, 0.5, 0.45, 0.56, 0.75, 0.49, 1, 0.55, 1, 0.62, 0, 0.62],
          0xFF5E5134);
      rect(0, 0.6, 1, 0.4, 0xFF2F6E8E);
      for (var i = 0; i < 40; i++) {
        rect(random.nextDouble(), 0.62 + random.nextDouble() * 0.36, 0.07, 0.006,
            i.isEven ? 0x66FCE0A8 : 0x55FFFFFF);
      }
      poly([0.3, 0.74, 0.56, 0.74, 0.51, 0.8, 0.35, 0.8], 0xFF3A2414);
      poly([0.43, 0.38, 0.43, 0.72, 0.56, 0.72], 0xFFFDF6E3);
      palm(0.1, 0.66, 0.46);
      palm(0.2, 0.64, 0.32);
      palm(0.9, 0.66, 0.4);
    case 'pyramids':
      sky(0xFF4F9BD9, 0xFFF6DCA8);
      circle(0.16, 0.2, 0.08, 0xFFFFF4CC);
      for (final (x, top, half) in const [
        (0.2, 0.34, 0.1),
        (0.42, 0.22, 0.13),
        (0.66, 0.3, 0.11),
        (0.85, 0.42, 0.08)
      ]) {
        poly([x - half, 0.74, x, top, x, 0.74], 0xFFC08A4A);
        poly([x, top, x + half, 0.74, x, 0.74], 0xFF8F5F30);
      }
      poly([0, 0.74, 0.3, 0.7, 0.62, 0.76, 1, 0.71, 1, 1, 0, 1], 0xFFE0B066);
      poly([0, 0.9, 0.45, 0.83, 1, 0.92, 1, 1, 0, 1], 0xFFCF9A50);
    case 'city':
      sky(0xFF8EC5FC, 0xFFEAF4FF);
      for (var x = 0.0; x < 1; x += 0.11) {
        final tall = 0.25 + random.nextDouble() * 0.45;
        final color = const [0xFF34495E, 0xFF4A6178, 0xFF5D7A96]
            [random.nextInt(3)];
        rect(x, 0.82 - tall, 0.095, tall, color);
        windows(x, 0.82 - tall, 0.095, tall, 0xFFCFE6FA);
      }
      rect(0, 0.82, 1, 0.18, 0xFF3B3F45);
      for (var i = 0; i < 8; i++) {
        rect(i * 0.13 + 0.02, 0.9, 0.07, 0.012, 0xFFF4D03F);
      }
    case 'oldtown':
      sky(0xFF7FB3D5, 0xFFFDEBD0);
      for (var x = 0.0; x < 1; x += 0.16) {
        final tall = 0.28 + random.nextDouble() * 0.18;
        final color = const [0xFFD98E5A, 0xFFE8C07D, 0xFFC9705A, 0xFFEFD9B4]
            [random.nextInt(4)];
        rect(x, 0.82 - tall, 0.155, tall, color);
        poly([x - 0.005, 0.82 - tall, x + 0.078, 0.72 - tall, x + 0.16, 0.82 - tall],
            0xFF8E4432);
        windows(x + 0.015, 0.82 - tall + 0.02, 0.13, tall - 0.04, 0xFF4A3A2A);
      }
      rect(0.47, 0.18, 0.06, 0.64, 0xFFF4E4C1);
      poly([0.46, 0.18, 0.5, 0.04, 0.54, 0.18], 0xFF2E6B5E);
      circle(0.5, 0.26, 0.035, 0xFFFFFFFF);
      rect(0, 0.82, 1, 0.18, 0xFF9C8B75);
    case 'market':
      sky(0xFFAED6F1, 0xFFFDF2E9);
      for (var i = 0; i < 4; i++) {
        final x = 0.02 + i * 0.247;
        final color = const [0xFFC0392B, 0xFF1E8449, 0xFF2471A3, 0xFFD68910][i];
        rect(x, 0.3, 0.22, 0.5, 0xFFCDA678);
        for (var s = 0; s < 6; s++) {
          poly([
            x + s * 0.037, 0.22,
            x + (s + 1) * 0.037, 0.22,
            x + (s + 1) * 0.037, 0.36,
            x + s * 0.037 + 0.018, 0.4,
            x + s * 0.037, 0.36,
          ], s.isEven ? color : 0xFFFDFEFE);
        }
        for (var f = 0; f < 26; f++) {
          circle(x + 0.015 + random.nextDouble() * 0.19,
              0.62 + random.nextDouble() * 0.08, 0.022,
              const [0xFFE67E22, 0xFFC0392B, 0xFF27AE60, 0xFFF1C40F]
                  [random.nextInt(4)]);
        }
        rect(x, 0.69, 0.22, 0.11, 0xFF7E5A38);
      }
      rect(0, 0.8, 1, 0.2, 0xFFB59B7A);
      crowd(1.02, 0.34, const [0xFFF4F4F4, 0xFF2E86C1, 0xFF7D3C98, 0xFF117A65], 7);
    case 'theater':
      sky(0xFF1B0F0F, 0xFF3A1C1C);
      poly([0.4, 0, 0.6, 0, 0.82, 0.8, 0.18, 0.8], 0x33FFF3C4);
      for (var i = 0; i < 5; i++) {
        rect(i * 0.035, 0, 0.02, 0.86, 0xFF8E1B1B);
        rect(0.02 + i * 0.035, 0, 0.018, 0.86, 0xFFB22222);
        rect(0.96 - i * 0.035, 0, 0.02, 0.86, 0xFF8E1B1B);
        rect(0.94 - i * 0.035, 0, 0.018, 0.86, 0xFFB22222);
      }
      rect(0, 0, 1, 0.1, 0xFF7B1414);
      rect(0.1, 0.76, 0.8, 0.1, 0xFF6E4C2E);
      person(0.4, 0.77, 0.42, 0xFFF5F5F5, 0xFF6B4226);
      person(0.6, 0.77, 0.4, 0xFF1F618D, 0xFFC68A62);
      crowd(1.1, 0.28, const [0xFF0E0A0A, 0xFF181010], 10);
    case 'books':
      sky(0xFF4E342E, 0xFF795548);
      for (var shelf = 0; shelf < 3; shelf++) {
        final base = 0.3 + shelf * 0.3;
        var x = 0.02;
        while (x < 0.96) {
          final bw = 0.018 + random.nextDouble() * 0.025;
          final bh = 0.17 + random.nextDouble() * 0.09;
          rect(x, base - bh, bw, bh,
              const [0xFFB03A2E, 0xFF1F618D, 0xFF196F3D, 0xFFD4AC0D, 0xFFEDE0C8, 0xFF6C3483]
                  [random.nextInt(6)]);
          rect(x, base - bh + 0.03, bw, 0.012, 0x88FFFFFF);
          x += bw + 0.004;
        }
        rect(0, base, 1, 0.03, 0xFF3E2723);
      }
    case 'school':
      sky(0xFF5DADE2, 0xFFD6EAF8);
      rect(0.18, 0.34, 0.64, 0.4, 0xFFF5E6C8);
      poly([0.15, 0.34, 0.5, 0.16, 0.85, 0.34], 0xFFB9553F);
      windows(0.2, 0.38, 0.25, 0.3, 0xFF5D8AA8);
      windows(0.57, 0.38, 0.25, 0.3, 0xFF5D8AA8);
      rect(0.455, 0.52, 0.09, 0.22, 0xFF7B4B2A);
      final flags = const [0xFFE74C3C, 0xFFF1C40F, 0xFF27AE60, 0xFF8E44AD];
      for (var i = 0; i < 20; i++) {
        final x = i / 20;
        final y = 0.03 + sin(x * pi * 2).abs() * 0.07;
        poly([x, y, x + 0.045, y, x + 0.022, y + 0.09], flags[i % 4]);
      }
      for (final (x, y, c) in const [
        (0.07, 0.34, 0xFFE74C3C),
        (0.11, 0.46, 0xFFF1C40F),
        (0.92, 0.36, 0xFF27AE60),
        (0.88, 0.49, 0xFF8E44AD)
      ]) {
        rect(x - 0.001, y, 0.002, 0.3, 0xFF666666);
        circle(x, y, 0.07, c);
      }
      rect(0, 0.74, 1, 0.26, 0xFFC8A97E);
      crowd(0.95, 0.3, const [0xFFFFFFFF, 0xFFAED6F1], 12);
      crowd(1.06, 0.32, const [0xFF1F618D, 0xFFFFFFFF], 9);
    case 'graduation':
      sky(0xFF0E2A47, 0xFF23527C);
      for (var i = 0; i < 60; i++) {
        circle(random.nextDouble(), random.nextDouble() * 0.45, 0.009, 0xFFF4D03F);
      }
      rect(0, 0.78, 1, 0.22, 0xFF5B3A29);
      for (var i = 0; i < 5; i++) {
        final x = 0.13 + i * 0.185;
        person(x, 0.92, 0.55, 0xFF111111,
            const [0xFF8D5A3B, 0xFF6B4226, 0xFFC68A62][i % 3]);
        final top = 0.92 - 0.55 * 0.985;
        poly([x - 0.07, top, x, top - 0.05, x + 0.07, top, x, top + 0.05],
            0xFF000000);
        rect(x + 0.04, top, 0.004, 0.09, 0xFFF4D03F);
        rect(x - 0.03, 0.66, 0.06, 0.03, 0xFFFDFEFE);
      }
    case 'portrait':
      final back = const [
        (0xFF5D6D7E, 0xFFD5D8DC),
        (0xFF117864, 0xFFD1F2EB),
        (0xFF7B5E57, 0xFFEFE0DA),
        (0xFF34495E, 0xFFAEB6BF)
      ][seed % 4];
      sky(back.$1, back.$2);
      final skin = const [0xFF8D5A3B, 0xFFC68A62, 0xFF6B4226, 0xFFE0B08A][seed % 4];
      final suit = const [0xFF1B2631, 0xFF4A235A, 0xFF0E3D2F, 0xFF333333][seed % 4];
      final m = min(w, h);
      final cx = w / 2;
      canvas
        ..drawOval(
            Rect.fromCenter(center: Offset(cx, h * 1.04), width: m * 1.05, height: m * 0.9),
            fill(suit))
        ..drawRect(
            Rect.fromCenter(center: Offset(cx, h - m * 0.45), width: m * 0.18, height: m * 0.22),
            fill(skin))
        ..drawPath(
            Path()
              ..moveTo(cx - m * 0.13, h - m * 0.42)
              ..lineTo(cx, h - m * 0.18)
              ..lineTo(cx + m * 0.13, h - m * 0.42)
              ..close(),
            fill(0xFFFDFEFE))
        ..drawOval(
            Rect.fromCenter(center: Offset(cx, h - m * 0.66), width: m * 0.38, height: m * 0.46),
            fill(skin))
        ..drawArc(
            Rect.fromCenter(center: Offset(cx, h - m * 0.73), width: m * 0.42, height: m * 0.36),
            pi,
            pi,
            true,
            fill(seed % 2 == 0 ? 0xFF1A120B : 0xFFF4F6F7));
    case 'mountains':
      sky(0xFF76B7E8, 0xFFE8F6FF);
      circle(0.8, 0.18, 0.09, 0xFFFFF1B8);
      poly([0, 0.75, 0.27, 0.28, 0.55, 0.75], 0xFF6C7A89);
      poly([0.21, 0.385, 0.27, 0.28, 0.335, 0.39], 0xFFFFFFFF);
      poly([0.3, 0.75, 0.66, 0.2, 1, 0.75], 0xFF52616E);
      poly([0.595, 0.3, 0.66, 0.2, 0.73, 0.31], 0xFFFFFFFF);
      poly([0, 0.68, 0.35, 0.62, 0.7, 0.72, 1, 0.64, 1, 1, 0, 1], 0xFF4E8A4A);
      for (var i = 0; i < 26; i++) {
        final x = random.nextDouble(), y = 0.75 + random.nextDouble() * 0.2;
        poly([x - 0.022, y, x, y - 0.11, x + 0.022, y], 0xFF2E5D34);
      }
    case 'sea':
      sky(0xFF5DADE2, 0xFFFDEBD0);
      rect(0, 0.6, 1, 0.4, 0xFF1F6F8B);
      for (var i = 0; i < 40; i++) {
        rect(random.nextDouble(), 0.63 + random.nextDouble() * 0.35, 0.06, 0.006,
            0x55FFFFFF);
      }
      poly([0.16, 0.58, 0.7, 0.58, 0.64, 0.72, 0.22, 0.72], 0xFF922B21);
      rect(0.24, 0.46, 0.3, 0.12, 0xFFF4F6F7);
      windows(0.25, 0.46, 0.28, 0.12, 0xFF2C3E50);
      rect(0.42, 0.34, 0.05, 0.12, 0xFF2C3E50);
      rect(0.82, 0.24, 0.015, 0.38, 0xFFD68910);
      rect(0.68, 0.24, 0.22, 0.02, 0xFFD68910);
      rect(0.71, 0.26, 0.004, 0.14, 0xFF444444);
      rect(0.685, 0.4, 0.055, 0.07, 0xFF1E8449);
    default:
      sky(0xFFBBBBBB, 0xFFE5E5E5);
  }
  canvas.restore();
}

class ScenePainter extends CustomPainter {
  ScenePainter(this.name, [this.seed = 0]);
  final String name;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) => paintScene(canvas, size, name, seed);

  @override
  bool shouldRepaint(ScenePainter old) => old.name != name || old.seed != seed;
}
