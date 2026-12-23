import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';

import 'font_manager.dart';
import 'newspaper_model.dart';
import 'shapes.dart';

List<Rect> _obstacles(Json text, List<dynamic> items) {
  final origin = Offset(num_(text, 'x'), num_(text, 'y'));
  return [
    for (final item in items)
      if ((item as Json)['type'] == 'image')
        Rect.fromLTWH(num_(item, 'x'), num_(item, 'y'), num_(item, 'w'),
                num_(item, 'h'))
            .inflate(6)
            .shift(-origin),
  ];
}

Widget _inner(Json e, List<dynamic> items, bool selected) {
  final color = Color(e['color'] as int);
  switch (e['type']) {
    case 'text':
      return ColoredBox(
        color: Color((e['bg'] ?? 0) as int),
        child: CustomPaint(
          painter: FlowPainter(
            text: e['text'] as String,
            style: FontManager.style(
              e['font'] as String,
              TextStyle(
                fontSize: num_(e, 'size'),
                color: color,
                fontWeight:
                    e['bold'] == true ? FontWeight.w700 : FontWeight.w400,
                fontStyle:
                    e['italic'] == true ? FontStyle.italic : FontStyle.normal,
                decoration: TextDecoration.combine([
                  if (e['underline'] == true) TextDecoration.underline,
                  if (e['strike'] == true) TextDecoration.lineThrough,
                ]),
              ),
            ),
            align: e['align'] as String,
            lineHeight: num_(e, 'size') * num_(e, 'spacing', 1.5),
            obstacles: e['wrap'] == true ? _obstacles(e, items) : const [],
            showOverflow: selected,
          ),
        ),
      );
    case 'image':
      return Image.file(
        File(e['path'] as String),
        fit: e['fit'] == 'contain' ? BoxFit.contain : BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            const Icon(Icons.broken_image, color: Colors.grey),
      );
    case 'frame':
      return CustomPaint(
        painter: FramePainter(
            e['frame'] as String, color, num_(e, 'thickness', 6)),
      );
    case 'draw':
      return CustomPaint(painter: _DrawPainter(e));
    default:
      return CustomPaint(
        painter: ShapePainter(
          (e['shape'] ?? e['type']) as String,
          color,
          e['filled'] == true,
          num_(e, 'thickness', 2),
        ),
      );
  }
}

// محتوى العنصر مع التدوير والشفافية والحدود والظل
Widget elementContent(Json e, List<dynamic> items, {bool selected = false}) {
  final border = num_(e, 'border');
  return Transform.rotate(
    angle: num_(e, 'angle') * pi / 180,
    child: Opacity(
      opacity: num_(e, 'opacity', 1).clamp(0.05, 1.0).toDouble(),
      child: DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: e['shadow'] == true
              ? const [
                  BoxShadow(
                      color: Colors.black38,
                      blurRadius: 6,
                      offset: Offset(3, 3))
                ]
              : null,
        ),
        position: DecorationPosition.background,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            border: border > 0
                ? Border.all(
                    color: Color((e['borderColor'] ?? 0xFF000000) as int),
                    width: border)
                : null,
          ),
          child: SizedBox.expand(child: _inner(e, items, selected)),
        ),
      ),
    ),
  );
}

// يرص الكلمات سطراً سطراً ويتجنب الصور
class FlowPainter extends CustomPainter {
  FlowPainter({
    required this.text,
    required this.style,
    required this.align,
    required this.lineHeight,
    required this.obstacles,
    required this.showOverflow,
  });

  final String text;
  final TextStyle style;
  final String align;
  final double lineHeight;
  final List<Rect> obstacles;
  final bool showOverflow;

