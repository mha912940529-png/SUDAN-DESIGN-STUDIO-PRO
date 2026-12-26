import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'newspaper_model.dart';

// مكتبة علامات الاقتباس: ستة أقسام، في كل قسم عشرون تصميماً.
// العلامة مرسومة داخل التطبيق بخلفية شفافة، ويتغير لونها وحجمها ومسافاتها.

enum QuoteKind { curly, single, angle, ornament, frame, solid3d }

class QuoteDesign {
  const QuoteDesign(this.id, this.name, this.kind, this.style, this.variant,
      this.color, this.aspect);
  final String name;
  final int id, style, variant, color;
  final double aspect; // العرض ÷ الارتفاع
  final QuoteKind kind;
}

const quoteCategories = <String, QuoteKind>{
  'مزدوجة منحنية': QuoteKind.curly,
  'مفردة': QuoteKind.single,
  'زاوية': QuoteKind.angle,
  'زخرفية كبيرة': QuoteKind.ornament,
  'إطارات وخطوط': QuoteKind.frame,
  'ثلاثية الأبعاد وذهبية': QuoteKind.solid3d,
};

// الافتتاح أو الإغلاق أو الاثنتان في ركنين
const quoteModes = <String, String>{
  'open': 'افتتاح',
  'close': 'إغلاق',
  'pair': 'الاثنتان',
};

const quoteColors = <int>[
  0xFFC0392B,
  0xFF000000,
  0xFF0B2A6F,
  0xFF0F52D9,
  0xFF13803A,
  0xFF0F7C8C,
  0xFF6A1FD0,
  0xFFC2185B,
  0xFFE67E22,
  0xFF7B4B1E,
  0xFF7F8C8D,
  0xFFD4AF37,
  0xFFFFFFFF,
];

const _commaNames = ['كلاسيكية', 'قطرة', 'عريضة', 'رشيقة', 'ملتفة'];
const _finishNames = ['ممتلئة', 'مفرغة', 'متدرجة', 'في دائرة'];
const _angleNames = ['رفيعة', 'سميكة', 'دائرية', 'مدببة', 'عريضة'];
const _ornamentNames = ['بأشعة', 'بأغصان', 'بحلقتين', 'بخطين', 'بنقاط'];
const _frameNames = [
  'إطار مستطيل',
  'إطار دائري الزوايا',
  'إطار مزدوج',
  'خطان علوي وسفلي',
  'شريط جانبي',
  'أركان',
  'فقاعة كلام',
  'إطار متقطع',
  'لوحة ملونة',
  'خطوط بمعينات',
];
const _metals = [
  ('ذهبية مجسمة', 0xFFD4AF37),
  ('فضية مصقولة', 0xFFB4BCC6),
  ('برونزية محفورة', 0xFFB0703A),
  ('زرقاء لامعة', 0xFF2F6FB3),
  ('سوداء بظل طويل', 0xFF3A3A44),
];

