import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

// تأثيرات التركيب: كلها رسم حي فوق الصورة بقيم قابلة للتعديل

typedef Fx = Map<String, dynamic>;

// مؤشر واحد: المفتاح والاسم وأدنى وأعلى قيمة والافتراضي
typedef FxBar = (String, String, double, double, double);

class FxKind {
  const FxKind(this.name, this.icon,
      {this.bars = const [],
      this.colors = const [],
      this.choices = const {},
      this.image = false,
      this.text = false,
      this.seed = false});
  final String name;
  final IconData icon;
  final List<FxBar> bars;
  // مفتاح اللون واسمه ولونه الافتراضي
  final List<(String, String, int)> colors;
  // مفتاح الاختيار وأسماء قيمه بالترتيب
  final Map<String, List<String>> choices;
  final bool image, text, seed;
}

const fxKinds = <String, FxKind>{
  'zipper': FxKind('سحاب', Icons.vertical_align_center,
      bars: [
        ('open', 'اتساع الفتحة', 0, 1, 0.6),
        ('depth', 'عمق الفتح', 0.1, 1, 0.7),
        ('pos', 'مكان السحاب', 0.1, 0.9, 0.5),
      ],
      colors: [
        ('teeth', 'لون السحاب', 0xFFD4AF37),
        ('under', 'لون ما تحته', 0xFF111827),
      ],
      image: true),
  'slices': FxKind('شرائح', Icons.view_column,
      bars: [
        ('count', 'عدد الشرائح', 2, 14, 6),
        ('gap', 'الفراغ', 0, 1, 0.3),
        ('stagger', 'إزاحة متبادلة', 0, 1, 0.35),
        ('amp', 'عمق التعرج', 0, 1, 0.5),
      ],
      choices: {
        'edge': ['مستقيمة', 'متعرجة', 'موجية', 'مائلة'],
        'flat': ['طولية', 'عرضية'],
      }),
  'rings': FxKind('تداخل دائري', Icons.track_changes, bars: [
    ('count', 'عدد الحلقات', 2, 10, 4),
    ('twist', 'دوران الحلقات', -90, 90, 18),
    ('gap', 'الفراغ', 0, 1, 0.25),
  ]),
  'letters': FxKind('داخل الحروف', Icons.title,
      bars: [('size', 'حجم الكتابة', 0.4, 1.4, 1)], text: true),
  'torn': FxKind('ورق ممزق', Icons.description,
      bars: [
        ('rough', 'خشونة التمزق', 0.05, 1, 0.5),
        ('paper', 'حافة الورق', 0, 1, 0.4),
      ],
      colors: [('color', 'لون الورق', 0xFFFFFFFF)],
      choices: {
        'sides': ['كل الجهات', 'الأسفل', 'أعلى وأسفل', 'الجانبين'],
      },
      seed: true),
  'frames': FxKind('إطارات متعددة', Icons.filter_frames,
      bars: [
        ('count', 'عدد الإطارات', 1, 5, 2),
        ('width', 'السماكة', 0.1, 1, 0.4),
        ('gap', 'الفراغ', 0, 1, 0.4),
        ('radius', 'استدارة الزوايا', 0, 1, 0),
      ],
      colors: [
        ('color', 'اللون الأول', 0xFF111827),
        ('color2', 'اللون الثاني', 0xFFD4AF37),
      ]),
  'bend': FxKind('صورة منحنية', Icons.waves,
      bars: [('amount', 'مقدار الانحناء', -1, 1, 0.6)],
      choices: {
        'shape': ['قوس', 'موجة'],
      }),
  'lift': FxKind('ظل ورقة مرفوعة', Icons.layers,
      bars: [('power', 'قوة الظل', 0.1, 1, 0.6)]),
  'blend': FxKind('دمج صورتين', Icons.compare,
      bars: [
        ('pos', 'مكان الدمج', 0, 1, 0.5),
        ('soft', 'نعومة الدمج', 0.02, 1, 0.5),
        ('angle', 'اتجاه الدمج', 0, 360, 0),
        ('opacity', 'قوة الصورة الثانية', 0.1, 1, 1),
      ],
      image: true),
  'splash': FxKind('جزء ملوّن', Icons.color_lens, bars: [
    ('x', 'يمين/يسار', 0, 1, 0.5),
    ('y', 'أعلى/أسفل', 0, 1, 0.45),
    ('r', 'حجم الملوّن', 0.08, 1, 0.35),
    ('soft', 'نعومة الحافة', 0.02, 1, 0.3),
  ]),
  'geo': FxKind('تكوين هندسي', Icons.hexagon,
      bars: [
        ('cells', 'عدد القطع', 2, 7, 4),
        ('gap', 'الفراغ', 0, 1, 0.3),
        ('burst', 'تناثر', 0, 1, 0.2),
      ],
      choices: {
        'shape': ['مثلثات', 'معينات', 'سداسيات'],
      },
      seed: true),
};

