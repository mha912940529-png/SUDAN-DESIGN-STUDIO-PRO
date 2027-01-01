import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../newspaper_model.dart';
import 'masks.dart';

// المسارات المنحنية: عنصر مستقل بعقد Bézier (نفس عقد الأقنعة)، مفتوح أو مغلق.
// العقد بنسب من مربع العنصر فتتبع تغيير حجمه، وسماكة الخط ثابتة

// (الاسم، العقد، مغلق، العرض من عرض المحتوى، الارتفاع من العرض)
typedef PathPreset = ({
  String name,
  MaskContour Function() nodes,
  bool closed,
  double width,
  double aspect
});

// أرباع دائرة من القطع الناقص: [أعلى، يمين، أسفل، يسار]
MaskContour _round(List<int> order, double cx, double cy, double rx, double ry) {
  final full = ellipse(cx, cy, rx, ry);
  return [for (final i in order) [...full[i]]];
}

final pathPresets = <PathPreset>[
  (
    name: 'قوس كبير',
    nodes: () => _round([3, 0, 1], 0.5, 1, 0.5, 1),
    closed: false,
    width: 1,
    aspect: 0.5
  ),
  (
    name: 'قوس سفلي',
    nodes: () => _round([1, 2, 3], 0.5, 0, 0.5, 1),
    closed: false,
    width: 1,
    aspect: 0.4
  ),
  (
    name: 'قوس جانبي',
    nodes: () => _round([0, 1, 2], 0, 0.5, 1, 0.5),
    closed: false,
    width: 0.45,
    aspect: 2
  ),
  (
    name: 'ثلاثة أرباع',
    nodes: () => _round([3, 0, 1, 2], 0.5, 0.5, 0.5, 0.5),
    closed: false,
    width: 0.7,
    aspect: 1
  ),
  (
    name: 'دائرة',
    nodes: () => ellipse(0.5, 0.5, 0.5, 0.5),
    closed: true,
    width: 0.7,
    aspect: 1
  ),
  (
    name: 'موجة فاصلة',
    nodes: () => [
          [0, 0.5, 0, 0.5, 0.11, 0],
          [0.33, 0.5, 0.22, 1, 0.44, 0],
          [0.67, 0.5, 0.56, 1, 0.78, 0],
          [1, 0.5, 0.89, 1, 1, 0.5],
        ],
    closed: false,
    width: 1,
    aspect: 0.14
  ),
  (
    name: 'فاصل منحني',
    nodes: () => [
          [0, 0.75, 0, 0.75, 0.3, 0],
          [1, 0.25, 0.7, 1, 1, 0.25],
        ],
    closed: false,
    width: 1,
    aspect: 0.25
  ),
  (
    name: 'حرف S',
    nodes: () => [
          [0.9, 0.05, 0.9, 0.05, 0.4, -0.1],
          [0.5, 0.5, 0, 0.3, 1, 0.7],
          [0.1, 0.95, 0.6, 1.1, 0.1, 0.95],
        ],
    closed: false,
    width: 0.55,
    aspect: 1.4
  ),
  (
    name: 'خط مستقيم',
    nodes: () => [corner(0, 0.5), corner(1, 0.5)],
    closed: false,
    width: 0.8,
    aspect: 0.2
  ),
];

Json pathElement(PathPreset p, double x, double y, double w, double h) =>
    box('path', x, y, w, h, {
      'nodes': p.nodes(),
      'closed': p.closed,
      'color': 0xFFD92D20,
      'stroke': 6.0,
    });

MaskContour nodesOf(Json e) => contoursOf({
      'paths': [e['nodes']]
    }).first;

Path bezierPath(MaskContour c, bool closed, Size s) {
  if (closed) {
    return contourPath([c], s)..fillType = PathFillType.nonZero;
  }
  final path = Path();
  if (c.length < 2) return path;
  path.moveTo(c[0][0] * s.width, c[0][1] * s.height);
  for (var i = 0; i < c.length - 1; i++) {
    final a = c[i], b = c[i + 1];
    path.cubicTo(a[4] * s.width, a[5] * s.height, b[2] * s.width,
        b[3] * s.height, b[0] * s.width, b[1] * s.height);
  }
  return path;
}