final quoteDesigns = () {
  final list = <QuoteDesign>[];
  void add(String name, QuoteKind kind, int style, int variant, int color,
          double aspect) =>
      list.add(QuoteDesign(
          list.length, name, kind, style, variant, color, aspect));
  const palette = [0xFFC0392B, 0xFF0B2A6F, 0xFF13803A, 0xFF6A1FD0];
  for (var s = 0; s < 5; s++) {
    for (var f = 0; f < 4; f++) {
      add('${_commaNames[s]} ${_finishNames[f]}', QuoteKind.curly, s, f,
          palette[f], 1.35);
    }
  }
  for (var s = 0; s < 5; s++) {
    for (var f = 0; f < 4; f++) {
      add('مفردة ${_commaNames[s]} ${_finishNames[f]}', QuoteKind.single, s, f,
          palette[(f + 1) % 4], 0.7);
    }
  }
  for (var s = 0; s < 5; s++) {
    for (var f = 0; f < 4; f++) {
      add('زاوية ${_angleNames[s]} ${_finishNames[f]}', QuoteKind.angle, s, f,
          palette[(f + 2) % 4], 1);
    }
  }
  for (var o = 0; o < 5; o++) {
    for (var s = 0; s < 4; s++) {
      add('${_commaNames[s]} ${_ornamentNames[o]}', QuoteKind.ornament, s, o,
          const [0xFFC26E00, 0xFF13803A, 0xFF0B2A6F, 0xFFC0392B, 0xFF6A1FD0][o],
          1.5);
    }
  }
  for (var f = 0; f < 10; f++) {
    for (var s = 0; s < 2; s++) {
      add('${_frameNames[f]} ${s + 1}', QuoteKind.frame, s, f,
          palette[(f + s) % 4], 2.2);
    }
  }
  for (var m = 0; m < 5; m++) {
    for (var s = 0; s < 4; s++) {
      add('${_commaNames[s]} ${_metals[m].$1}', QuoteKind.solid3d, s, m,
          _metals[m].$2, 1.35);
    }
  }
  return list;
}();

Json quoteElement(QuoteDesign d, int color, double x, double y, double w) =>
    box('quote', x, y, w, w / d.aspect, {
      'design': d.id,
      'color': color,
      'gap': 0.2,
      'quoteMode': 'open',
      'push': false,
    });

QuoteDesign quoteOf(Json e) =>
    quoteDesigns[((e['design'] ?? 0) as int).clamp(0, quoteDesigns.length - 1)];

// ───── الأشكال الأساسية ─────

// فاصلة الإغلاق في مربع 100×150: رأس في الأعلى وذيل لأسفل اليسار
Path _comma(int style) {
  switch (style) {
    case 0: // كلاسيكية
      return Path.combine(
        PathOperation.union,
        Path()..addOval(const Rect.fromLTWH(8, 2, 86, 84)),
        Path()
          ..moveTo(92, 36)
          ..cubicTo(100, 96, 68, 136, 18, 150)
          ..lineTo(12, 138)
          ..cubicTo(44, 122, 60, 104, 54, 70)
          ..close(),
      );
    case 1: // قطرة
      return Path()
        ..moveTo(16, 148)
        ..cubicTo(28, 102, 6, 92, 8, 50)
        ..cubicTo(10, -14, 96, -14, 92, 52)
        ..cubicTo(90, 98, 56, 134, 16, 148)
        ..close();
    case 2: // عريضة
      return Path()
        ..moveTo(10, 0)
        ..lineTo(92, 0)
        ..lineTo(92, 72)
        ..lineTo(48, 150)
        ..lineTo(8, 150)
        ..lineTo(38, 78)
        ..lineTo(10, 78)
        ..close();
    case 3: // رشيقة مائلة
      return Path()
        ..moveTo(62, 4)
        ..quadraticBezierTo(96, -6, 94, 24)
        ..lineTo(34, 146)
        ..quadraticBezierTo(14, 156, 16, 132)
        ..close();
    default: // ملتفة
      return Path.combine(
        PathOperation.union,
        Path()..addOval(const Rect.fromLTWH(14, 4, 66, 66)),
        Path()
          ..moveTo(76, 26)
          ..cubicTo(100, 90, 66, 156, 6, 140)
          ..cubicTo(2, 130, 12, 120, 22, 126)
          ..cubicTo(48, 138, 66, 100, 48, 66)
          ..close(),
      );
  }
}

