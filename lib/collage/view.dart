import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'layouts.dart';

// رسم الإطار من بياناته. كل شيء محفوظ كخريطة بسيطة داخل عنصر التصميم

typedef CollageData = Map<String, dynamic>;

CollageData newCollage([String layout = 'wheel8']) => <String, dynamic>{
      'layout': layout,
      'photos': <String, dynamic>{},
      'line': 0xFF1F2A8C,
      'lineW': 0.008,
      'edge': 0xFFFFFFFF,
      'edgeW': 0.014,
      'gap': 0.016,
      'shadow': 0.4,
      'shadowColor': 0xFF000000,
      'inner': 0.0,
      'innerColor': 0xFF000000,
      'sep': 0,
      'rings': <dynamic>[],
      'pieces': <String, dynamic>{},
      'spin': 0.0,
      'spread': 0.0,
      'bg': 0,
      'filter': 'none',
      'pop': false,
    };

double cNum(Map d, String k, [double fallback = 0]) =>
    ((d[k] ?? fallback) as num).toDouble();

List<Map> ringsOf(CollageData d) => ((d['rings'] ?? const []) as List).cast<Map>();

Map? pieceOf(CollageData d, int i) => (d['pieces'] as Map?)?['$i'] as Map?;

// يلوّن الفرشاة بلون مصمت أو بتدرج من عدة ألوان
Paint paintWith(Paint paint, int color, Map? grad, Rect rect) {
  if (grad == null) return paint..color = Color(color);
  final colors = [for (final c in grad['colors'] as List) Color(c as int)];
  final angle = cNum(grad, 'angle', 45) * pi / 180;
  final way = Alignment(cos(angle), sin(angle));
  final Gradient gradient = switch (grad['type']) {
    'radial' => RadialGradient(colors: colors, radius: 0.7),
    'sweep' => SweepGradient(colors: [...colors, colors.first]),
    _ => LinearGradient(begin: -way, end: way, colors: colors),
  };
  return paint..shader = gradient.createShader(rect);
}

Map<String, dynamic> photosOf(CollageData d) =>
    (d['photos'] as Map).cast<String, dynamic>();

Iterable<String> collagePhotos(Map data) => [
      for (final p in (data['photos'] as Map).values)
        (p as Map)['path'] as String
    ];

// خانات الشكل بمقاس حقيقي داخل مربع ضلعه side، بعد الدوران والتباعد
List<Path> collageSlots(CollageData d, double side) {
  final raw = layoutById(d['layout'] as String?).slots(cNum(d, 'gap', 0.016));
  final spin = cNum(d, 'spin') * pi / 180;
  final spread = cNum(d, 'spread');
  // هامش للحد الخارجي والظل والتباعد
  final rings = ringsOf(d).fold<double>(0, (sum, r) => sum + cNum(r, 'w'));
  final margin = cNum(d, 'edgeW') + cNum(d, 'lineW') + rings + 0.012;
  final scale = side * (1 - 2 * margin) / (1 + spread);
  return [
    for (final slot in raw)
      () {
        final centre = tightBounds(slot).center;
        final away = (centre - const Offset(0.5, 0.5)) * spread;
        final m = Matrix4.identity()
          ..translate(side / 2, side / 2)
          ..scale(scale, scale)
          ..rotateZ(spin)
          ..translate(away.dx - 0.5, away.dy - 0.5);
        return slot.transform(Float64List.fromList(m.storage));
      }()
  ];
}

const collageFilters = <String, (String, List<double>?)>{
  'none': ('أصلي', null),
  'bw': (
    'أبيض وأسود',
    [.21, .72, .07, 0, 0, .21, .72, .07, 0, 0, .21, .72, .07, 0, 0, 0, 0, 0, 1, 0]
  ),
  'sepia': (
    'بني قديم',
    [.39, .77, .19, 0, 0, .35, .69, .17, 0, 0, .27, .53, .13, 0, 0, 0, 0, 0, 1, 0]
  ),
  'warm': (
    'دافئ',
    [1.1, 0, 0, 0, 8, 0, 1.02, 0, 0, 2, 0, 0, .9, 0, -6, 0, 0, 0, 1, 0]
  ),
  'cool': (
    'بارد',
    [.9, 0, 0, 0, -6, 0, 1.0, 0, 0, 2, 0, 0, 1.12, 0, 10, 0, 0, 0, 1, 0]
  ),
  'vivid': (
    'ألوان حية',
    [1.3, -.25, -.05, 0, 0, -.1, 1.15, -.05, 0, 0, -.1, -.25, 1.35, 0, 0, 0, 0, 0, 1, 0]
  ),
};