double fxValue(Fx fx, String key) {
  final bar = fxKinds[fx['type']]!.bars.firstWhere((b) => b.$1 == key);
  return ((fx[key] ?? bar.$5) as num).toDouble();
}

int fxColor(Fx fx, String key) => (fx[key] ??
    fxKinds[fx['type']]!.colors.firstWhere((c) => c.$1 == key).$3) as int;

int _choice(Fx fx, String key) => (fx[key] ?? 0) as int;

// الصور الإضافية التي يستعملها التأثير (لتحميلها قبل التصدير)
String? fxImage(Map e) => (e['fx'] as Map?)?['image'] as String?;

Widget applyFx(Map<String, dynamic> e, Widget child) {
  final fx = (e['fx'] as Map?)?.cast<String, dynamic>();
  if (fx == null || !fxKinds.containsKey(fx['type'])) return child;
  return LayoutBuilder(builder: (context, box) {
    final size = box.biggest;
    if (size.isEmpty || !size.isFinite) return child;
    final full = SizedBox.fromSize(size: size, child: child);
    return SizedBox.fromSize(
      size: size,
      child: switch (fx['type']) {
        'zipper' => _zipper(fx, size, full),
        'slices' => _slices(fx, size, full),
        'rings' => _rings(fx, size, full),
        'letters' => _letters(fx, size, full),
        'torn' => _torn(fx, size, full),
        'frames' => _frames(fx, size, child),
        'bend' => _bend(fx, size, full),
        'lift' => _lift(fx, size, child),
        'blend' => _blend(fx, size, full),
        'splash' => _splash(fx, full),
        _ => _geo(fx, size, full),
      },
    );
  });
}

class _Fixed extends CustomClipper<Path> {
  const _Fixed(this.path);
  final Path path;
  @override
  Path getClip(Size size) => path;
  @override
  bool shouldReclip(_Fixed old) => true;
}

class _Draw extends CustomPainter {
  const _Draw(this.draw);
  final void Function(Canvas, Size) draw;
  @override
  void paint(Canvas canvas, Size size) => draw(canvas, size);
  @override
  bool shouldRepaint(_Draw old) => true;
}

Widget _clip(Path path, Widget child) =>
    ClipPath(clipper: _Fixed(path), child: child);

Widget _second(Fx fx) => Image.file(File(fx['image'] as String),
    fit: BoxFit.cover,
    filterQuality: FilterQuality.medium,
    errorBuilder: (_, __, ___) => const Icon(Icons.broken_image));