// زاوية تشير لليمين في مربع 70×150
Path _chevron(int style) {
  Path polygon(List<double> p) {
    final path = Path()..moveTo(p[0], p[1]);
    for (var i = 2; i < p.length; i += 2) {
      path.lineTo(p[i], p[i + 1]);
    }
    return path..close();
  }

  switch (style) {
    case 0:
      return polygon([6, 14, 18, 8, 66, 75, 18, 142, 6, 136, 48, 75]);
    case 1:
      return polygon([2, 22, 28, 8, 70, 75, 28, 142, 2, 128, 36, 75]);
    case 2:
      return Path()
        ..moveTo(6, 24)
        ..quadraticBezierTo(8, 2, 28, 14)
        ..lineTo(62, 62)
        ..quadraticBezierTo(72, 75, 62, 88)
        ..lineTo(28, 136)
        ..quadraticBezierTo(8, 148, 6, 126)
        ..lineTo(36, 75)
        ..close();
    case 3:
      return polygon([4, 4, 68, 75, 4, 146, 34, 75]);
    default:
      return polygon(
          [4, 0, 40, 0, 70, 75, 40, 150, 4, 150, 34, 75]);
  }
}

// علامة (مفردة أو مزدوجة أو زاوية) ملاصقة لمستطيلها
Path _mark(QuoteKind kind, int style, double gap, bool open) {
  final angle = kind == QuoteKind.angle;
  final unit = angle ? _chevron(style) : _comma(style);
  final width = angle ? 70.0 : 100.0;
  final count = kind == QuoteKind.single ? 1 : 2;
  final out = Path();
  for (var i = 0; i < count; i++) {
    out.addPath(unit, Offset(i * (width + gap * 100), 0));
  }
  if (!open) {
    // زاوية الإغلاق تشير لليسار، وفاصلة الإغلاق هي الأصل
    if (!angle) return out;
    final b = out.getBounds();
    return out.transform(Matrix4(
            -1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, b.left + b.right, 0, 0, 1)
        .storage);
  }
  if (angle) return out;
  // فاصلة الافتتاح هي الأصل مقلوبة 180 درجة
  final b = out.getBounds();
  return out.transform(Matrix4(-1, 0, 0, 0, 0, -1, 0, 0, 0, 0, 1, 0,
          b.left + b.right, b.top + b.bottom, 0, 1)
      .storage);
}

// يصغر المسار أو يكبره ليتوسط المستطيل دون تشويه
Path _fit(Path path, Rect into) {
  final b = path.getBounds();
  final s = min(into.width / b.width, into.height / b.height);
  final dx = into.center.dx - b.center.dx * s;
  final dy = into.center.dy - b.center.dy * s;
  return path.transform(
      Matrix4(s, 0, 0, 0, 0, s, 0, 0, 0, 0, 1, 0, dx, dy, 0, 1).storage);
}

Color _shade(Color c, double amount) => amount >= 0
    ? Color.lerp(c, Colors.white, amount)!
    : Color.lerp(c, Colors.black, -amount)!;

void _finish(Canvas canvas, Path path, int finish, Color color) {
  final b = path.getBounds();
  switch (finish) {
    case 1: // مفرغة
      canvas.drawPath(
          path,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = max(1.0, b.shortestSide * 0.055));
    case 2: // متدرجة
      canvas.drawPath(
          path,
          Paint()
            ..shader = ui.Gradient.linear(b.topRight, b.bottomLeft,
                [_shade(color, 0.55), color, _shade(color, -0.4)], [0, 0.5, 1]));
    default:
      canvas.drawPath(path, Paint()..color = color);
  }
}

