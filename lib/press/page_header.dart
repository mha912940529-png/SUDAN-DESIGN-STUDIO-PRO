import 'dart:math';

import 'package:flutter/material.dart';

// رؤوس الصفحات الداخلية: رسم حي يُلوَّن ويُمدَّد بأي مقاس دون فقد جودة

typedef HeaderData = Map<String, dynamic>;

class HeaderStyle {
  const HeaderStyle(this.motif, this.plate,
      {this.width = 0.34, this.gold = false, this.mirror = true});
  // زخرفة الطرفين ثم شكل خانة العنوان
  final String motif, plate;
  final double width;
  final bool gold, mirror;
}

// الأشكال المطلوبة أولاً ثم الأشكال الحديثة
const headerStyles = <HeaderStyle>[
  HeaderStyle('dots', 'tab', width: 0.34),
  HeaderStyle('stripes', 'tab'),
  HeaderStyle('waves', 'pill'),
  HeaderStyle('dots', 'pill', width: 0.38),
  HeaderStyle('slashes', 'tab'),
  HeaderStyle('swirl', 'pill', width: 0.36),
  HeaderStyle('notch', 'tab'),
  HeaderStyle('dotwave', 'none'),
  HeaderStyle('dotwave', 'tab'),
  HeaderStyle('lines', 'diamond'),
  HeaderStyle('bigdots', 'pill'),
  HeaderStyle('chevron', 'tab'),
  HeaderStyle('lines', 'solid', width: 0.36),
  HeaderStyle('notch', 'pill', gold: true, width: 0.38),
  HeaderStyle('chevron', 'tab', width: 0.38),
  HeaderStyle('lines', 'diamond'),
  HeaderStyle('dotwave', 'tab', width: 0.36),
  HeaderStyle('slashes', 'tab', width: 0.38),
  HeaderStyle('lines', 'dome', width: 0.3),
  HeaderStyle('bigdots', 'pill', width: 0.36),
  HeaderStyle('slashes', 'tab', width: 0.36),
  HeaderStyle('waves', 'pill', width: 0.36),
  HeaderStyle('chevron', 'tab', width: 0.4),
  HeaderStyle('chevron', 'pill'),
  HeaderStyle('swirl', 'pill', width: 0.34),
  HeaderStyle('lines', 'diamond'),
  HeaderStyle('squares', 'pill', width: 0.36),
  HeaderStyle('dots', 'pill', width: 0.36),
  HeaderStyle('waves', 'none'),
  HeaderStyle('dotwave', 'pill'),
  HeaderStyle('diamonds', 'pill', width: 0.36),
  HeaderStyle('chevron', 'pill', width: 0.36),
  HeaderStyle('beads', 'pill'),
  HeaderStyle('chevron', 'tab', width: 0.36),
  HeaderStyle('waves', 'pill', width: 0.34),
  HeaderStyle('waves', 'tab'),
  HeaderStyle('dots', 'pill'),
  HeaderStyle('lines', 'diamond'),
  HeaderStyle('waves', 'pill', width: 0.32),
  HeaderStyle('chevron', 'pill', gold: true, width: 0.4),
  HeaderStyle('slashes', 'pill'),
  HeaderStyle('dotwave', 'pill', width: 0.36),
  // أشكال حديثة
  HeaderStyle('block', 'none', width: 0.5, mirror: false),
  HeaderStyle('lines', 'ribbon', width: 0.42),
  HeaderStyle('stripes', 'ribbon', width: 0.4),
  HeaderStyle('thin', 'none', width: 0.5),
  HeaderStyle('thin', 'underline', width: 0.4),
  HeaderStyle('block', 'slant', width: 0.4),
  HeaderStyle('squares', 'slant', width: 0.38),
  HeaderStyle('bigdots', 'oval', width: 0.38),
  HeaderStyle('diamonds', 'dome', width: 0.32),
  HeaderStyle('swirl', 'diamond'),
  HeaderStyle('notch', 'solid', width: 0.4),
  HeaderStyle('stripes', 'brackets', width: 0.38),
];

const headerFonts = ['Cairo', 'Amiri', 'Tajawal', 'Almarai', 'Readex Pro'];