Widget _zipper(Fx fx, Size size, Widget child) {
  final w = size.width, h = size.height;
  final depth = h * fxValue(fx, 'depth');
  final half = w * fxValue(fx, 'open') / 2;
  final cx = w * fxValue(fx, 'pos');
  final left = Path()
    ..moveTo(cx - half, 0)
    ..quadraticBezierTo(cx - half * 0.75, depth * 0.72, cx, depth);
  final right = Path()
    ..moveTo(cx + half, 0)
    ..quadraticBezierTo(cx + half * 0.75, depth * 0.72, cx, depth);
  final opening = Path()
    ..moveTo(cx - half, 0)
    ..quadraticBezierTo(cx - half * 0.75, depth * 0.72, cx, depth)
    ..quadraticBezierTo(cx + half * 0.75, depth * 0.72, cx + half, 0)
    ..close();
  final teeth = Color(fxColor(fx, 'teeth'));
  final unit = min(w, h) * 0.022;
  return Stack(fit: StackFit.expand, children: [
    _clip(
        opening,
        fx['image'] == null
            ? ColoredBox(color: Color(fxColor(fx, 'under')))
            : _second(fx)),
    _clip(
        Path.combine(
            PathOperation.difference, Path()..addRect(Offset.zero & size),
            opening),
        child),
    CustomPaint(painter: _Draw((canvas, _) {
      final fill = Paint()..color = teeth;
      final shade = Paint()
        ..color = Colors.black38
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, unit * 0.3);
      void row(Path path, double side) {
        for (final m in path.computeMetrics()) {
          for (var d = unit * 0.5; d < m.length; d += unit * 1.25) {
            final t = m.getTangentForOffset(d)!;
            canvas.save();
            canvas.translate(t.position.dx, t.position.dy);
            canvas.rotate(-t.angle);
            final tooth = RRect.fromRectAndRadius(
                Rect.fromCenter(
                    center: Offset(0, side * unit * 0.35),
                    width: unit * 0.65,
                    height: unit * 1.1),
                Radius.circular(unit * 0.2));
            canvas.drawRRect(tooth.shift(const Offset(1, 1)), shade);
            canvas.drawRRect(tooth, fill);
            canvas.restore();
          }
        }
      }

      row(left, 1);
      row(right, -1);
      // الجزء المغلق من السحاب ثم المقبض
      if (depth < h - unit) {
        row(
            Path()
              ..moveTo(cx, depth)
              ..lineTo(cx, h),
            0);
      }
      final pull = RRect.fromRectAndRadius(
          Rect.fromLTWH(
              cx - unit * 0.8, depth - unit * 0.6, unit * 1.6, unit * 3.4),
          Radius.circular(unit * 0.7));
      canvas.drawRRect(pull.shift(const Offset(2, 3)), shade);
      canvas.drawRRect(pull, fill);
      canvas.drawCircle(Offset(cx, depth + unit * 1.8), unit * 0.35,
          Paint()..color = Colors.black45);
    })),
  ]);
}

Widget _slices(Fx fx, Size size, Widget child) {
  final flat = _choice(fx, 'flat') == 1;
  final edge = _choice(fx, 'edge');
  // u عبر الشرائح و v على طولها
  final across = flat ? size.height : size.width;
  final along = flat ? size.width : size.height;
  final count = fxValue(fx, 'count').round();
  final step = across / count;
  final gap = step * 0.3 * fxValue(fx, 'gap');
  final shift = along * 0.12 * fxValue(fx, 'stagger');
  final amp = edge == 0 ? 0.0 : step * 0.45 * fxValue(fx, 'amp');
  double bend(double t) => switch (edge) {
        1 => amp * (2 * ((t * 8) % 2 - 1).abs() - 1),
        2 => amp * sin(t * pi * 4),
        3 => amp * 2 * (t - 0.5),
        _ => 0,
      };
  Offset at(double u, double v) => flat ? Offset(v, u) : Offset(u, v);
  return Stack(clipBehavior: Clip.none, fit: StackFit.expand, children: [
    for (var i = 0; i < count; i++)
      () {
        const n = 48;
        final points = <Offset>[
          for (var k = 0; k <= n; k++)
            at(
                i == 0 ? 0 : step * i + gap / 2 + bend(k / n),
                along * k / n),
          for (var k = n; k >= 0; k--)
            at(
                i == count - 1
                    ? across
                    : step * (i + 1) - gap / 2 + bend(k / n),
                along * k / n),
        ];
        return Transform.translate(
          offset: flat
              ? Offset(i.isOdd ? shift : -shift, 0)
              : Offset(0, i.isOdd ? shift : -shift),
          child: _clip(Path()..addPolygon(points, true), child),
        );
      }(),
  ]);
}