// خمس خامات: مجسمة، مصقولة، محفورة، لامعة، بظل طويل
void _metal(Canvas canvas, Path path, Color color, int material) {
  final b = path.getBounds();
  final depth = max(2.0, b.shortestSide * 0.09);
  // ظل ناعم ثم جسم العلامة طبقة فوق طبقة
  canvas.drawPath(
      path.shift(Offset(depth * 1.6, depth * 1.8)),
      Paint()
        ..color = Colors.black26
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, depth * 0.6));
  final side = Paint()..color = _shade(color, -0.55);
  final layers = material == 4 ? 28 : 8;
  final reach = material == 4 ? depth * 3 : depth;
  for (var i = layers; i >= 1; i--) {
    final step = reach * i / layers;
    canvas.drawPath(path.shift(Offset(step, step)), side);
  }
  canvas.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.linear(b.topLeft, b.bottomRight, [
          _shade(color, 0.7),
          color,
          _shade(color, -0.3),
          _shade(color, 0.45),
          _shade(color, -0.2),
        ], [
          0,
          0.3,
          0.52,
          0.7,
          1
        ]));
  canvas.drawPath(
      path,
      Paint()
        ..color = _shade(color, 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = max(0.6, depth * 0.18));
  if (material == 0 || material == 4) return;
  canvas
    ..save()
    ..clipPath(path);
  switch (material) {
    case 1: // خطوط صقل مائلة
      final stripe = Paint()
        ..color = Colors.white.withValues(alpha: 0.4)
        ..strokeWidth = max(1.0, depth * 0.3);
      for (var x = b.left - b.height; x < b.right; x += depth * 0.9) {
        canvas.drawLine(
            Offset(x, b.bottom), Offset(x + b.height, b.top), stripe);
      }
    case 2: // حفر داخلي مزدوج
      canvas
        ..drawPath(
            path,
            Paint()
              ..color = _shade(color, -0.45)
              ..style = PaintingStyle.stroke
              ..strokeWidth = depth * 1.7)
        ..drawPath(
            path,
            Paint()
              ..color = _shade(color, 0.6)
              ..style = PaintingStyle.stroke
              ..strokeWidth = depth * 0.8);
    default: // لمعة زجاجية في النصف العلوي
      canvas.drawOval(
          Rect.fromLTWH(b.left - b.width * 0.2, b.top - b.height * 0.55,
              b.width * 1.4, b.height),
          Paint()..color = Colors.white.withValues(alpha: 0.45));
  }
  canvas.restore();
}

// يرسم التصميم كاملاً بفتحته المختارة
void paintQuote(Canvas canvas, Size size, QuoteDesign d, Color color,
    {double gap = 0.2, String mode = 'open'}) {
  final full = Offset.zero & size;
  if (d.kind == QuoteKind.frame) {
    _frame(canvas, size, d, color, gap, mode);
    return;
  }
  if (mode == 'pair') {
    // الافتتاح أعلى اليمين والإغلاق أسفل اليسار، حول مكان النص
    final w = size.width * 0.4, h = size.height * 0.4;
    _single(canvas, Rect.fromLTWH(size.width - w, 0, w, h), d, color, gap, true);
    _single(canvas, Rect.fromLTWH(0, size.height - h, w, h), d, color, gap,
        false);
    return;
  }
  _single(canvas, full, d, color, gap, mode == 'open');
}

void _single(Canvas canvas, Rect area, QuoteDesign d, Color color, double gap,
    bool open) {
  final side = area.shortestSide;
  switch (d.kind) {
    case QuoteKind.curly || QuoteKind.single || QuoteKind.angle:
      final mark = _mark(d.kind, d.style, gap, open);
      if (d.variant == 3) {
        final r = side / 2;
        canvas.drawCircle(area.center, r, Paint()..color = color);
        canvas.drawPath(
            _fit(mark,
                Rect.fromCircle(center: area.center, radius: r * 0.56)),
            Paint()
              ..color = color.computeLuminance() > 0.6
                  ? Colors.black
                  : Colors.white);
      } else {
        _finish(canvas, _fit(mark, area.deflate(side * 0.06)), d.variant, color);
      }
    case QuoteKind.solid3d:
      _metal(
          canvas,
          _fit(_mark(QuoteKind.curly, d.style, gap, open),
              area.deflate(side * 0.14)),
          color,
          d.variant);
    case QuoteKind.ornament:
      _ornament(canvas, area, d, color, gap, open);
    case QuoteKind.frame:
      break;
  }
}