class _SlotClip extends CustomClipper<Path> {
  const _SlotClip(this.path);
  final Path path;
  @override
  Path getClip(Size size) => path;
  @override
  bool shouldReclip(_SlotClip old) => true;
}

class _Under extends CustomPainter {
  const _Under(this.d, this.slots);
  final CollageData d;
  final List<Path> slots;

  static Paint _stroke(double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final all = Offset.zero & size;
    final bg = (d['bg'] ?? 0) as int;
    if (bg != 0 || d['bg_grad'] != null) {
      canvas.drawRect(
          all, paintWith(Paint(), bg, d['bg_grad'] as Map?, all));
    }
    final edge = cNum(d, 'edgeW') * side;
    final rings = ringsOf(d);
    var outer = edge;
    for (final r in rings) {
      outer += cNum(r, 'w') * side;
    }
    final shadow = cNum(d, 'shadow');
    if (shadow > 0) {
      final blur = MaskFilter.blur(BlurStyle.normal, side * 0.012);
      final base = Color((d['shadowColor'] ?? 0xFF000000) as int);
      final color = base.withOpacity(base.opacity * 0.6 * shadow);
      for (final s in slots) {
        final moved = s.shift(Offset(side * 0.006, side * 0.01));
        canvas.drawPath(moved, Paint()..color = color..maskFilter = blur);
        if (outer > 0) {
          canvas.drawPath(moved,
              _stroke(outer * 2)..color = color..maskFilter = blur);
        }
      }
    }
    // طبقات الحدود من الخارج إلى الداخل
    var width = outer;
    for (final r in rings.reversed) {
      final paint = _stroke(width * 2)..color = Color(r['c'] as int);
      for (final s in slots) {
        canvas.drawPath(s, paint);
      }
      width -= cNum(r, 'w') * side;
    }
    // الحد الأبيض يبقى بلونه حتى لا تلتحم القطع الملونة ببعضها
    if (edge > 0) {
      final paint = paintWith(
          _stroke(edge * 2), d['edge'] as int, d['edge_grad'] as Map?, all);
      for (final s in slots) {
        canvas.drawPath(s, paint);
      }
    }
    _separators(canvas, side, all);
    // خلفية كل خانة: لون القطعة إن اختير، وإلا تدرج هادئ
    for (final (i, s) in slots.indexed) {
      final piece = pieceOf(d, i);
      final r = s.getBounds();
      final hue = (200 + i * 37) % 360;
      canvas.drawPath(
          s,
          piece != null
              ? paintWith(Paint(), piece['c'] as int, piece['grad'] as Map?, r)
              : (Paint()
                ..shader = LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    HSLColor.fromAHSL(1, hue.toDouble(), 0.6, 0.82).toColor(),
                    HSLColor.fromAHSL(1, (hue + 30) % 360.0, 0.55, 0.62)
                        .toColor(),
                  ],
                ).createShader(r)));
    }
  }

  // لون الفواصل: يُرسم فقط حيث تتقارب قطعتان
  void _separators(Canvas canvas, double side, Rect all) {
    final color = (d['sep'] ?? 0) as int;
    final grad = d['sep_grad'] as Map?;
    if (color == 0 && grad == null) return;
    final reach = max(cNum(d, 'gap') * side, side * 0.006) * 1.15;
    final boxes = [for (final s in slots) s.getBounds().inflate(reach)];
    // طبقة واحدة تجمع كل التقاطعات حتى لا تتراكم الشفافية
    final alpha = grad == null ? Color(color).alpha : 255;
    canvas.saveLayer(all, Paint()..color = Color.fromARGB(alpha, 0, 0, 0));
    final ink = paintWith(_stroke(reach * 2), color | 0xFF000000, grad, all);
    for (var i = 0; i < slots.length; i++) {
      for (var j = i + 1; j < slots.length; j++) {
        if (!boxes[i].overlaps(boxes[j])) continue;
        final area = boxes[i].intersect(boxes[j]);
        canvas.saveLayer(area, Paint());
        canvas.drawPath(slots[i], ink);
        canvas.saveLayer(area, Paint()..blendMode = BlendMode.srcIn);
        canvas.drawPath(slots[j], ink);
        canvas.restore();
        canvas.restore();
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Under old) => true;
}

class _Over extends CustomPainter {
  const _Over(this.d, this.slots, this.selected);
  final CollageData d;
  final List<Path> slots;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final all = Offset.zero & size;
    final inner = cNum(d, 'inner');
    final width = cNum(d, 'lineW') * side;
    for (final (i, s) in slots.indexed) {
      final piece = pieceOf(d, i);
      final tint = piece == null ? 0.0 : cNum(piece, 'tint');
      if (inner <= 0 && tint <= 0) continue;
      canvas.save();
      canvas.clipPath(s);
      if (tint > 0) {
        // صبغة لون القطعة فوق صورتها
        final r = s.getBounds();
        canvas.saveLayer(
            r, Paint()..color = Color.fromRGBO(0, 0, 0, tint.clamp(0, 1)));
        canvas.drawPath(s,
            paintWith(Paint(), piece!['c'] as int, piece['grad'] as Map?, r));
        canvas.restore();
      }
      if (inner > 0) {
        final base = Color((d['innerColor'] ?? 0xFF000000) as int);
        canvas.drawPath(
            s,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = side * 0.05 * inner
              ..maskFilter =
                  MaskFilter.blur(BlurStyle.normal, side * 0.016 * inner)
              ..color = base.withOpacity(base.opacity * (0.4 + 0.5 * inner)));
      }
      canvas.restore();
    }
    for (final (i, s) in slots.indexed) {
      final piece = pieceOf(d, i);
      // الإطار الملوّن للقطعة عريض حتى يظهر لونه حول الصورة
      final w =
          piece == null ? width : max(width, cNum(d, 'pieceW', 0.024) * side);
      if (w <= 0) continue;
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..strokeJoin = StrokeJoin.round;
      if (piece == null) {
        canvas.drawPath(
            s,
            paintWith(line, d['line'] as int, d['line_grad'] as Map?, all));
        continue;
      }
      // لون القطعة داخل حدودها فقط فلا يغطي الفراغ بينها وبين جارتها
      canvas.save();
      canvas.clipPath(s);
      canvas.drawPath(
          s,
          paintWith(line..strokeWidth = w * 2, piece['c'] as int,
              piece['grad'] as Map?, s.getBounds()));
      canvas.restore();
    }
    final at = selected;
    if (at != null && at < slots.length) {
      canvas.drawPath(
          slots[at],
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = const Color(0xFFFF9500));
    }
  }

  @override
  bool shouldRepaint(_Over old) => true;
}