Widget _rings(Fx fx, Size size, Widget child) {
  final count = fxValue(fx, 'count').round();
  final radius = size.shortestSide / 2;
  final step = radius / count;
  final gap = step * 0.35 * fxValue(fx, 'gap');
  final centre = size.center(Offset.zero);
  Rect circle(double r) => Rect.fromCircle(center: centre, radius: r);
  return Stack(fit: StackFit.expand, children: [
    for (var i = 0; i < count; i++)
      _clip(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addOval(circle(step * (i + 1) - (i == count - 1 ? 0 : gap / 2)))
          ..addOval(circle(i == 0 ? 0 : step * i + gap / 2)),
        Transform.rotate(
            angle: fxValue(fx, 'twist') * pi / 180 * i, child: child),
      ),
  ]);
}

Widget _letters(Fx fx, Size size, Widget child) {
  final text = ((fx['text'] ?? '') as String).trim();
  const sharp = 3.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(sharp);
  final painter = TextPainter(
    text: TextSpan(
        text: text.isEmpty ? '2027' : text,
        style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: 200,
            height: 1.15,
            fontWeight: FontWeight.w900,
            color: Colors.white)),
    textDirection: TextDirection.rtl,
    textAlign: TextAlign.center,
  )..layout();
  // الكتابة تملأ المربع
  final fit = min(size.width / painter.width, size.height / painter.height) *
      fxValue(fx, 'size');
  canvas.translate((size.width - painter.width * fit) / 2,
      (size.height - painter.height * fit) / 2);
  canvas.scale(fit);
  painter.paint(canvas, Offset.zero);
  final mask = recorder.endRecording().toImageSync(
      max(1, (size.width * sharp).ceil()), max(1, (size.height * sharp).ceil()));
  painter.dispose();
  return ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (_) => ImageShader(
        mask,
        TileMode.decal,
        TileMode.decal,
        Float64List.fromList(
            Matrix4.diagonal3Values(1 / sharp, 1 / sharp, 1).storage),
        filterQuality: FilterQuality.medium),
    child: child,
  );
}

// حافة ممزقة: نقاط متتالية بانحراف عشوائي ثابت لكل بذرة
Path _tornPath(Rect r, double rough, int sides, Random random) {
  final unit = r.shortestSide / 45;
  bool torn(int side) => switch (sides) {
        1 => side == 2,
        2 => side == 0 || side == 2,
        3 => side == 1 || side == 3,
        _ => true,
      };
  final corners = [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
  final points = <Offset>[];
  for (var side = 0; side < 4; side++) {
    final a = corners[side], b = corners[(side + 1) % 4];
    final d = b - a;
    final inward = Offset(-d.dy, d.dx) / max(1e-6, d.distance);
    final n = torn(side) ? max(2, (d.distance / unit).round()) : 1;
    for (var i = 0; i < n; i++) {
      final jitter = torn(side) ? random.nextDouble() * unit * 2.4 * rough : 0;
      points.add(a + d * (i / n) + inward * jitter.toDouble());
    }
  }
  return Path()..addPolygon(points, true);
}

Widget _torn(Fx fx, Size size, Widget child) {
  final rough = fxValue(fx, 'rough');
  final paper = size.shortestSide * 0.06 * fxValue(fx, 'paper');
  final sides = _choice(fx, 'sides');
  final seed = (fx['seed'] ?? 7) as int;
  final outer =
      _tornPath(Offset.zero & size, rough, sides, Random(seed));
  final inner = _tornPath(
      (Offset.zero & size).deflate(paper), rough, sides, Random(seed + 1));
  return Stack(fit: StackFit.expand, children: [
    CustomPaint(painter: _Draw((canvas, _) {
      canvas.drawPath(
          outer.shift(const Offset(3, 4)),
          Paint()
            ..color = Colors.black38
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      canvas.drawPath(outer, Paint()..color = Color(fxColor(fx, 'color')));
    })),
    _clip(Path.combine(PathOperation.intersect, outer, inner), child),
  ]);
}

Widget _frames(Fx fx, Size size, Widget child) {
  final count = fxValue(fx, 'count').round();
  final unit = size.shortestSide / 100;
  final width = unit * 4 * fxValue(fx, 'width');
  final gap = unit * 3 * fxValue(fx, 'gap');
  final radius = size.shortestSide * 0.3 * fxValue(fx, 'radius');
  final inset = count * (width + gap);
  Radius corner(double depth) => Radius.circular(max(0, radius - depth));
  return Stack(fit: StackFit.expand, children: [
    CustomPaint(painter: _Draw((canvas, _) {
      for (var i = 0; i < count; i++) {
        final depth = i * (width + gap) + width / 2;
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                (Offset.zero & size).deflate(depth), corner(depth)),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = width
              ..color = Color(fxColor(fx, i.isEven ? 'color' : 'color2')));
      }
    })),
    Padding(
      padding: EdgeInsets.all(inset),
      child: ClipRRect(
          borderRadius: BorderRadius.all(corner(inset)), child: child),
    ),
  ]);
}