Path _dashes(Path source, double dash, double gap) {
  final out = Path();
  for (final m in source.computeMetrics()) {
    for (var at = 0.0; at < m.length; at += dash + gap) {
      out.addPath(m.extractPath(at, min(at + dash, m.length)), Offset.zero);
    }
  }
  return out;
}

class PathPainter extends CustomPainter {
  PathPainter(this.e)
      : key = '${e['nodes']}|${e['closed']}|${e['color']}|${e['stroke']}|'
            '${e['line']}|${e['startCap']}|${e['endCap']}|${e['fill']}|'
            '${e['lineShadow']}';
  final Json e;
  final String key;

  @override
  void paint(Canvas canvas, Size size) {
    final closed = e['closed'] == true;
    final path = bezierPath(nodesOf(e), closed, size);
    final width = num_(e, 'stroke', 6);
    final style = (e['line'] ?? 'solid') as String;
    final color = Color(e['color'] as int);
    final fill = (e['fill'] ?? 0) as int;
    if (fill != 0) canvas.drawPath(path, Paint()..color = Color(fill));
    if (width <= 0) return;

    final drawn = switch (style) {
      'dashed' => _dashes(path, width * 3, width * 2),
      'dotted' => _dashes(path, 0.01, width * 2),
      _ => path,
    };
    Paint line(Color c, double w) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = style == 'dashed' ? StrokeCap.butt : StrokeCap.round
      ..color = c;

    final shadow = num_(e, 'lineShadow');
    if (shadow > 0) {
      canvas.drawPath(
          drawn.shift(Offset(shadow / 2, shadow / 2)),
          line(const Color(0x73000000), width)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, shadow / 2));
    }
    if (style == 'double') {
      // خط عريض يفرغ وسطه فيصير خطين
      canvas.saveLayer(null, Paint());
      canvas.drawPath(drawn, line(color, width));
      canvas.drawPath(drawn,
          line(color, width * 0.4)..blendMode = ui.BlendMode.clear);
      canvas.restore();
    } else {
      canvas.drawPath(drawn, line(color, width));
    }
    if (closed) return;
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final m = metrics.first;
    void cap(String? kind, double at, double direction) {
      final t = m.getTangentForOffset(at);
      if (t == null || kind == null || kind == 'none') return;
      final paint = Paint()..color = color;
      if (kind == 'dot') {
        canvas.drawCircle(t.position, width * 1.2 + 2, paint);
        return;
      }
      final v = t.vector * direction, n = Offset(-v.dy, v.dx);
      final long = width * 3 + 6, wide = width * 1.6 + 4;
      final tip = t.position + v * long * 0.7, base = t.position - v * long * 0.3;
      canvas.drawPath(
          Path()
            ..addPolygon(
                [tip, base + n * wide, base - n * wide], true),
          paint);
    }

    cap(e['startCap'] as String?, 0, -1);
    cap(e['endCap'] as String?, m.length, 1);
  }

  @override
  bool shouldRepaint(PathPainter old) => old.key != key;
}

// هل اللمسة على الخط (أو داخل التعبئة)؟ حتى لا يحجب القوس الصور التي داخله
bool pathHit(Json e, Size size, Offset at) {
  final centre = size.center(Offset.zero);
  final a = -num_(e, 'angle') * pi / 180;
  final d = at - centre;
  var p = centre +
      Offset(d.dx * cos(a) - d.dy * sin(a), d.dx * sin(a) + d.dy * cos(a));
  if (e['flipX'] == true) p = Offset(size.width - p.dx, p.dy);
  if (e['flipY'] == true) p = Offset(p.dx, size.height - p.dy);
  final path = bezierPath(nodesOf(e), e['closed'] == true, size);
  if ((e['fill'] ?? 0) != 0 && path.contains(p)) return true;
  final reach = max(14.0, num_(e, 'stroke', 6));
  for (final m in path.computeMetrics()) {
    for (var s = 0.0; s <= m.length; s += 6) {
      if ((m.getTangentForOffset(s)!.position - p).distance <= reach) {
        return true;
      }
    }
  }
  return false;
}