void _ornament(Canvas canvas, Rect area, QuoteDesign d, Color color,
    double gap, bool open) {
  final c = area.center;
  final r = area.shortestSide / 2;
  final line = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = max(0.8, r * 0.045);
  final fill = Paint()..color = color;
  final soft = Paint()..color = color.withValues(alpha: 0.16);
  final mark = _mark(QuoteKind.curly, d.style, gap, open);
  var inner = Rect.fromCenter(center: c, width: r * 1.3, height: r * 1.0);
  switch (d.variant) {
    case 0: // أشعة
      canvas.drawCircle(c, r * 0.68, soft);
      for (var i = 0; i < 28; i++) {
        final a = i * pi / 14;
        final v = Offset(cos(a), sin(a));
        canvas.drawLine(
            c + v * r * 0.76, c + v * r * (i.isEven ? 0.98 : 0.87), line);
      }
      inner = Rect.fromCenter(center: c, width: r, height: r * 0.8);
    case 1: // غصنان
      for (final side in [-1.0, 1.0]) {
        for (var i = 0; i < 9; i++) {
          final a = pi / 2 + side * (0.35 + i * 0.26);
          final p = c + Offset(cos(a), sin(a)) * r * 0.86;
          canvas
            ..save()
            ..translate(p.dx, p.dy)
            ..rotate(a + side * 1.1)
            ..drawOval(
                Rect.fromCenter(
                    center: Offset.zero, width: r * 0.24, height: r * 0.1),
                fill)
            ..restore();
        }
      }
      inner = Rect.fromCenter(center: c, width: r * 1.05, height: r * 0.85);
    case 2: // حلقتان
      canvas
        ..drawCircle(c, r * 0.95, line)
        ..drawCircle(
            c,
            r * 0.8,
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = r * 0.02);
      inner = Rect.fromCenter(center: c, width: r, height: r * 0.8);
    case 3: // خطان جانبيان
      inner = Rect.fromCenter(center: c, width: r * 1.3, height: r * 1.3);
      for (final side in [-1.0, 1.0]) {
        final from = c + Offset(side * r * 0.82, 0);
        final to = Offset(side < 0 ? area.left : area.right, c.dy);
        if ((to.dx - from.dx) * side > 0) {
          canvas
            ..drawLine(from, to, line)
            ..drawCircle(from, r * 0.07, fill);
        }
      }
    default: // هالة نقاط
      for (var i = 0; i < 36; i++) {
        final a = i * pi / 18;
        canvas.drawCircle(c + Offset(cos(a), sin(a)) * r * 0.9,
            r * (i % 3 == 0 ? 0.065 : 0.03), fill);
      }
      canvas.drawCircle(c, r * 0.7, soft);
      inner = Rect.fromCenter(center: c, width: r * 1.05, height: r * 0.85);
  }
  canvas.drawPath(_fit(mark, inner), fill);
}