  // الكلمات اللاتينية المتتالية تبقى معاً
  List<String> _tokens(String paragraph) {
    final latin = RegExp('[A-Za-z]');
    final result = <String>[];
    for (final word in paragraph.split(' ')) {
      if (word.isEmpty) continue;
      if (result.isNotEmpty &&
          latin.hasMatch(word) &&
          latin.hasMatch(result.last)) {
        result.last = '${result.last} $word';
      } else {
        result.add(word);
      }
    }
    return result;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fontSize = style.fontSize!;
    final space = fontSize * 0.27;
    var y = 0.0;

    for (final paragraph in text.split('\n')) {
      final words = [
        for (final t in _tokens(paragraph))
          TextPainter(
            text: TextSpan(text: t, style: style),
            textDirection: TextDirection.rtl,
          )..layout(),
      ];
      if (words.isEmpty) {
        y += lineHeight;
        continue;
      }
      var i = 0;
      while (i < words.length) {
        if (y + lineHeight > size.height + 2) {
          if (showOverflow) {
            canvas.drawCircle(Offset(8, size.height - 8), 6,
                Paint()..color = Colors.red);
          }
          return;
        }
        for (final s in lineSegments(obstacles, y, lineHeight, size.width)) {
          final width = s.$2 - s.$1;
          if (width < fontSize * 2 && width < size.width) continue;
          final first = i;
          var used = 0.0;
          while (i < words.length) {
            final next = used + (i == first ? 0 : space) + words[i].width;
            if (next > width) break;
            used = next;
            i++;
          }
          if (i == first && width >= size.width - 1) {
            used = words[i].width;
            i++;
          }
          final count = i - first;
          if (count == 0) continue;

          var gap = space;
          if (align == 'justify' && i < words.length && count > 1) {
            gap = space + (width - used) / (count - 1);
          }
          var x = align == 'center'
              ? s.$2 - (width - used) / 2
              : align == 'left'
                  ? s.$1 + used
                  : s.$2;
          for (var k = first; k < i; k++) {
            x -= words[k].width;
            words[k].paint(canvas, Offset(x, y));
            x -= gap;
          }
          if (i >= words.length) break;
        }
        y += lineHeight;
      }
    }
  }

  @override
  bool shouldRepaint(FlowPainter old) => true;
}

class _DrawPainter extends CustomPainter {
  _DrawPainter(this.e);
  final Json e;

  @override
  void paint(Canvas canvas, Size size) {
    final v = e['points'] as List<dynamic>;
    final path = Path()
      ..moveTo((v[0] as num) * size.width, (v[1] as num) * size.height);
    for (var i = 2; i < v.length; i += 2) {
      path.lineTo((v[i] as num) * size.width, (v[i + 1] as num) * size.height);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = Color(e['color'] as int)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = num_(e, 'thickness', 2),
    );
  }

  @override
  bool shouldRepaint(_DrawPainter old) => true;
}

// الشبكة وأدلة الأعمدة، لا تظهر في التصدير
class GuidePainter extends CustomPainter {
  GuidePainter(this.grid, this.columns);
  final bool grid;
  final int columns;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x332196F3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    if (grid) {
      for (var x = 0.0; x <= size.width; x += 10) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
      for (var y = 0.0; y <= size.height; y += 10) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
    }
    if (columns > 0) {
      paint.color = const Color(0x88E91E63);
      const gap = 12.0;
      final width =
          (size.width - pageMargin * 2 - gap * (columns - 1)) / columns;
      for (var i = 0; i < columns; i++) {
        canvas.drawRect(
          Rect.fromLTWH(pageMargin + i * (width + gap), pageMargin, width,
              size.height - pageMargin * 2),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(GuidePainter old) =>
      old.grid != grid || old.columns != columns;
}

// مسطرة بالمليمتر
class RulerPainter extends CustomPainter {
  RulerPainter({required this.vertical});
  final bool vertical;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
        Offset.zero & size, Paint()..color = const Color(0xFF1B2130));
    final paint = Paint()
      ..color = Colors.white54
      ..strokeWidth = 0.5;
    final length = vertical ? size.height : size.width;
    for (var mm = 0; mm * ptPerMm <= length; mm += 5) {
      final at = mm * ptPerMm;
      final tick = mm % 50 == 0 ? 8.0 : (mm % 10 == 0 ? 5.0 : 3.0);
      canvas.drawLine(
        vertical ? Offset(size.width - tick, at) : Offset(at, size.height - tick),
        vertical ? Offset(size.width, at) : Offset(at, size.height),
        paint,
      );
      if (mm % 50 == 0) {
        final label = TextPainter(
          text: TextSpan(
              text: '$mm',
              style: const TextStyle(fontSize: 6, color: Colors.white70)),
          textDirection: TextDirection.ltr,
        )..layout();
        label.paint(canvas,
            vertical ? Offset(1, at + 1) : Offset(at + 1.5, 0));
      }
    }
  }

  @override
  bool shouldRepaint(RulerPainter old) => false;
}

class LivePainter extends CustomPainter {
  LivePainter(this.points);
  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.black,
    );
  }

  @override
  bool shouldRepaint(LivePainter old) => true;
}