// مجموعات ألوان: الأساسي ثم الثانوي ثم المكمّل ثم خلفية العنوان
const headerPalettes = <String, List<int>>{
  'أزرق': [0xFF0B3D91, 0xFF2E8BE0, 0xFFD9E1EA, 0xFFF4F9FF],
  'ذهبي': [0xFF8A5A00, 0xFFD9A21B, 0xFFF3E3B5, 0xFFFFFBEF],
  'أحمر عاجل': [0xFF9B0F0F, 0xFFE53935, 0xFFF6D5D5, 0xFFFFF6F6],
  'أخضر': [0xFF0F5132, 0xFF23A06A, 0xFFD5EADF, 0xFFF3FBF7],
  'أسود': [0xFF111111, 0xFF555555, 0xFFDDDDDD, 0xFFFFFFFF],
  'بنفسجي': [0xFF3D1A78, 0xFF8E5BD9, 0xFFE3D8F6, 0xFFF9F6FF],
  'فيروزي': [0xFF00565E, 0xFF00ACC1, 0xFFCDEDF1, 0xFFF1FCFD],
  'كحلي وذهبي': [0xFF0A1F44, 0xFFC9A227, 0xFFE9DFC2, 0xFFFFFDF6],
};

HeaderData newHeader([int style = 0]) {
  final gold = headerStyles[style].gold;
  final colors = headerPalettes[gold ? 'ذهبي' : 'أزرق']!;
  return <String, dynamic>{
    'style': style,
    'c1': colors[0],
    'c2': colors[1],
    'c3': colors[2],
    'plate': colors[3],
    'title': 'أخبار',
    'side': '',
    'number': '2',
    'showNumber': false,
    'showSide': false,
    'font': 'Cairo',
    'scale': 1.0,
    'ratio': 0.1,
    'plateW': headerStyles[style].width,
    'rail': 0.5,
    'flipV': false,
  };
}

double _num(HeaderData d, String k, double fallback) =>
    ((d[k] ?? fallback) as num).toDouble();

HeaderStyle styleOf(HeaderData d) => headerStyles[
    ((d['style'] ?? 0) as int).clamp(0, headerStyles.length - 1).toInt()];

class HeaderPainter extends CustomPainter {
  HeaderPainter(this.d);
  final HeaderData d;

  Color _c(String k, int fallback) => Color((d[k] ?? fallback) as int);
  Color get c1 => _c('c1', 0xFF0B3D91);
  Color get c2 => _c('c2', 0xFF2E8BE0);
  Color get c3 => _c('c3', 0xFFD9E1EA);
  Color get fill => _c('plate', 0xFFF4F9FF);