// الإطار يمتد مع المربع، والمسافة تحدد بعد العلامتين عن الأطراف
void _frame(Canvas canvas, Size size, QuoteDesign d, Color color, double gap,
    String mode) {
  final w = size.width, h = size.height;
  final t = max(1.0, min(w, h) * 0.02);
  final line = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = t;
  final fill = Paint()..color = color;
  final m = min(h * 0.34, w * 0.2);
  final rect = Rect.fromLTRB(t, m * 0.5, w - t, h - m * 0.5);
  // مكان قطع الخط حيث تجلس العلامتان
  final right = Rect.fromLTWH(w - m * 1.9, 0, m * 1.3, m);
  final left = Rect.fromLTWH(m * 0.6, h - m, m * 1.3, m);

  void cut(VoidCallback draw) {
    canvas.save();
    if (mode != 'close') {
      canvas.clipRect(right, clipOp: ui.ClipOp.difference);
    }
    if (mode != 'open') {
      canvas.clipRect(left, clipOp: ui.ClipOp.difference);
    }
    draw();
    canvas.restore();
  }

  switch (d.variant) {
    case 0:
      cut(() => canvas.drawRect(rect, line));
    case 1:
      cut(() => canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(m * 0.6)), line));
    case 2:
      cut(() => canvas
        ..drawRect(rect, line)
        ..drawRect(rect.deflate(t * 3), line..strokeWidth = t * 0.5));
    case 3:
      cut(() => canvas
        ..drawLine(rect.topLeft, rect.topRight, line..strokeWidth = t * 2)
        ..drawLine(rect.bottomLeft, rect.bottomRight, line));
    case 4:
      canvas.drawRect(
          Rect.fromLTWH(w - t * 4, rect.top, t * 4, rect.height), fill);
      canvas.drawLine(
          rect.bottomLeft, rect.bottomRight, line..strokeWidth = t * 0.6);
    case 5:
      final arm = m * 0.9;
      for (final (p, dx, dy) in [
        (rect.topLeft, 1.0, 1.0),
        (rect.topRight, -1.0, 1.0),
        (rect.bottomLeft, 1.0, -1.0),
        (rect.bottomRight, -1.0, -1.0),
      ]) {
        cut(() => canvas.drawPath(
            Path()
              ..moveTo(p.dx + dx * arm, p.dy)
              ..lineTo(p.dx, p.dy)
              ..lineTo(p.dx, p.dy + dy * arm),
            line..strokeWidth = t * 1.8));
      }
    case 6:
      final body = RRect.fromRectAndRadius(
          Rect.fromLTRB(t, m * 0.5, w - t, h - m * 0.8),
          Radius.circular(m * 0.5));
      final tail = Path()
        ..moveTo(w * 0.62, body.bottom - t)
        ..lineTo(w * 0.7, h - t)
        ..lineTo(w * 0.76, body.bottom - t)
        ..close();
      cut(() => canvas.drawPath(
          Path.combine(PathOperation.union, Path()..addRRect(body), tail),
          line));
    case 7:
      cut(() {
        final dash = m * 0.3;
        for (var x = rect.left; x < rect.right; x += dash * 1.7) {
          final end = min(x + dash, rect.right);
          canvas
            ..drawLine(Offset(x, rect.top), Offset(end, rect.top), line)
            ..drawLine(Offset(x, rect.bottom), Offset(end, rect.bottom), line);
        }
        for (var y = rect.top; y < rect.bottom; y += dash * 1.7) {
          final end = min(y + dash, rect.bottom);
          canvas
            ..drawLine(Offset(rect.left, y), Offset(rect.left, end), line)
            ..drawLine(Offset(rect.right, y), Offset(rect.right, end), line);
        }
      });
    case 8:
      canvas.drawRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(m * 0.25)),
          Paint()..color = color.withValues(alpha: 0.13));
    default:
      cut(() {
        for (final y in [rect.top, rect.bottom]) {
          canvas.drawLine(Offset(t, y), Offset(w - t, y), line);
          final c = Offset(w / 2, y);
          final k = m * 0.18;
          canvas.drawPath(
              Path()
                ..moveTo(c.dx, c.dy - k)
                ..lineTo(c.dx + k, c.dy)
                ..lineTo(c.dx, c.dy + k)
                ..lineTo(c.dx - k, c.dy)
                ..close(),
              fill);
        }
      });
  }
  // المسافة تباعد الفاصلتين داخل العلامة دون أن تخرج من مكانها
  final style = d.style == 0 ? 0 : 1;
  if (mode != 'close') {
    canvas.drawPath(
        _fit(_mark(QuoteKind.curly, style, gap, true), right.deflate(m * 0.08)),
        fill);
  }
  if (mode != 'open') {
    canvas.drawPath(
        _fit(_mark(QuoteKind.curly, style, gap, false), left.deflate(m * 0.08)),
        fill);
  }
}