Widget _bend(Fx fx, Size size, Widget child) {
  const strips = 72;
  final amount = fxValue(fx, 'amount');
  final wave = _choice(fx, 'shape') == 1;
  final deep = size.height * 0.24 * amount.abs();
  final tall = size.height - deep;
  final scale = tall / size.height;
  final step = size.width / strips;
  double drop(double t) {
    final curve = wave ? (sin(t * pi * 2) + 1) / 2 : 1 - sin(t * pi);
    return deep * (amount >= 0 ? curve : 1 - curve);
  }

  // الشرائح متدرجة، فنقصها بمنحنى ناعم يخفي أطراف الدرجات
  final inset = deep * pi / (strips * 2) + 0.5;
  final outline = Path()
    ..addPolygon([
      for (var i = 0; i <= strips * 2; i++)
        Offset(step * i / 2, drop(i / (strips * 2)) + inset),
      for (var i = strips * 2; i >= 0; i--)
        Offset(step * i / 2, drop(i / (strips * 2)) + tall - inset),
    ], true);
  return _clip(
    outline,
    Stack(fit: StackFit.expand, children: [
      for (var i = 0; i < strips; i++)
        _clip(
          Path()
            ..addRect(
                Rect.fromLTWH(step * i - 0.4, 0, step + 0.8, size.height)),
          Transform(
            transform: Matrix4.identity()
              ..translate(0.0, drop((i + 0.5) / strips))
              ..scale(1.0, scale),
            child: child,
          ),
        ),
    ]),
  );
}

Widget _lift(Fx fx, Size size, Widget child) {
  final power = fxValue(fx, 'power');
  final margin = size.shortestSide * 0.05;
  return Stack(fit: StackFit.expand, children: [
    CustomPaint(painter: _Draw((canvas, _) {
      final shade = Paint()
        ..color = Colors.black.withValues(alpha: 0.25 + 0.5 * power)
        ..maskFilter =
            MaskFilter.blur(BlurStyle.normal, margin * (0.35 + 0.4 * power));
      final bottom = size.height - margin;
      // ظل أعمق تحت الزاويتين السفليتين
      for (final (from, to) in [
        (margin, size.width * 0.5),
        (size.width - margin, size.width * 0.5),
      ]) {
        canvas.drawPath(
            Path()
              ..moveTo(from, bottom - margin * 2)
              ..lineTo(from, bottom + margin * 0.7 * power)
              ..lineTo(to, bottom - margin)
              ..close(),
            shade);
      }
    })),
    Padding(padding: EdgeInsets.all(margin), child: child),
  ]);
}