  Paint _fill(Color c) => Paint()..color = c;
  Paint _line(Color c, double w) => Paint()
    ..color = c
    ..style = PaintingStyle.stroke
    ..strokeWidth = w
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  Paint _shade(List<Color> colors, Rect r) => Paint()
    ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: colors)
        .createShader(r);

  Path _poly(List<Offset> p) => Path()..addPolygon(p, true);
  Path _diamond(double x, double y, double r) => _poly([
        Offset(x, y - r),
        Offset(x + r, y),
        Offset(x, y + r),
        Offset(x - r, y)
      ]);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final style = styleOf(d);
    final w = size.width, h = size.height;
    final plate = _num(d, 'plateW', style.width).clamp(0.18, 0.7);
    final edge = w * (1 - plate) / 2;

    canvas.save();
    if (d['flipV'] == true) {
      canvas.translate(0, h);
      canvas.scale(1, -1);
    }
    _rail(canvas, style, w, h);
    canvas.save();
    _motif(canvas, style.motif, edge, h, w);
    canvas.restore();
    if (style.mirror) {
      canvas.save();
      canvas.translate(w, 0);
      canvas.scale(-1, 1);
      _motif(canvas, style.motif, edge, h, w);
      canvas.restore();
    }
    _plate(canvas, style.plate, edge, w - edge, h);
    canvas.restore();
    _texts(canvas, style, edge, w, h);
  }

  void _rail(Canvas canvas, HeaderStyle style, double w, double h) {
    final thick = h * 0.16 * _num(d, 'rail', 0.5);
    if (thick <= 0) return;
    if (style.motif == 'lines' || style.motif == 'thin') return;
    canvas.drawRect(Rect.fromLTWH(0, h * 0.9 - thick / 2, w, thick),
        _shade([c1, c2, c1], Offset.zero & Size(w, h)));
    canvas.drawRect(
        Rect.fromLTWH(0, h * 0.9 - thick / 2 - h * 0.05, w, h * 0.02),
        _fill(c2));
  }

  // لوحة الطرف: من حافة الصفحة حتى خانة العنوان
  Path _panel(double edge, double h) => Path()
    ..moveTo(0, h * 0.82)
    ..lineTo(0, h * 0.34)
    ..quadraticBezierTo(0, h * 0.2, h * 0.22, h * 0.2)
    ..lineTo(edge - h * 0.35, h * 0.2)
    ..quadraticBezierTo(edge - h * 0.1, h * 0.5, edge + h * 0.15, h * 0.5)
    ..lineTo(edge + h * 0.15, h * 0.82)
    ..close();

  void _dots(Canvas canvas, Rect area, double r, double step, Color color) {
    var row = 0;
    for (var y = area.top + r; y < area.bottom; y += step * 0.85, row++) {
      for (var x = area.left + (row.isOdd ? step / 2 : 0) + r;
          x < area.right;
          x += step) {
        canvas.drawCircle(Offset(x, y), r, _fill(color));
      }
    }
  }

  void _motif(Canvas canvas, String motif, double edge, double h, double w) {
    final area = Rect.fromLTRB(0, h * 0.2, edge, h * 0.82);
    // شريط منحنٍ من الطرف إلى الخانة
    Path ribbon(double a, double b, double c, double end, double t) => Path()
      ..moveTo(0, h * a)
      ..cubicTo(edge * 0.28, h * b, edge * 0.52, h * c, edge, h * end)
      ..lineTo(edge, h * (end + t * 0.4))
      ..cubicTo(edge * 0.52, h * (c + t), edge * 0.28, h * (b + t), 0,
          h * (a + t))
      ..close();

    switch (motif) {
      case 'dots':
        final panel = _panel(edge, h);
        canvas.drawPath(panel, _shade([c2, c3], area));
        canvas.save();
        canvas.clipPath(panel);
        _dots(canvas, area, h * 0.042, h * 0.14, fill);
        canvas.restore();
        canvas.drawPath(panel, _line(c1, h * 0.035));
      case 'notch':
        final panel = _panel(edge, h);
        canvas.drawPath(panel, _shade([c3, fill], area));
        canvas.save();
        canvas.clipPath(panel);
        _dots(canvas, Rect.fromLTRB(0, h * 0.36, edge * 0.75, h * 0.8),
            h * 0.032, h * 0.12, c2);
        canvas.restore();
        canvas.drawPath(panel, _line(c1, h * 0.05));
        canvas.drawPath(
            _poly([
              Offset(edge - h * 0.5, h * 0.3),
              Offset(edge, h * 0.52),
              Offset(edge - h * 0.5, h * 0.74)
            ]),
            _fill(c2));
      case 'slashes':
        final panel = _panel(edge, h);
        canvas.drawPath(panel, _shade([fill, c3], area));
        canvas.save();
        canvas.clipPath(panel);
        void bar(double x, double width, Color color) => canvas.drawPath(
            _poly([
              Offset(x, h * 0.2),
              Offset(x + width, h * 0.2),
              Offset(x + width + h * 0.6, h * 0.82),
              Offset(x + h * 0.6, h * 0.82)
            ]),
            _fill(color));
        bar(-h * 0.35, h * 0.55, c1);
        bar(h * 0.38, h * 0.22, c2);
        bar(h * 0.74, h * 0.34, c1);
        bar(edge - h * 1.05, h * 0.2, c2);
        bar(edge - h * 0.72, h * 0.5, c1);
        canvas.restore();
        canvas.drawPath(panel, _line(c2, h * 0.03));
      case 'chevron':
        void block(List<Offset> p, List<Color> colors) =>
            canvas.drawPath(_poly(p), _shade(colors, area));
        block([
          Offset(0, h * 0.24),
          Offset(edge * 0.34, h * 0.24),
          Offset(edge * 0.56, h * 0.82),
          Offset(0, h * 0.82)
        ], [c1, c1]);
        block([
          Offset(edge * 0.4, h * 0.24),
          Offset(edge * 0.54, h * 0.24),
          Offset(edge * 0.76, h * 0.82),
          Offset(edge * 0.62, h * 0.82)
        ], [c2, c1]);
        block([
          Offset(edge * 0.6, h * 0.24),
          Offset(edge - h * 0.2, h * 0.24),
          Offset(edge + h * 0.3, h * 0.82),
          Offset(edge * 0.82, h * 0.82)
        ], [c3, fill]);
        canvas.drawLine(Offset(0, h * 0.22), Offset(edge - h * 0.2, h * 0.22),
            _line(c2, h * 0.045));
      case 'waves' || 'dotwave':
        if (motif == 'dotwave') {
          canvas.save();
          canvas.clipPath(ribbon(0.72, 0.1, 0.2, 0.72, 0.5));
          _dots(canvas, area, h * 0.036, h * 0.12, c2);
          canvas.restore();
        }
        canvas.drawPath(ribbon(0.64, 0.02, 0.62, 0.74, 0.2),
            _shade([c1, c2], area));
        canvas.drawPath(ribbon(0.9, 0.28, 0.9, 0.78, 0.12), _fill(c2));
        canvas.drawPath(ribbon(0.38, 0.06, 0.52, 0.72, 0.06), _fill(c1));
      case 'swirl':
        // أوراق ملتفة تكبر نحو الخانة
        for (final (i, x) in [0.9, 0.62, 0.34].indexed) {
          final tall = h * (0.16 + i * 0.1);
          final base = edge * x;
          final reach = min(edge * 0.3, h * (1.4 - i * 0.2));
          final path = Path()
            ..moveTo(base, h * 0.84)
            ..cubicTo(base - reach * 0.2, h * 0.5, base - reach * 0.6, tall,
                base - reach, tall + h * 0.1)
            ..cubicTo(base - reach * 1.2, tall + h * 0.34, base - reach * 0.8,
                tall + h * 0.44, base - reach * 0.72, tall + h * 0.26);
          canvas.drawPath(path, _line(i.isOdd ? c2 : c1, h * 0.13));
          canvas.drawPath(path.shift(Offset(h * 0.22, h * 0.08)),
              _line(i.isOdd ? c1 : c2, h * 0.05));
        }
      case 'squares':
        final cell = h * 0.14;
        var column = 0;
        for (var x = 0.0; x + cell < edge; x += cell * 1.2, column++) {
          for (var row = 0; row < 3; row++) {
            canvas.drawRect(
                Rect.fromLTWH(x, h * 0.3 + row * cell * 1.15, cell, cell),
                _fill((column + row).isEven ? c1 : c2));
          }
        }
      case 'diamonds':
        var i = 0;
        for (var x = edge - h * 0.4; x > h * 0.3; x -= h * 0.62, i++) {
          final shape = _diamond(x, h * 0.5, h * 0.3);
          if (i.isEven) {
            canvas.drawPath(shape, _line(c2, h * 0.07));
          } else {
            canvas.drawPath(shape, _fill(c1));
            canvas.drawPath(_diamond(x, h * 0.5, h * 0.13), _fill(c3));
          }
        }
      case 'beads':
        for (final y in [0.42, 0.62]) {
          canvas.drawLine(Offset(0, h * y), Offset(edge - h * 1.5, h * y),
              _line(c1, h * 0.06));
        }
        var x = edge - h * 0.25;
        for (final r in [0.17, 0.12, 0.2, 0.12, 0.09]) {
          x -= h * r;
          canvas.drawPath(
              r > 0.15
                  ? _diamond(x, h * 0.52, h * r)
                  : (Path()
                    ..addOval(Rect.fromCircle(
                        center: Offset(x, h * 0.52), radius: h * r))),
              _fill(r > 0.15 ? c1 : c2));
          x -= h * (r + 0.07);
        }
      case 'bigdots':
        _dots(canvas, Rect.fromLTRB(0, h * 0.24, edge - h * 1.2, h * 0.76),
            h * 0.09, h * 0.27, c2);
        canvas.drawPath(
            _poly([
              Offset(edge - h * 0.9, h * 0.22),
              Offset(edge + h * 0.2, h * 0.22),
              Offset(edge + h * 0.2, h * 0.82),
              Offset(edge - h * 1.35, h * 0.82)
            ]),
            _shade([c1, c2], area));
      case 'lines':
        for (final (y, t, color) in [(0.46, 0.07, c1), (0.6, 0.035, c2)]) {
          canvas.drawLine(Offset(h * 0.5, h * y), Offset(edge, h * y),
              _line(color, h * t));
        }
        canvas.drawPath(
            _diamond(h * 0.32, h * 0.53, h * 0.24), _line(c2, h * 0.06));
        canvas.drawPath(_diamond(h * 0.32, h * 0.53, h * 0.12), _fill(c1));
      case 'stripes':
        canvas.save();
        canvas.clipRect(area);
        for (var x = -h; x < edge; x += h * 0.22) {
          canvas.drawLine(
              Offset(x, h * 0.82),
              Offset(x + h * 0.62, h * 0.2),
              _line(x < edge * 0.5 ? c1 : c2, h * 0.08));
        }
        canvas.restore();
      case 'block':
        final end = edge * 0.8;
        canvas.drawPath(
            _poly([
              Offset(0, h * 0.14),
              Offset(end, h * 0.14),
              Offset(end - h * 0.5, h * 0.82),
              Offset(0, h * 0.82)
            ]),
            _shade([c1, c2], area));
        for (var i = 1; i <= 3; i++) {
          final x = end + h * 0.22 * i;
          canvas.drawLine(Offset(x, h * 0.18),
              Offset(x - h * 0.47, h * 0.8), _line(c2, h * 0.07 / i));
        }
      case 'thin':
        canvas.drawLine(
            Offset(0, h * 0.8), Offset(w / 2, h * 0.8), _line(c1, h * 0.025));
        canvas.drawRect(
            Rect.fromLTWH(0, h * 0.72, edge * 0.28, h * 0.1), _fill(c2));
    }
  }

  void _plate(
      Canvas canvas, String plate, double left, double right, double h) {
    final mid = (left + right) / 2;
    final rect = Rect.fromLTRB(left, h * 0.16, right, h * 0.84);
    void framed(Path path) {
      canvas.drawPath(
          path.shift(Offset(0, h * 0.03)),
          Paint()
            ..color = Colors.black26
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, h * 0.04));
      canvas.drawPath(path, _shade([Colors.white, fill], rect));
      canvas.drawPath(path, _line(c2, h * 0.07));
    }

    switch (plate) {
      case 'pill':
        framed(Path()
          ..addRRect(
              RRect.fromRectAndRadius(rect, Radius.circular(h * 0.24))));
      case 'oval':
        framed(Path()..addOval(rect.inflate(h * 0.06)));
      case 'tab':
        framed(_poly([
          Offset(left - h * 0.32, h * 0.86),
          Offset(left + h * 0.04, h * 0.3),
          Offset(right - h * 0.04, h * 0.3),
          Offset(right + h * 0.32, h * 0.86)
        ]));
      case 'slant':
        final path = _poly([
          Offset(left + h * 0.34, h * 0.16),
          Offset(right + h * 0.3, h * 0.16),
          Offset(right - h * 0.34, h * 0.84),
          Offset(left - h * 0.3, h * 0.84)
        ]);
        canvas.drawPath(path, _shade([c2, c1], rect));
      case 'solid':
        final path = _poly([
          Offset(left - h * 0.3, h * 0.18),
          Offset(right + h * 0.3, h * 0.18),
          Offset(right - h * 0.2, h * 0.86),
          Offset(left + h * 0.2, h * 0.86)
        ]);
        canvas.drawPath(path, _shade([c2, c1], rect));
        canvas.drawPath(path, _line(c1, h * 0.04));
      case 'ribbon':
        final path = _poly([
          Offset(left - h * 0.4, h * 0.2),
          Offset(right + h * 0.4, h * 0.2),
          Offset(right + h * 0.12, h * 0.51),
          Offset(right + h * 0.4, h * 0.82),
          Offset(left - h * 0.4, h * 0.82),
          Offset(left - h * 0.12, h * 0.51)
        ]);
        canvas.drawPath(path, _shade([c1, c2, c1], rect));
      case 'dome':
        framed(Path()
          ..moveTo(left - h * 0.5, h * 0.86)
          ..quadraticBezierTo(left, h * 0.84, left + h * 0.1, h * 0.55)
          ..quadraticBezierTo(left + h * 0.2, h * 0.24, mid - h * 0.5, h * 0.24)
          ..quadraticBezierTo(mid - h * 0.1, h * 0.2, mid, h * 0.01)
          ..quadraticBezierTo(mid + h * 0.1, h * 0.2, mid + h * 0.5, h * 0.24)
          ..quadraticBezierTo(
              right - h * 0.2, h * 0.24, right - h * 0.1, h * 0.55)
          ..quadraticBezierTo(right, h * 0.84, right + h * 0.5, h * 0.86));
      case 'diamond':
        for (final y in [0.46, 0.6]) {
          canvas.drawLine(Offset(left, h * y), Offset(right, h * y),
              _line(y < 0.5 ? c1 : c2, h * (y < 0.5 ? 0.07 : 0.035)));
        }
        canvas.drawPath(_diamond(mid, h * 0.53, h * 0.44), _fill(fill));
        canvas.drawPath(
            _diamond(mid, h * 0.53, h * 0.44), _line(c2, h * 0.07));
        canvas.drawPath(_diamond(mid, h * 0.53, h * 0.27), _fill(c1));
        for (final x in [mid - h * 0.7, mid + h * 0.7]) {
          canvas.drawPath(_diamond(x, h * 0.53, h * 0.18), _fill(c2));
        }
      case 'underline':
        canvas.drawRRect(
            RRect.fromLTRBR(left, h * 0.78, right, h * 0.88,
                Radius.circular(h * 0.05)),
            _fill(c2));
      case 'brackets':
        canvas.drawRect(rect, _fill(fill));
        for (final (x, way) in [(left, 1.0), (right, -1.0)]) {
          canvas.drawPath(
              Path()
                ..moveTo(x + way * h * 0.35, rect.top)
                ..lineTo(x, rect.top)
                ..lineTo(x, rect.bottom)
                ..lineTo(x + way * h * 0.35, rect.bottom),
              _line(c1, h * 0.09));
        }
    }
  }

  // لون العنوان: اختيار المستخدم، وإلا أبيض على الخانة الملونة
  Color _textColor(String plate) => d['textColor'] != null
      ? Color(d['textColor'] as int)
      : const {'solid', 'slant', 'ribbon'}.contains(plate)
          ? Colors.white
          : c1;

  void _write(Canvas canvas, String text, Rect box, Color color,
      {double size = 0.62, FontWeight weight = FontWeight.w800}) {
    if (text.trim().isEmpty || box.width <= 0) return;
    final painter = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(
              fontFamily: (d['font'] ?? 'Cairo') as String,
              fontSize: box.height * size,
              height: 1.25,
              fontWeight: weight,
              color: color)),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
      maxLines: 1,
    )..layout();
    // العنوان الطويل يصغر حتى يبقى داخل خانته
    final fit = min(1.0, box.width / max(1, painter.width));
    canvas.save();
    canvas.translate(box.center.dx, box.center.dy);
    canvas.scale(fit);
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
    canvas.restore();
    painter.dispose();
  }

  void _texts(
      Canvas canvas, HeaderStyle style, double edge, double w, double h) {
    final flip = d['flipV'] == true;
    Rect band(double left, double right, double top, double bottom) =>
        Rect.fromLTRB(left, h * (flip ? 1 - bottom : top), right,
            h * (flip ? 1 - top : bottom));
    final scale = _num(d, 'scale', 1);
    // خانة المعين للفواصل لا تحمل عنواناً
    if (style.plate != 'diamond') {
      final top = switch (style.plate) {
        'tab' => 0.32,
        'dome' => 0.28,
        'underline' || 'none' => 0.12,
        _ => 0.18,
      };
      _write(
          canvas,
          (d['title'] ?? '') as String,
          band(edge + h * 0.15, w - edge - h * 0.15, top,
              style.plate == 'underline' ? 0.76 : 0.84),
          _textColor(style.plate),
          size: 0.68 * scale);
    }
    if (d['showNumber'] == true) {
      final box = band(w - h * 0.95, w - h * 0.12, 0.14, 0.82);
      final square = Rect.fromCenter(
          center: box.center,
          width: box.height * 1.15,
          height: box.height);
      final badge =
          RRect.fromRectAndRadius(square, Radius.circular(h * 0.14));
      canvas.drawRRect(badge, _fill(c1));
      canvas.drawRRect(badge, _line(Colors.white, h * 0.035));
      _write(canvas, '${d['number'] ?? ''}', square.deflate(h * 0.06),
          Colors.white,
          size: 0.75);
    }
    if (d['showSide'] == true &&
        ((d['side'] ?? '') as String).trim().isNotEmpty) {
      final box = band(h * 0.14, max(h * 1.6, edge * 0.62), 0.3, 0.72);
      canvas.drawRRect(
          RRect.fromRectAndRadius(box, Radius.circular(h * 0.1)),
          _fill(Colors.white.withValues(alpha: 0.94)));
      _write(canvas, d['side'] as String, box.deflate(h * 0.03), c1,
          size: 0.68, weight: FontWeight.w600);
    }
  }

  @override
  bool shouldRepaint(HeaderPainter old) => true;
}