class QuotePainter extends CustomPainter {
  QuotePainter(this.design, this.color, {this.gap = 0.2, this.mode = 'open'});
  QuotePainter.of(Json e)
      : design = quoteOf(e),
        color = Color(e['color'] as int),
        gap = num_(e, 'gap', 0.2),
        mode = (e['quoteMode'] ?? 'open') as String;

  final QuoteDesign design;
  final Color color;
  final double gap;
  final String mode;

  @override
  void paint(Canvas canvas, Size size) =>
      paintQuote(canvas, size, design, color, gap: gap, mode: mode);

  @override
  bool shouldRepaint(QuotePainter old) => true;
}

// صورة PNG بخلفية شفافة من العلامة كما ضبطها المستخدم
Future<Uint8List> renderQuote(Json e, [double width = 900]) async {
  final ratio = num_(e, 'h') / num_(e, 'w');
  final size = Size(width, width * ratio);
  final recorder = ui.PictureRecorder();
  QuotePainter.of(e).paint(Canvas(recorder), size);
  final picture = recorder.endRecording();
  final image = await picture.toImage(size.width.ceil(), size.height.ceil());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

// ───── شاشة المكتبة ─────

typedef QuoteChoice = ({QuoteDesign design, int color});

Future<QuoteChoice?> pickQuote(BuildContext context) => Navigator.push(context,
    MaterialPageRoute<QuoteChoice>(builder: (_) => const QuoteLibrary()));

class QuoteLibrary extends StatefulWidget {
  const QuoteLibrary({super.key});

  @override
  State<QuoteLibrary> createState() => _QuoteLibraryState();
}

class _QuoteLibraryState extends State<QuoteLibrary> {
  var _kind = QuoteKind.curly;
  int? _color; // فارغ يعني لون التصميم نفسه

  Widget _swatch(int? color) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: InkWell(
          key: ValueKey('quote-color-$color'),
          customBorder: const CircleBorder(),
          onTap: () => setState(() => _color = color),
          child: Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color == null ? null : Color(color),
              gradient: color == null
                  ? const SweepGradient(colors: [
                      Colors.red,
                      Colors.amber,
                      Colors.green,
                      Colors.blue,
                      Colors.red,
                    ])
                  : null,
              border: Border.all(
                  width: _color == color ? 3 : 1,
                  color: _color == color
                      ? const Color(0xFF0F52D9)
                      : Colors.black26),
            ),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final shown = [
      for (final d in quoteDesigns)
        if (d.kind == _kind) d
    ];
    final columns = _kind == QuoteKind.frame ? 2 : 3;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF1F5FD),
        appBar: AppBar(
          title: Text('مكتبة علامات الاقتباس (${quoteDesigns.length})'),
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF0B2A6F),
        ),
        body: Column(
          children: [
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (final c in quoteCategories.entries)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        label: Text(c.key),
                        selected: _kind == c.value,
                        onSelected: (_) => setState(() => _kind = c.value),
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  _swatch(null),
                  for (final c in quoteColors) _swatch(c),
                ],
              ),
            ),
            Expanded(
              child: GridView.count(
                key: ValueKey(_kind),
                crossAxisCount: columns,
                childAspectRatio: _kind == QuoteKind.frame ? 1.5 : 0.95,
                padding: const EdgeInsets.all(10),
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  for (final d in shown)
                    Material(
                      // الأبيض يحتاج خلفية داكنة ليظهر
                      color: _color == 0xFFFFFFFF
                          ? const Color(0xFF33384A)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => Navigator.pop(context,
                            (design: d, color: _color ?? d.color)),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            children: [
                              Expanded(
                                child: Center(
                                  child: AspectRatio(
                                    aspectRatio: d.aspect,
                                    child: CustomPaint(
                                      painter: QuotePainter(
                                          d, Color(_color ?? d.color),
                                          mode: d.kind == QuoteKind.frame
                                              ? 'pair'
                                              : 'open'),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(d.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: _color == 0xFFFFFFFF
                                          ? Colors.white
                                          : Colors.black87)),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