Widget _blend(Fx fx, Size size, Widget child) {
  if (fx['image'] == null) return child;
  final angle = fxValue(fx, 'angle') * pi / 180;
  final way = Alignment(cos(angle), sin(angle));
  final pos = fxValue(fx, 'pos'), soft = fxValue(fx, 'soft') / 2;
  return Stack(fit: StackFit.expand, children: [
    child,
    Opacity(
      opacity: fxValue(fx, 'opacity'),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => LinearGradient(
          begin: -way,
          end: way,
          colors: const [Colors.transparent, Colors.white],
          stops: [
            (pos - soft).clamp(0.0, 1.0),
            (pos + soft).clamp(0.0, 1.0),
          ],
        ).createShader(rect),
        child: SizedBox.fromSize(size: size, child: _second(fx)),
      ),
    ),
  ]);
}

const _grey = ColorFilter.matrix([
  .21, .72, .07, 0, 0, .21, .72, .07, 0, 0, .21, .72, .07, 0, 0, 0, 0, 0, 1, 0
]);

Widget _splash(Fx fx, Widget child) {
  final soft = fxValue(fx, 'soft');
  return Stack(fit: StackFit.expand, children: [
    ColorFiltered(colorFilter: _grey, child: child),
    ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => RadialGradient(
        center: Alignment(
            fxValue(fx, 'x') * 2 - 1, fxValue(fx, 'y') * 2 - 1),
        radius: fxValue(fx, 'r'),
        colors: const [Colors.white, Colors.white, Colors.transparent],
        stops: [0, 1 - soft, 1],
      ).createShader(rect),
      child: child,
    ),
  ]);
}

Widget _geo(Fx fx, Size size, Widget child) {
  final cells = fxValue(fx, 'cells').round();
  final shape = _choice(fx, 'shape');
  final cell = size.width / cells;
  final gap = fxValue(fx, 'gap') * 0.16;
  final burst = fxValue(fx, 'burst') * cell * 0.35;
  final random = Random((fx['seed'] ?? 7) as int);
  final shapes = <List<Offset>>[];
  if (shape == 0) {
    final rows = max(1, (size.height / cell).round());
    final tall = size.height / rows;
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cells; x++) {
        final a = Offset(x * cell, y * tall), b = a + Offset(cell, 0);
        final c = a + Offset(cell, tall), d = a + Offset(0, tall);
        if ((x + y).isEven) {
          shapes
            ..add([a, b, c])
            ..add([a, c, d]);
        } else {
          shapes
            ..add([a, b, d])
            ..add([b, c, d]);
        }
      }
    }
  } else if (shape == 1) {
    final half = cell / 2;
    for (var row = 0; row * half <= size.height + half; row++) {
      for (var x = row.isEven ? 0 : 1; x * half <= size.width + half; x += 2) {
        final c = Offset(x * half, row * half);
        shapes.add([
          c + Offset(0, -half),
          c + Offset(half, 0),
          c + Offset(0, half),
          c + Offset(-half, 0)
        ]);
      }
    }
  } else {
    final r = cell / sqrt(3);
    for (var row = 0; row * r * 1.5 <= size.height + r; row++) {
      for (var x = 0; x * cell <= size.width + cell; x++) {
        final c = Offset(x * cell + (row.isOdd ? cell / 2 : 0), row * r * 1.5);
        shapes.add([
          for (var k = 0; k < 6; k++)
            c + Offset(cos(pi / 3 * k - pi / 2), sin(pi / 3 * k - pi / 2)) * r
        ]);
      }
    }
  }
  final middle = size.center(Offset.zero);
  return Stack(clipBehavior: Clip.none, fit: StackFit.expand, children: [
    for (final points in shapes)
      () {
        final c = points.reduce((a, b) => a + b) / points.length.toDouble();
        final out = c - middle;
        final push = out.distance < 1
            ? Offset.zero
            : out / out.distance * (burst * random.nextDouble());
        return Transform.translate(
          offset: push,
          child: _clip(
              Path()
                ..addPolygon(
                    [for (final p in points) p + (c - p) * gap], true),
              child),
        );
      }(),
  ]);
}