class CollageView extends StatelessWidget {
  const CollageView(this.data, {super.key, this.selected, this.adding = false});
  final CollageData data;
  final int? selected;
  // داخل الاستديو تظهر علامة الإضافة على الخانات الفارغة
  final bool adding;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final side = min(box.maxWidth, box.maxHeight);
        final slots = collageSlots(data, side);
        final photos = photosOf(data);
        return Center(
          child: SizedBox(
            width: side,
            height: side,
            child: Stack(children: [
              Positioned.fill(
                  child: CustomPaint(painter: _Under(data, slots))),
              for (final (i, slot) in slots.indexed)
                _slot(i, slot, photos['$i'] as Map?, side),
              Positioned.fill(
                  child: IgnorePointer(
                      child: CustomPaint(
                          painter: _Over(data, slots, selected)))),
            ]),
          ),
        );
      });

  Widget _slot(int i, Path slot, Map? photo, double side) {
    final r = tightBounds(slot);
    if (r.isEmpty) return const SizedBox.shrink();
    Widget child;
    if (photo == null) {
      if (!adding) return const SizedBox.shrink();
      child = Center(
          child: Icon(Icons.add_a_photo,
              color: Colors.white, size: min(34, r.shortestSide * 0.35)));
    } else {
      final zoom = cNum(photo, 'zoom', 1);
      child = Transform.translate(
        offset: Offset(cNum(photo, 'dx') * r.width, cNum(photo, 'dy') * r.height),
        child: Transform.scale(
          scale: zoom,
          child: Transform.flip(
            flipX: photo['flip'] == true,
            child: Image.file(
              File(photo['path'] as String),
              width: r.width,
              height: r.height,
              fit: BoxFit.cover,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.broken_image, color: Colors.white),
            ),
          ),
        ),
      );
      // إبراز اللون: الخانة الأولى ملونة والباقي أبيض وأسود
      final name = data['pop'] == true
          ? (i == 0 ? 'none' : 'bw')
          : (data['filter'] ?? 'none') as String;
      final matrix = collageFilters[name]?.$2;
      if (matrix != null) {
        child = ColorFiltered(
            colorFilter: ColorFilter.matrix(matrix), child: child);
      }
    }
    return Positioned.fromRect(
      rect: r,
      child: ClipPath(
          clipper: _SlotClip(slot.shift(-r.topLeft)), child: child),
    );
  }
}

// صورة مصغرة للشكل في قائمة الاختيار
class LayoutIcon extends CustomPainter {
  const LayoutIcon(this.layout, this.color);
  final CollageLayout layout;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    canvas.scale(side);
    for (final s in layout.slots(0.03)) {
      canvas.drawPath(s, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(LayoutIcon old) =>
      old.layout != layout || old.color != color;
}