class PathHit extends SingleChildRenderObjectWidget {
  const PathHit(this.element, {super.key, required super.child});
  final Json element;

  @override
  RenderPathHit createRenderObject(BuildContext context) =>
      RenderPathHit(element);

  @override
  void updateRenderObject(BuildContext context, RenderPathHit renderObject) =>
      renderObject.element = element;
}

class RenderPathHit extends RenderProxyBox {
  RenderPathHit(this.element);
  Json element;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      pathHit(element, size, position) &&
      super.hitTest(result, position: position);
}

// رسم الإصبع (بوحدات المربع) إلى عقد ناعمة، مع المربع الذي يحيط بها
({MaskContour nodes, bool closed, Rect bounds})? freehandPath(
    List<Offset> points) {
  if (points.length < 2) return null;
  var bounds = Rect.fromPoints(points.first, points.first);
  for (final p in points) {
    bounds = bounds.expandToInclude(Rect.fromPoints(p, p));
  }
  final size = max(bounds.width, bounds.height);
  if (size < 20) return null;
  // خط أفقي أو رأسي تماماً يبقى له مربع
  final box = Rect.fromCenter(
      center: bounds.center,
      width: max(bounds.width, 24),
      height: max(bounds.height, 24));
  var kept = simplify(points, size * 0.015);
  final closed =
      kept.length > 3 && (points.first - points.last).distance < size * 0.12;
  if (closed) kept = kept.sublist(0, kept.length - 1);
  final unit = [
    for (final p in kept)
      Offset((p.dx - box.left) / box.width, (p.dy - box.top) / box.height)
  ];
  if (closed) return (nodes: smooth(unit), closed: true, bounds: box);
  final n = unit.length;
  return (
    nodes: [
      for (var i = 0; i < n; i++)
        () {
          final p = unit[i];
          final t = i == 0 || i == n - 1
              ? Offset.zero
              : (unit[i + 1] - unit[i - 1]) / 6;
          return [p.dx, p.dy, p.dx - t.dx, p.dy - t.dy, p.dx + t.dx, p.dy + t.dy];
        }()
    ],
    closed: false,
    bounds: box,
  );
}

class _PresetIcon extends CustomPainter {
  const _PresetIcon(this.preset, this.color);
  final PathPreset preset;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    var w = size.width, h = w * preset.aspect;
    if (h > size.height) {
      h = size.height;
      w = h / preset.aspect;
    }
    canvas.translate((size.width - w) / 2, (size.height - h) / 2);
    canvas.drawPath(
        bezierPath(preset.nodes(), preset.closed, Size(w, h)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = color);
  }

  @override
  bool shouldRepaint(_PresetIcon old) => false;
}

// اختيار المسار: ترتيب القالب، أو -1 للرسم بالإصبع
Future<int?> pickPath(BuildContext context) => showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        final color = Theme.of(ctx).colorScheme.onSurface;
        Widget tile(String key, String label, Widget icon, int value) =>
            InkWell(
              key: ValueKey('path-$key'),
              onTap: () => Navigator.pop(ctx, value),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(width: 56, height: 44, child: Center(child: icon)),
                const SizedBox(height: 4),
                Text(label, style: const TextStyle(fontSize: 10)),
              ]),
            );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 14),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('المسارات المنحنية',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                alignment: WrapAlignment.center,
                children: [
                  tile('draw', 'ارسم بإصبعك', Icon(Icons.gesture, color: color),
                      -1),
                  for (final (i, p) in pathPresets.indexed)
                    tile(
                        '$i',
                        p.name,
                        CustomPaint(
                            size: const Size(52, 40),
                            painter: _PresetIcon(p, color)),
                        i),
                ],
              ),
            ]),
          ),
        );
      },
    );
