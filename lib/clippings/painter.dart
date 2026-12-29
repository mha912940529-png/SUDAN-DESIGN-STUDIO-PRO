import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../font_manager.dart';
import '../shapes.dart';
import '../newspaper_model.dart';
import 'catalog.dart';

// قصاصة جديدة كعنصر واحد في صفحة الصحيفة
Json clippingElement(int design, double x, double y, double w) {
  final d = clipDesigns[design];
  return box('clipping', x, y, w, w * d.aspect, {
    'design': design,
    'texts': <String, dynamic>{},
    'color': d.look.accent,
    'push': false,
  });
}

// صور القصاصة: صورة الإطار، والصورة المالئة للون المميز أو الورق
List<String> clippingImages(Json e) => [
      for (final k in const ['photo', 'accentImage', 'paperImage'])
        if (e[k] != null) e[k] as String,
    ];

// لون الورق الظاهر: متوسط الألوان المركبة، أو اللون بدرجته المختارة
Color _paperOf(Json e) {
  final blend = e['paperBlend'] as Map?;
  if (blend != null) {
    final colors = _soften(blend, _strength(e));
    return colors.reduce((a, b) => Color.lerp(a, b, 0.5)!);
  }
  final base = Color((e['paper'] ??
      clipDesigns[(e['design'] as num).toInt()].look.paper) as int);
  return Color.lerp(Colors.white, base, _strength(e))!;
}

double _strength(Json e) => ((e['paperStrength'] ?? 1) as num).toDouble();

// درجة اللون: كلما قلت اقترب من الأبيض
List<Color> _soften(Map blend, double strength) => [
      for (final c in blend['colors'] as List)
        Color.lerp(Colors.white, Color(c as int), strength)!
    ];

// تدرج بأوضاع خطي ودائري وزاوي، بزاوية وموضع مزج يتحكم فيهما المستخدم
ui.Shader blendShader(Map blend, Rect r, [double strength = 1]) {
  final colors = _soften(blend, strength);
  final mid = ((blend['mid'] ?? 0.5) as num).toDouble().clamp(0.02, 0.98);
  final angle = ((blend['angle'] ?? 45) as num) * pi / 180;
  final type = blend['type'] ?? 'linear';
  final stops = colors.length == 2
      ? [max(0.0, mid - 0.5), min(1.0, mid + 0.5)]
      : [0.0, mid, 1.0];
  if (type == 'radial') {
    return ui.Gradient.radial(r.center, r.longestSide * 0.65, colors, stops);
  }
  if (type == 'sweep') {
    return ui.Gradient.sweep(
        r.center,
        [...colors, colors.first],
        [for (var i = 0; i <= colors.length; i++) i / colors.length],
        TileMode.clamp,
        0,
        pi * 2,
        (Matrix4.translationValues(r.center.dx, r.center.dy, 0)
              ..rotateZ(angle)
              ..translate(-r.center.dx, -r.center.dy))
            .storage);
  }
  final d = Offset(cos(angle), sin(angle)) *
      ((cos(angle).abs() * r.width + sin(angle).abs() * r.height) / 2);
  return ui.Gradient.linear(r.center - d, r.center + d, colors, stops);
}

// الصورة تملأ المساحة كلها
ui.Shader imageShader(ui.Image image, Rect r,
    {double zoom = 1, double x = 0, double y = 0}) {
  final k = max(r.width / image.width, r.height / image.height) * zoom;
  final m = Matrix4.identity()
    ..translate(r.center.dx + x * r.width / 2 - image.width * k / 2,
        r.center.dy + y * r.height / 2 - image.height * k / 2)
    ..scale(k, k);
  return ui.ImageShader(
      image, TileMode.mirror, TileMode.mirror, m.storage);
}

// صورة المستخدم داخل شكل: تكبيرها وموضعها محفوظة باسم المفتاح نفسه
ui.Shader placedShader(Json e, String key, ui.Image image, Rect r) {
  double n(String k, double other) => ((e['$key$k'] ?? other) as num).toDouble();
  return imageShader(image, r,
      zoom: n('Zoom', 1), x: n('X', 0), y: n('Y', 0));
}

const paperFilters = <String, String>{
  'none': 'بدون',
  'sepia': 'بني قديم',
  'gray': 'رمادي',
  'warm': 'دافئ',
  'cool': 'بارد',
  'vintage': 'عتيق',
  'bright': 'ساطع',
  'contrast': 'تباين',
};

ColorFilter? _filterOf(String? name, double amount) {
  const luma = [0.2126, 0.7152, 0.0722];
  List<double> rows(List<double> r, List<double> g, List<double> b,
          [double shift = 0]) =>
      [...r, 0, shift, ...g, 0, shift, ...b, 0, shift, 0, 0, 0, 1, 0];
  final matrix = switch (name) {
    'sepia' => rows([0.393, 0.769, 0.189], [0.349, 0.686, 0.168],
        [0.272, 0.534, 0.131]),
    'gray' => rows(luma, luma, luma),
    'warm' => rows([1.12, 0, 0], [0, 1.01, 0], [0, 0, 0.82]),
    'cool' => rows([0.84, 0, 0], [0, 0.98, 0], [0, 0, 1.16]),
    'vintage' => rows([0.62, 0.3, 0.08], [0.2, 0.68, 0.08], [0.16, 0.28, 0.5], 14),
    'bright' => rows([1, 0, 0], [0, 1, 0], [0, 0, 1], 36),
    'contrast' => rows([1.35, 0, 0], [0, 1.35, 0], [0, 0, 1.35], -44),
    _ => null,
  };
  if (matrix == null) return null;
  final identity = rows([1, 0, 0], [0, 1, 0], [0, 0, 1]);
  return ColorFilter.matrix([
    for (var i = 0; i < 20; i++)
      identity[i] + (matrix[i] - identity[i]) * amount
  ]);
}

// صور المستخدم المحمّلة للرسم داخل القصاصات
class ClipPhotos extends ChangeNotifier {
  ClipPhotos._();
  static final instance = ClipPhotos._();
  final _images = <String, ui.Image>{};
  final _loading = <String, Future<void>>{};

  ui.Image? operator [](String path) => _images[path];

  Future<void> load(String path) {
    if (_images.containsKey(path)) return Future.value();
    return _loading[path] ??= () async {
      try {
        final codec = await ui.instantiateImageCodec(
            await File(path).readAsBytes(),
            targetWidth: 1600);
        _images[path] = (await codec.getNextFrame()).image;
        codec.dispose();
        notifyListeners();
      } catch (e) {
        debugPrint('Clipping photo failed: $e');
      } finally {
        _loading.remove(path);
      }
    }();
  }
}

class ClippingPainter extends CustomPainter {
  ClippingPainter(Json e)
      : element = Map<String, dynamic>.from(e),
        signature = '$e',
        design = clipDesigns[(e['design'] as num).toInt()],
        texts = Map<String, dynamic>.from((e['texts'] ?? const {}) as Map),
        accent = Color(e['accentBlend'] != null
            ? (e['accentBlend'] as Map)['colors'][0] as int
            : (e['color'] ?? 0xFF1A1A1A) as int),
        paper = _paperOf(e),
        second = Color(
            clipDesigns[(e['design'] as num).toInt()].look.second),
        font = e['font'] as String?,
        photo = e['photo'] as String?,
        gray = (e['gray'] ??
            clipDesigns[(e['design'] as num).toInt()].look.age) as bool,
        super(repaint: ClipPhotos.instance) {
    for (final path in clippingImages(e)) {
      ClipPhotos.instance.load(path);
    }
  }

  final Json element;
  final String signature;
  ui.Shader? _accentShader;

  double _number(String key, double other) =>
      ((element[key] ?? other) as num).toDouble();

  // كل ما يرسم باللون المميز يمر من هنا: تدرج أو صورة أو شفافية
  Paint _tone(Color c, [Paint? paint]) {
    final target = paint ?? Paint();
    if (c.value & 0xFFFFFF != accent.value & 0xFFFFFF) {
      return target..color = c;
    }
    final alpha = c.a * _number('accentOpacity', 1);
    if (_accentShader == null) {
      return target..color = c.withValues(alpha: alpha);
    }
    return target
      ..color = Colors.black.withValues(alpha: alpha)
      ..shader = _accentShader;
  }

  final ClipDesign design;
  final Map<String, dynamic> texts;
  final Color accent, second, paper;
  final String? font, photo;
  final bool gray;

  bool get _dark => paper.computeLuminance() < 0.3;
  Color get _ink => _dark ? Colors.white : const Color(0xFF191919);

  String _text(int i) =>
      texts['$i'] as String? ?? design.sample(i) ?? '';

  @override
  void paint(Canvas canvas, Size size) {
    final whole = Offset.zero & size;
    final blend = element['accentBlend'] as Map?;
    final picture = element['accentImage'] == null
        ? null
        : ClipPhotos.instance[element['accentImage'] as String];
    _accentShader = picture != null
        ? placedShader(element, 'accentImage', picture, whole)
        : blend != null
            ? blendShader(blend, whole)
            : null;
    // الفلترة على القصاصة كاملة. الشفافية العامة يطبقها محرر الصحيفة
    final filter = _filterOf(element['filter'] as String?,
        _number('filterAmount', 1));
    if (filter != null) {
      canvas.saveLayer(
          whole.inflate(size.width * 0.05), Paint()..colorFilter = filter);
    }
    _sheet(canvas, size);
    if (filter != null) canvas.restore();
  }

  Paint _paperPaint(Rect sheet) {
    final blend = element['paperBlend'] as Map?;
    final paint = Paint()..color = paper;
    if (blend != null) paint.shader = blendShader(blend, sheet, _strength(element));
    final alpha = _number('paperOpacity', 1);
    return paint
      ..color = (paint.shader == null ? paper : Colors.black)
          .withValues(alpha: alpha);
  }

  // الورق: لونه أو ألوانه المركبة، وفوقه صورة المستخدم بنفس شكل الورقة
  void _paperFill(Canvas canvas, Path shape, Rect sheet) {
    canvas.drawPath(shape, _paperPaint(sheet));
    final path = element['paperImage'] as String?;
    final image = path == null ? null : ClipPhotos.instance[path];
    if (image == null) return;
    canvas.drawPath(
        shape,
        Paint()
          ..color = Colors.black.withValues(
              alpha: _number('paperImageOpacity', 1) *
                  _number('paperOpacity', 1))
          ..shader = placedShader(element, 'paperImage', image, sheet));
  }

  void _sheet(Canvas canvas, Size size) {
    final look = design.look;
    final random = Random(design.id * 31 + 7);
    final bleed = design.category.bleed;
    final margin = bleed ? 0.0 : size.width * 0.035;
    final sheet = (Offset.zero & size).deflate(margin);
    // أوراق خلفية مائلة
    for (var i = look.layers; i > 0; i--) {
      canvas.save();
      canvas.translate(size.width / 2, size.height / 2);
      canvas.rotate((i.isOdd ? 1 : -1) * 0.018 * i);
      canvas.translate(-size.width / 2, -size.height / 2);
      final under = _outline(sheet.deflate(margin * 0.1), Random(design.id + i));
      canvas.drawShadow(under, Colors.black, size.width * 0.008, true);
      canvas.drawPath(
          under,
          Paint()
            ..color = Color.lerp(paper, i == 1 ? accent : Colors.brown,
                i == 1 ? 0.28 : 0.16)!);
      canvas.restore();
    }
    final outline = _outline(sheet, random);
    if (!bleed && _number('paperOpacity', 1) >= 1) {
      canvas.drawShadow(outline, Colors.black, size.width * 0.012, true);
    }
    _paperFill(canvas, outline, sheet);
    canvas.save();
    canvas.clipPath(outline);
    if (look.age) _age(canvas, sheet, random);
    final inside = bleed ? sheet : sheet.deflate(size.width * 0.05);
    for (var i = 0; i < design.blocks.length; i++) {
      _block(canvas, inside, size.width, i);
    }
    _folds(canvas, sheet);
    canvas.restore();
    if (look.edge == PaperEdge.dashed) _dashes(canvas, sheet.deflate(margin * 0.5));
    if (look.tape) _tape(canvas, sheet);
  }

  Path _outline(Rect r, Random random) {
    final edge = design.look.edge;
    final step = r.width / 34;
    final depth = r.width * 0.016;
    bool ragged(int side) => switch (edge) {
          PaperEdge.torn => true,
          PaperEdge.tornBottom => side == 2,
          PaperEdge.tornEnds => side == 0 || side == 2,
          PaperEdge.tornSides => side == 1 || side == 3,
          PaperEdge.zigzag || PaperEdge.wavy => side == 0 || side == 2,
          _ => false,
        };
    final corners = [r.topLeft, r.topRight, r.bottomRight, r.bottomLeft];
    final path = Path()..moveTo(corners[0].dx, corners[0].dy);
    for (var side = 0; side < 4; side++) {
      final a = corners[side], b = corners[(side + 1) % 4];
      if (ragged(side)) {
        final along = b - a;
        final inward = Offset(-along.dy, along.dx) / along.distance;
        final count = max(4, (along.distance / step).round());
        for (var i = 1; i < count; i++) {
          final d = switch (edge) {
            PaperEdge.zigzag => i.isOdd ? depth : 0.0,
            PaperEdge.wavy => depth * (1 + sin(i * pi / 2)) / 2,
            _ => random.nextDouble() * depth,
          };
          final p = a + along * (i / count) + inward * d;
          path.lineTo(p.dx, p.dy);
        }
      }
      path.lineTo(b.dx, b.dy);
    }
    return path..close();
  }

  void _age(Canvas canvas, Rect r, Random random) {
    for (var i = 0; i < 16; i++) {
      final at = Offset(r.left + random.nextDouble() * r.width,
          r.top + random.nextDouble() * r.height);
      final radius = r.width * (0.02 + random.nextDouble() * 0.09);
      canvas.drawCircle(
          at,
          radius,
          Paint()
            ..shader = ui.Gradient.radial(at, radius,
                const [Color(0x2E7A4A12), Color(0x007A4A12)]));
    }
    canvas.drawRect(
        r,
        Paint()
          ..shader = ui.Gradient.radial(r.center, r.longestSide * 0.72,
              const [Color(0x00000000), Color(0x3A6B4410)], const [0.55, 1]));
  }

  void _folds(Canvas canvas, Rect r) {
    final fold = design.look.fold;
    void crease(Rect band, bool vertical) => canvas.drawRect(
        band,
        Paint()
          ..shader = ui.Gradient.linear(
              band.topLeft,
              vertical ? band.topRight : band.bottomLeft,
              const [
                Color(0x00000000),
                Color(0x30000000),
                Color(0x55FFFFFF),
                Color(0x00FFFFFF),
              ],
              const [0, 0.48, 0.52, 1]));
    final t = r.width * 0.07;
    if (fold == 1 || fold == 3) {
      crease(Rect.fromLTWH(r.left, r.top + r.height * 0.52, r.width, t), false);
    }
    if (fold == 2 || fold == 3) {
      crease(Rect.fromLTWH(r.left + r.width * 0.5, r.top, t, r.height), true);
    }
    if (fold == 4) {
      final c = r.width * 0.11;
      final flap = Path()
        ..moveTo(r.left, r.bottom - c)
        ..lineTo(r.left + c, r.bottom - c)
        ..lineTo(r.left + c, r.bottom)
        ..close();
      canvas.drawPath(
          Path()
            ..moveTo(r.left, r.bottom - c)
            ..lineTo(r.left + c, r.bottom)
            ..lineTo(r.left, r.bottom)
            ..close(),
          Paint()..color = const Color(0x55000000));
      canvas.drawShadow(flap, Colors.black, 3, true);
      canvas.drawPath(flap,
          Paint()..color = Color.lerp(paper, const Color(0xFF8A7A60), 0.22)!);
    }
  }

  void _dashes(Canvas canvas, Rect r) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = r.width * 0.005;
    _tone(accent, line);
    for (final m in (Path()..addRect(r)).computeMetrics()) {
      for (var d = 0.0; d < m.length; d += r.width * 0.035) {
        canvas.drawPath(m.extractPath(d, d + r.width * 0.02), line);
      }
    }
  }

  void _tape(Canvas canvas, Rect r) {
    for (final (at, angle) in [
      (r.topLeft + Offset(r.width * 0.06, r.width * 0.02), -0.7),
      (r.topRight + Offset(-r.width * 0.06, r.width * 0.02), 0.7),
    ]) {
      canvas.save();
      canvas.translate(at.dx, at.dy);
      canvas.rotate(angle);
      canvas.drawRect(
          Rect.fromCenter(
              center: Offset.zero, width: r.width * 0.17, height: r.width * 0.055),
          Paint()..color = const Color(0x99E6D8A8));
      canvas.restore();
    }
  }

  // ───── الزخارف ─────

  void _decor(Canvas canvas, Rect r, int style) {
    final w = r.width, h = r.height;
    Offset at(double x, double y) => Offset(r.left + x * w, r.top + y * h);
    Paint fill(Color c) => _tone(c);
    Paint stroke(Color c, double width) => _tone(
        c,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width);
    Path shape(List<List<double>> points) =>
        Path()..addPolygon([for (final p in points) at(p[0], p[1])], true);
    Paint blend(Color a, Color b, [Offset? from, Offset? to]) {
      if (_accentShader != null && (a == accent || b == accent)) {
        return _tone(accent);
      }
      return Paint()
        ..shader = ui.Gradient.linear(
            from ?? r.topLeft, to ?? r.bottomRight, [a, b]);
    }
    final dark = Color.lerp(accent, Colors.black, 0.45)!;
    final light = Color.lerp(accent, Colors.white, 0.55)!;
    switch (style) {
      case 1:
        canvas.drawRect(Rect.fromLTWH(r.left, r.top, w, h * 0.09),
            fill(const Color(0xFFC9CCD1)));
        canvas.drawRect(Rect.fromLTWH(r.left, r.bottom - h * 0.02, w, h * 0.02),
            fill(second.withValues(alpha: 0.35)));
      case 2:
        // مربع تاريخ أبيض داخل إطار ملون
        canvas.drawRect(r, fill(accent));
        canvas.drawRRect(
            RRect.fromRectAndRadius(
                r.deflate(h * 0.08), Radius.circular(h * 0.18)),
            fill(Colors.white));
      case 3:
        final green = accent;
        for (final side in [1.0, -1.0]) {
          final x = side > 0 ? 0.0 : 1.0;
          canvas.drawPath(
              Path()
                ..moveTo(at(x, 0).dx, at(x, 0).dy)
                ..lineTo(at(x + side * 0.42, 0).dx, r.top)
                ..quadraticBezierTo(at(x + side * 0.2, 0.2).dx,
                    at(0, 0.2).dy, at(x + side * 0.14, 0.62).dx, at(0, 0.62).dy)
                ..lineTo(at(x, 0.5).dx, at(x, 0.5).dy)
                ..close(),
              fill(Color.lerp(green, Colors.black, 0.35)!));
          for (var k = 0; k < 3; k++) {
            canvas.drawPath(
                Path()
                  ..moveTo(at(x, 0.66 + k * 0.08).dx, at(0, 0.66 + k * 0.08).dy)
                  ..quadraticBezierTo(
                      at(x + side * 0.24, 0.4).dx,
                      at(0, 0.4 - k * 0.04).dy,
                      at(x + side * (0.34 - k * 0.04), 0.03).dx,
                      at(0, 0.03).dy),
                stroke(green.withValues(alpha: 0.8 - k * 0.22), h * 0.016));
          }
          _ball(canvas, at(x + side * 0.12, 0.27), h * 0.25);
        }
      case 4:
        canvas.drawPath(
            shape([[0.72, 0], [1, 0], [1, 1], [0.7, 1], [0.74, 0.5]]),
            blend(accent, dark));
        canvas.drawPath(
            shape([[0.68, 0], [0.705, 0], [0.725, 0.5], [0.685, 1], [0.65, 1],
              [0.69, 0.5]]),
            fill(second));
        canvas.drawPath(shape([[0, 0], [0.11, 0], [0.13, 1], [0, 1]]),
            fill(light.withValues(alpha: 0.6)));
        canvas.drawRect(Rect.fromLTWH(r.left, r.bottom - h * 0.05, w, h * 0.05),
            fill(accent));
      case 5:
        for (final side in [0.0, 1.0]) {
          final dir = side == 0 ? 1.0 : -1.0;
          canvas.drawPath(
              shape([[side, 0], [side + dir * 0.3, 0], [side + dir * 0.25, 0.18],
                [side, 0.18]]),
              fill(second));
          canvas.drawPath(
              shape([[side, 0.88], [side + dir * 0.45, 0.88],
                [side + dir * 0.48, 1], [side, 1]]),
              fill(accent));
        }
      case 10:
        _torn(canvas, r);
      case 20:
        final grey = stroke(const Color(0x88808488), w * 0.0022);
        final green = stroke(accent, w * 0.0046);
        void hex(Offset c, double s, Paint paint) {
          final path = Path();
          for (var i = 0; i < 6; i++) {
            final a = pi / 3 * i + 0.3;
            final p = c + Offset(cos(a), sin(a)) * s;
            i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
          }
          canvas.drawPath(path..close(), paint);
        }
        for (final (corner, dir) in [(at(0, 0), 1.0), (at(1, 1), -1.0)]) {
          for (var i = 0; i < 5; i++) {
            for (var j = 0; j < 5 - i; j++) {
              final c = corner +
                  Offset((i * 0.105 + j * 0.035) * w,
                          (j * 0.085 + (i.isOdd ? 0.02 : 0)) * w) *
                      dir;
              hex(c, w * 0.062, grey);
              if (i + j < 3) hex(c + Offset(w * 0.012, w * 0.01), w * 0.045, green);
            }
          }
        }
        Path blob(List<List<double>> p) {
          final path = Path()..moveTo(at(p[0][0], p[0][1]).dx, at(p[0][0], p[0][1]).dy);
          for (var i = 1; i + 2 < p.length; i += 3) {
            final a = at(p[i][0], p[i][1]),
                b = at(p[i + 1][0], p[i + 1][1]),
                c = at(p[i + 2][0], p[i + 2][1]);
            path.cubicTo(a.dx, a.dy, b.dx, b.dy, c.dx, c.dy);
          }
          return path..close();
        }
        canvas.drawPath(
            blob([[1, .08], [.86, .12], [.95, .24], [.8, .28], [.68, .32],
              [.82, .43], [1, .4]]),
            fill(second.withValues(alpha: 0.5)));
        canvas.drawPath(
            blob([[.82, 0], [.74, .08], [.82, .17], [.87, .09], [.9, .04],
              [.95, .05], [1, .02], [1, 0], [1, 0], [1, 0]]),
            fill(accent));
        canvas.drawPath(
            blob([[0, .95], [.14, .99], [.05, .86], [.2, .92], [.3, .99],
              [.34, .9], [.47, 1], [.3, 1], [.1, 1], [0, 1]]),
            fill(accent));
        canvas.drawPath(
            blob([[0, .52], [.04, .62], [.12, .68], [.03, .76], [.16, .82],
              [.04, .88], [0, .9]]),
            fill(second.withValues(alpha: 0.5)));
      case 21:
        void box(double x, double y, double side, double alpha) =>
            canvas.drawRRect(
                RRect.fromRectAndRadius(
                    Rect.fromCenter(center: at(x, y), width: side * w, height: side * w),
                    Radius.circular(side * w * 0.24)),
                fill(second.withValues(alpha: alpha)));
        void ring(double x, double y, double side) {
          canvas.save();
          canvas.translate(at(x, y).dx, at(x, y).dy);
          canvas.rotate(pi / 4);
          canvas.drawRRect(
              RRect.fromRectAndRadius(
                  Rect.fromCenter(
                      center: Offset.zero, width: side * w, height: side * w * 0.42),
                  Radius.circular(side * w * 0.2)),
              stroke(accent, w * 0.003));
          canvas.restore();
        }
        box(.72, .02, .34, .12);
        box(.97, .06, .34, .55);
        box(.76, .17, .17, .38);
        ring(.82, .04, .55);
        box(.03, .77, .5, .5);
        box(.34, .9, .42, .14);
        box(.2, 1.0, .28, .55);
        box(.72, .84, .1, .12);
        box(.86, .9, .2, .1);
        ring(.08, .9, .62);
        ring(.2, .95, .66);
      case 23:
        canvas.drawCircle(at(0, 0), w * 0.38, fill(accent));
        canvas.drawCircle(at(1, 1), w * 0.38, fill(accent));
        canvas.drawCircle(at(0, 1), w * 0.23, stroke(second, w * 0.14));
        for (var i = 0; i < 10; i++) {
          for (var j = 0; j < 10 - i; j++) {
            canvas.drawCircle(
                at(.975 - j * .037, 0) + Offset(0, w * (.012 + i * .036)),
                w * 0.008,
                fill(second));
          }
        }
        for (var i = 0; i < 5; i++) {
          for (var j = 0; j < 12; j++) {
            canvas.drawCircle(at(.88 + i * .022, .2) + Offset(0, j * w * .021),
                w * 0.003, fill(accent));
            canvas.drawCircle(at(.03 + i * .022, .66) + Offset(0, j * w * .021),
                w * 0.003, fill(accent));
          }
        }
        for (var i = 0; i < 3; i++) {
          canvas.drawCircle(at(.075, .26) + Offset(0, i * w * .08), w * .026,
              fill(second));
          canvas.drawCircle(at(.925, .68) + Offset(0, i * w * .08), w * .026,
              fill(second));
          for (final y in [.035, .965]) {
            final p = at(.45 + i * .052, y);
            final tri = Path()
              ..addPolygon([
                p + Offset(0, -w * .032),
                p + Offset(w * .056, 0),
                p + Offset(0, w * .032),
              ], true);
            canvas.drawPath(
                tri.shift(Offset(-w * .008, w * .006)), fill(second));
            canvas.drawPath(tri, stroke(accent, w * .004));
          }
        }
      case 24:
        canvas.drawCircle(at(.08, .06), w * 0.38,
            blend(light.withValues(alpha: 0.25), accent.withValues(alpha: 0.8),
                at(0, 0), at(.4, .2)));
        canvas.drawCircle(at(1.05, .98), w * 0.45,
            fill(accent.withValues(alpha: 0.08)));
        void wave(double y, double thick, Paint paint) {
          final path = Path()
            ..moveTo(at(0, y + .06).dx, at(0, y + .06).dy)
            ..cubicTo(at(.35, y + .12).dx, at(0, y + .12).dy, at(.55, y - .14).dx,
                at(0, y - .14).dy, at(1, y - .09).dx, at(0, y - .09).dy)
            ..lineTo(at(1, y - .09 + thick).dx, at(0, y - .09 + thick).dy)
            ..cubicTo(
                at(.6, y - .13 + thick).dx,
                at(0, y - .13 + thick).dy,
                at(.38, y + .12 + thick * .3).dx,
                at(0, y + .12 + thick * .3).dy,
                at(0, y + .065).dx,
                at(0, y + .065).dy)
            ..close();
          canvas.drawPath(path, paint);
        }
        wave(.15, .05, fill(light.withValues(alpha: 0.45)));
        wave(.18, .075, blend(Color.lerp(second, Colors.white, .4)!, second));
        wave(.245, .032, fill(accent));
        wave(.78, .04, fill(accent.withValues(alpha: 0.1)));
      case 28:
        canvas.drawRect(
            r,
            Paint()
              ..shader = ui.Gradient.radial(r.center, h * 0.62,
                  [const Color(0x00000000), light.withValues(alpha: 0.35)], [0.6, 1]));
        for (final flip in [false, true]) {
          canvas.save();
          if (flip) {
            canvas.translate(r.center.dx * 2, r.center.dy * 2);
            canvas.rotate(pi);
          }
          canvas.drawPath(
              Path()
                ..moveTo(at(0, 0).dx, at(0, 0).dy)
                ..lineTo(at(.6, 0).dx, r.top)
                ..quadraticBezierTo(at(.22, .015).dx, at(0, .015).dy,
                    at(0, .075).dx, at(0, .075).dy)
                ..close(),
              blend(light, accent, at(0, 0), at(.6, 0)));
          canvas.drawPath(shape([[.62, 0], [1, 0], [1, .15], [.84, .1]]),
              blend(dark, accent, at(1, 0), at(.6, .1)));
          canvas.drawPath(
              shape([[.48, 0], [.66, 0], [.85, .075], [.85, .12], [.77, .145],
                [.77, .097]]),
              blend(light, accent, at(.5, 0), at(.85, .12)));
          canvas.drawPath(shape([[.87, .125], [1, .175], [1, .22], [.87, .17]]),
              fill(accent.withValues(alpha: 0.85)));
          for (var i = 0; i < 9; i++) {
            final c = at(.04 + (i % 5) * .11 + (i ~/ 5) * .05, 0) +
                Offset(0, w * (.09 + (i ~/ 5) * .095));
            final path = Path();
            for (var k = 0; k < 6; k++) {
              final p = c + Offset(cos(pi / 3 * k), sin(pi / 3 * k)) * w * .05;
              k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
            }
            canvas.drawPath(path..close(), stroke(second.withValues(alpha: 0.35), w * .0016));
            canvas.drawCircle(c + Offset(w * .05, 0), w * .005, fill(second));
          }
          canvas.restore();
        }
      case 22:
        final gold = blend(const Color(0xFFFFE9A0), second, at(0, 0), at(.5, .5))
          ..shader = ui.Gradient.linear(at(0, 0), at(.3, .4),
              [second, const Color(0xFFFFE9A0), second], [0, .5, 1], TileMode.mirror);
        for (final (inset, width) in [(.045, .004), (.058, .0018)]) {
          canvas.drawRect(r.deflate(w * inset), gold..style = PaintingStyle.stroke..strokeWidth = w * width);
        }
        gold.style = PaintingStyle.fill;
        for (final flip in [false, true]) {
          canvas.save();
          if (flip) {
            canvas.translate(r.center.dx * 2, r.center.dy * 2);
            canvas.rotate(pi);
          }
          canvas.drawPath(shape([[.4, 0], [.47, 0], [1, .235], [1, .265]]), gold);
          canvas.drawPath(shape([[.47, 0], [1, 0], [1, .235]]),
              blend(accent, Color.lerp(accent, Colors.black, .75)!, at(.6, 0), at(1, .2)));
          canvas.restore();
        }
        canvas.drawPath(shape([[.955, .68], [.975, .72], [.83, .96], [.81, .9]]), gold);
        canvas.drawPath(shape([[.81, .9], [.83, .96], [.775, .96]]), fill(dark));
      case 25:
        final gold = blend(second, const Color(0xFFFFE57F));
        final red = blend(accent, Color.lerp(accent, Colors.black, .6)!);
        for (final flip in [false, true]) {
          canvas.save();
          if (flip) {
            canvas.translate(r.center.dx * 2, r.center.dy * 2);
            canvas.rotate(pi);
          }
          canvas.drawPath(
              shape([[.56, 0], [1, 0], [1, .73], [.952, .755], [.952, .034], [.56, .034]]),
              gold);
          canvas.drawPath(shape([[0, .017], [.16, .153], [.375, 0], [.3, 0],
            [.16, .105], [0, -.02]]), gold);
          canvas.drawPath(shape([[.17, 0], [.34, .125], [.51, 0], [.445, 0],
            [.34, .083], [.23, 0]]), red);
          canvas.drawPath(shape([[0, .075], [.115, .156], [0, .237]]), red);
          canvas.restore();
        }
      case 26:
        Path swoosh(double a, double b, double bulge) => Path()
          ..moveTo(at(a, 0).dx, r.top)
          ..cubicTo(at(1.05, .2).dx, at(0, .2).dy, at(.78, .42).dx, at(0, .42).dy,
              at(.66, .62).dx, at(0, .62).dy)
          ..cubicTo(at(.54, .8).dx, at(0, .8).dy, at(.6, .93).dx, at(0, .93).dy,
              at(a - .25, 1).dx, at(0, 1).dy)
          ..lineTo(at(b - .2, 1).dx, at(0, 1).dy)
          ..cubicTo(at(.72 + bulge, .84).dx, at(0, .84).dy, at(.66 + bulge, .72).dx,
              at(0, .72).dy, at(.8 + bulge, .56).dx, at(0, .56).dy)
          ..cubicTo(at(1.02 + bulge, .34).dx, at(0, .34).dy,
              at(1.12 + bulge, .16).dx, at(0, .16).dy, at(b, 0).dx, r.top)
          ..close();
        canvas.drawPath(swoosh(.7, .93, 0),
            fill(Color.lerp(accent, Colors.white, .68)!));
        canvas.drawPath(swoosh(.93, .99, .09),
            fill(Color.lerp(second, Colors.white, .35)!));
        canvas.drawPath(swoosh(.61, .655, -.085), fill(accent.withValues(alpha: 0.5)));
        final c = at(.75, .706);
        canvas.drawShadow(Path()..addOval(Rect.fromCircle(center: c, radius: w * .19)),
            Colors.black, w * .02, true);
        canvas.drawCircle(c, w * .19, fill(Color.lerp(accent, Colors.white, .68)!));
        canvas.drawCircle(c, w * .163, fill(Colors.white));
      case 27:
        final gold = Paint()
          ..shader = ui.Gradient.linear(at(0, 0), at(.25, .1),
              [second, const Color(0xFFFFF0B8), second], [0, .5, 1], TileMode.mirror);
        final deep = blend(accent, Color.lerp(accent, Colors.black, .6)!);
        final veins = Random(design.id);
        void marble(Path clip, Color color) {
          canvas.save();
          canvas.clipPath(clip);
          for (var i = 0; i < 22; i++) {
            var p = at(veins.nextDouble(), veins.nextDouble());
            final path = Path()..moveTo(p.dx, p.dy);
            for (var k = 0; k < 6; k++) {
              p += Offset((veins.nextDouble() - .35) * w * .09,
                  (veins.nextDouble() - .5) * w * .07);
              path.lineTo(p.dx, p.dy);
            }
            canvas.drawPath(path, stroke(color, w * .0015));
          }
          canvas.restore();
        }
        final top = shape([[.45, 0], [1, 0], [1, .35], [.45, .35]]);
        canvas.drawPath(top, deep);
        marble(top, second.withValues(alpha: .45));
        for (var i = 0; i < 9; i++) {
          canvas.drawRect(
              Rect.fromLTWH(at(.77 + i * .026, 0).dx, r.top, w * .006, h * .34),
              gold);
        }
        final head = shape([[0, 0], [.8, 0], [0, .335]]);
        canvas.drawPath(head, fill(const Color(0xFFF7F1E6)));
        marble(head, second.withValues(alpha: .5));
        final floor = shape([[0, .35], [1, .35], [1, 1], [0, 1]]);
        canvas.drawPath(floor, blend(const Color(0xFFE9E6E0), Colors.white, at(0, .35), at(0, .9)));
        marble(floor, const Color(0x44808088));
        final side = shape([[0, .33], [.81, .955], [.7, 1], [0, 1]]);
        canvas.drawPath(side, deep);
        marble(side, const Color(0x55FFFFFF));
        canvas.drawLine(at(0, .33), at(.81, .955), gold..style = PaintingStyle.stroke..strokeWidth = w * .022);
        canvas.drawLine(at(.8, 0), at(.49, .13), gold..strokeWidth = w * .016);
        for (var i = 0; i < 4; i++) {
          canvas.drawLine(at(0, .72 + i * .022), at(.32 - i * .03, .97 + i * .01),
              gold..strokeWidth = w * .004);
        }
        gold.style = PaintingStyle.fill;
        canvas.drawPath(shape([[.33, 1], [.59, .905], [.93, 1]]), deep);
        canvas.drawPath(shape([[.8, 1], [1, .875], [1, .93], [.9, 1]]), gold);
        final c = at(.325, .227);
        canvas.drawCircle(c, w * .31, stroke(second.withValues(alpha: .6), w * .004));
        canvas.drawCircle(c, w * .28, gold);
        canvas.drawCircle(c, w * .265, deep);
        for (var i = 0; i < 5; i++) {
          for (var j = 0; j < 4; j++) {
            canvas.drawCircle(at(.055 + i * .024, .035 + j * .011), w * .006, gold);
            canvas.drawCircle(at(.045 + i * .024, .58 + j * .011), w * .006, gold);
          }
        }
      case 29:
        for (final flip in [false, true]) {
          canvas.save();
          if (flip) {
            canvas.translate(r.center.dx * 2, r.center.dy * 2);
            canvas.rotate(pi);
          }
          for (final (k, color) in [(1.25, second.withValues(alpha: .6)), (1.0, accent)]) {
            canvas.drawPath(
                Path()
                  ..moveTo(at(0, 0).dx, at(0, 0).dy)
                  ..lineTo(at(.62 * k, 0).dx, r.top)
                  ..cubicTo(at(.46 * k, .09 * k).dx, at(0, .09 * k).dy,
                      at(.3 * k, .02).dx, at(0, .02).dy, at(.2 * k, .1 * k).dx,
                      at(0, .1 * k).dy)
                  ..cubicTo(at(.1, .18 * k).dx, at(0, .18 * k).dy, at(.04, .14).dx,
                      at(0, .14).dy, at(0, .2 * k).dx, at(0, .2 * k).dy)
                  ..close(),
                fill(color));
          }
          canvas.drawRect(r.deflate(w * .03), stroke(second.withValues(alpha: .25), w * .0025));
          canvas.restore();
        }
      case 30:
      case 31:
        final centers = [
          for (final b in design.blocks)
            if (b.kind == 'U') at(b.x + b.w / 2, b.y + b.h / 2)
        ];
        final count = style == 31 ? centers.length - 1 : centers.length;
        for (var i = 0; i < count; i++) {
          final a = centers[i], b = centers[(i + 1) % centers.length];
          for (var t = 0.0; t <= 1; t += w * .025 / max(1, (b - a).distance)) {
            canvas.drawCircle(Offset.lerp(a, b, t)!, w * .004,
                fill(const Color(0xFF8C9094)));
          }
        }
    }
  }

  void _ball(Canvas canvas, Offset c, double radius) {
    final oval = Path()..addOval(Rect.fromCircle(center: c, radius: radius));
    canvas.drawShadow(oval, Colors.black, 4, true);
    canvas.drawPath(oval, Paint()..color = Colors.white);
    Path pentagon(Offset o, double s, double turn) => Path()
      ..addPolygon([
        for (var i = 0; i < 5; i++)
          o + Offset(cos(turn + pi * 2 * i / 5), sin(turn + pi * 2 * i / 5)) * s
      ], true);
    final black = Paint()..color = const Color(0xFF111111);
    final seam = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = radius * 0.04
      ..color = const Color(0xFF333333);
    canvas.save();
    canvas.clipPath(oval);
    canvas.drawPath(pentagon(c, radius * 0.33, -pi / 2), black);
    for (var i = 0; i < 5; i++) {
      final a = -pi / 2 + pi * 2 * i / 5;
      final dir = Offset(cos(a), sin(a));
      canvas.drawLine(c + dir * radius * 0.33, c + dir * radius * 0.72, seam);
      canvas.drawPath(pentagon(c + dir * radius * 0.98, radius * 0.27, a + pi), black);
    }
    canvas.restore();
    canvas.drawPath(oval, seam);
  }

  // خلفية ملونة ممزقة من وسطها تكشف ورقاً أبيض
  void _torn(Canvas canvas, Rect r) {
    canvas.drawRect(
        r,
        _accentShader != null
            ? _tone(accent)
            : (Paint()
              ..shader = ui.Gradient.linear(r.topLeft, r.bottomRight,
                  [accent, Color.lerp(second, Colors.black, 0.25)!])));
    final random = Random(design.id * 13 + 5);
    final w = r.width;
    final top = r.top + w * 0.055, bottom = r.bottom - w * 0.055;
    final left = r.left + w * 0.035, right = r.right - w * 0.035;
    List<Offset> ragged(Offset a, Offset b, int n) => [
          for (var i = 0; i <= n; i++)
            Offset.lerp(a, b, i / n)! +
                Offset(0, (random.nextDouble() - 0.5) * w * 0.035)
        ];
    final upper = ragged(Offset(left, top), Offset(right, top), 26);
    final lower = ragged(Offset(right, bottom), Offset(left, bottom), 26);
    final hole = Path()..addPolygon([...upper, ...lower], true);
    canvas.drawShadow(hole, Colors.black, w * 0.02, false);
    _paperFill(canvas, hole, hole.getBounds());
    // حواف الورق الملتفة
    for (final (edge, dir) in [(upper, 1.0), (lower, -1.0)]) {
      final from = 2 + random.nextInt(6), to = 16 + random.nextInt(8);
      for (final (a, b) in [(0, from + 2), (to, edge.length - 1)]) {
        final part = edge.sublist(a, b + 1);
        final curl = Path()..moveTo(part.first.dx, part.first.dy);
        for (final p in part.skip(1)) {
          curl.lineTo(p.dx, p.dy);
        }
        final mid = Offset.lerp(part.first, part.last, 0.5)!;
        curl.quadraticBezierTo(
            mid.dx, mid.dy + dir * w * 0.085, part.first.dx, part.first.dy);
        canvas.drawShadow(curl, Colors.black, w * 0.012, false);
        canvas.drawPath(
            curl,
            Paint()
              ..shader = ui.Gradient.linear(
                  mid,
                  mid + Offset(0, dir * w * 0.05),
                  const [Color(0xFFFFFFFF), Color(0xFFC9C6BF)]));
      }
    }
  }

  void _bubble(Canvas canvas, Rect r, int k, String text) {
    final colors = clipPalettes[design.look.palette];
    // اللون الأساسي يغيره المستخدم، والبقية من مجموعة القالب
    final order = [
      accent,
      Color(colors[1]),
      Color(colors[3]),
      Color(colors[4]),
      Color(colors[2]),
      second,
    ];
    final color = order[k % order.length];
    final c = r.center;
    final radius = r.shortestSide / 2;
    canvas.drawArc(
        Rect.fromCircle(center: c, radius: radius * 0.98),
        -pi * 0.85 + k,
        pi * 1.2,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = radius * 0.04
          ..color = _tint(color));
    canvas.drawArc(
        Rect.fromCircle(center: c, radius: radius * 0.8),
        k * 1.3,
        pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = radius * 0.17
          ..color = _tint(color));
    final disc = Path()
      ..addOval(Rect.fromCircle(center: c, radius: radius * 0.74));
    canvas.drawShadow(disc, Colors.black, radius * 0.09, true);
    canvas.drawPath(disc, Paint()..color = Colors.white);
    _fit(
        canvas,
        Rect.fromCenter(center: c, width: radius, height: radius * 0.8),
        text,
        Color.lerp(color, Colors.black, 0.25)!,
        FontWeight.w900,
        2);
  }

  // شعار المستخدم داخل دائرة، دون رسم مؤقت يظهر في التصدير
  // الصورة داخل الإطار: تكبير وتحريك وتدوير وقلب وشفافية
  void _drawPhoto(Canvas canvas, Rect r, ui.Image image,
      double Function(double, double) fit) {
    final k = fit(r.width / image.width, r.height / image.height) *
        _number('photoZoom', 1);
    final center = r.center +
        Offset(_number('photoX', 0) * r.width / 2,
            _number('photoY', 0) * r.height / 2);
    final paint = Paint()
      ..color = Colors.black.withValues(alpha: _number('photoOpacity', 1))
      ..filterQuality = FilterQuality.medium;
    if (gray) {
      paint.colorFilter = const ColorFilter.matrix([
        0.2126, 0.7152, 0.0722, 0, 0, //
        0.2126, 0.7152, 0.0722, 0, 0,
        0.2126, 0.7152, 0.0722, 0, 0,
        0, 0, 0, 1, 0,
      ]);
    }
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(_number('photoAngle', 0) * pi / 180);
    if (element['photoFlip'] == true) canvas.scale(-1, 1);
    canvas.drawImageRect(
        image,
        Offset.zero & Size(image.width.toDouble(), image.height.toDouble()),
        Rect.fromCenter(
            center: Offset.zero,
            width: image.width * k,
            height: image.height * k),
        paint);
    canvas.restore();
  }

  void _logo(Canvas canvas, Rect slot) {
    final image = photo == null ? null : ClipPhotos.instance[photo!];
    if (image == null) return;
    final r = Rect.fromCenter(
        center: slot.center,
        width: slot.width * _number('photoW', 1),
        height: slot.height * _number('photoH', 1));
    canvas.save();
    canvas.clipPath(element['photoShape'] == null
        ? (Path()..addOval(r.deflate(r.width * 0.02)))
        : _frameOf(r));
    _drawPhoto(canvas, r.deflate(r.width * 0.12), image, min);
    canvas.restore();
  }

  // ───── الكتل ─────

  void _block(Canvas canvas, Rect area, double width, int i) {
    final b = design.blocks[i];
    final r = Rect.fromLTWH(area.left + b.x * area.width,
        area.top + b.y * area.height, b.w * area.width, b.h * area.height);
    final thin = width * 0.004;
    final onAccent =
        accent.computeLuminance() > 0.45 ? const Color(0xFF111111) : Colors.white;
    switch (b.kind) {
      case 'H':
        _fit(canvas, r, _text(i), _ink, FontWeight.w900, 3);
      case 'G':
        _fit(canvas, r, _text(i), second, FontWeight.w900, 1);
      case 'Z':
        _decor(canvas, r, b.columns);
      case 'U':
        _bubble(canvas, r, b.columns, _text(i));
      case 'S':
        _fit(canvas, r, _text(i), accent, FontWeight.w700, 2);
      case 'C':
        _fit(canvas, r, _text(i), _ink.withValues(alpha: 0.72),
            FontWeight.w600, 2,
            limit: width * 0.045);
      case 'A':
        _fit(canvas, r, _text(i), accent, FontWeight.w700, 1,
            limit: width * 0.055);
      case 'D':
        // تاريخ من سطرين في ترويسة الصفحة
        design.category.strip
            ? _fit(canvas, r, _text(i), _ink, FontWeight.w700, 2)
            : _fit(canvas, r, _text(i), _ink.withValues(alpha: 0.72),
                FontWeight.w600, 1,
                limit: width * 0.045);
      case 'N':
        _fit(canvas, r, _text(i), accent, FontWeight.w900, 1);
      case 'K':
        canvas.drawRect(r, _tone(accent));
        _fit(canvas, r.deflate(r.height * 0.06), _text(i), onAccent,
            FontWeight.w800, 1);
      case 'O':
        final radius = r.shortestSide / 2;
        canvas.drawCircle(r.center, radius, _tone(accent));
        canvas.drawCircle(
            r.center,
            radius * 0.86,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = thin
              ..color = onAccent);
        _fit(
            canvas,
            Rect.fromCenter(
                center: r.center, width: radius * 1.35, height: radius * 1.05),
            _text(i),
            onAccent,
            FontWeight.w900,
            2);
      case 'B':
        _body(canvas, r, b.columns, width, _text(i));
      case 'T':
        _table(canvas, r, width, _text(i));
      case 'P':
        b.columns == 1 && design.category.page
            ? _logo(canvas, r)
            : _picture(canvas, r, width);
      case 'R':
        canvas.drawRect(
            Rect.fromLTWH(r.left, r.top, r.width, max(thin, r.height)),
            _tone(accent));
      case 'V':
        canvas.drawRect(
            Rect.fromLTWH(r.left, r.top, max(thin, r.width), r.height),
            _tone(accent));
      case 'X':
        final line = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = thin * 1.6;
        _tone(accent, line);
        canvas.drawRect(r, line);
        canvas.drawRect(r.deflate(width * 0.012), line..strokeWidth = thin * 0.6);
      case 'Q':
        _fit(canvas, r, '”', accent, FontWeight.w900, 1);
    }
  }

  TextStyle _style(double size, Color color, FontWeight weight,
          [double? height]) {
    final tone = color == accent &&
        (_accentShader != null || _number('accentOpacity', 1) < 1);
    return FontManager.style(
        font ?? design.look.font,
        TextStyle(
            fontSize: size,
            color: tone ? null : color,
            foreground: tone ? _tone(accent) : null,
            fontWeight: weight,
            height: height ?? 1.3));
  }

  Color _tint(Color c) =>
      c == accent ? c.withValues(alpha: c.a * _number('accentOpacity', 1)) : c;

  TextPainter _painter(String text, TextStyle style,
          {int? lines, TextAlign align = TextAlign.center}) =>
      TextPainter(
          text: TextSpan(text: text, style: style),
          textDirection: TextDirection.rtl,
          textAlign: align,
          maxLines: lines);

  // أكبر خط يتسع فيه النص داخل المستطيل
  void _fit(Canvas canvas, Rect r, String text, Color color, FontWeight weight,
      int lines,
      {double? limit}) {
    if (text.trim().isEmpty) return;
    var low = 2.0, high = min(r.height, limit ?? r.height);
    for (var step = 0; step < 9; step++) {
      final mid = (low + high) / 2;
      final p = _painter(text, _style(mid, color, weight), lines: lines)
        ..layout(maxWidth: r.width);
      // الكلمة الواحدة لا تنقسم على سطرين
      final longest = _painter(
          text.split(RegExp(r'\s+')).reduce((a, b) => a.length > b.length ? a : b),
          _style(mid, color, weight))
        ..layout();
      final fits = !p.didExceedMaxLines &&
          p.height <= r.height &&
          longest.width <= r.width;
      fits ? low = mid : high = mid;
    }
    final p = _painter(text, _style(low, color, weight), lines: lines)
      ..layout(minWidth: r.width, maxWidth: r.width);
    p.paint(canvas, Offset(r.left, r.top + (r.height - p.height) / 2));
  }

  // المتن موزع على أعمدة من اليمين
  void _body(Canvas canvas, Rect r, int columns, double width, String text) {
    if (text.trim().isEmpty) return;
    final size = width * 0.033;
    final style = _style(size, _ink.withValues(alpha: 0.88), FontWeight.w400, 1.55);
    final gap = width * 0.03;
    final w = (r.width - gap * (columns - 1)) / columns;
    final lines = max(1, (r.height / (size * 1.55)).floor());
    var rest = text.trim();
    for (var c = 0; c < columns && rest.isNotEmpty; c++) {
      final x = r.right - w - c * (w + gap);
      final p = _painter(rest, style, lines: lines, align: TextAlign.justify)
        ..layout(minWidth: w, maxWidth: w);
      p.paint(canvas, Offset(x, r.top));
      if (!p.didExceedMaxLines) break;
      final metrics = p.computeLineMetrics();
      final last = metrics.isEmpty ? 0.0 : metrics.last.baseline;
      final end = p.getLineBoundary(p.getPositionForOffset(Offset(w / 2, last - 1))).end;
      if (end <= 0 || end >= rest.length) break;
      rest = rest.substring(end).trim();
    }
  }

  void _table(Canvas canvas, Rect r, double width, String text) {
    final rows = text.split('\n').where((row) => row.trim().isNotEmpty).toList();
    if (rows.isEmpty) return;
    final h = r.height / rows.length;
    for (var i = 0; i < rows.length; i++) {
      final row = Rect.fromLTWH(r.left, r.top + i * h, r.width, h);
      if (i.isEven) {
        canvas.drawRect(row, _tone(accent.withValues(alpha: 0.13)));
      }
      canvas.drawRect(Rect.fromLTWH(r.left, row.bottom - 1, r.width, 1),
          _tone(accent.withValues(alpha: 0.5)));
      final cells = rows[i].split('|');
      final side = cells.length > 1 ? r.width * 0.25 : 0.0;
      _fit(
          canvas,
          Rect.fromLTRB(r.left + side, row.top, r.right - width * 0.02, row.bottom),
          cells.first,
          _ink,
          FontWeight.w700,
          1,
          limit: h * 0.7);
      if (cells.length > 1) {
        _fit(canvas, Rect.fromLTWH(r.left, row.top, side, h), cells[1], accent,
            FontWeight.w900, 1,
            limit: h * 0.75);
      }
    }
  }

  // صورة المستخدم، أو مكان صورة واضح إن لم تُضف بعد
  // إطار الصورة بعد التحكم في العرض والارتفاع وشكل القص
  Path _frameOf(Rect r) {
    final shape = element['photoShape'] as String?;
    if (shape == null) return Path()..addRect(r);
    return shapePath(shape, r.size, r.shortestSide * 0.04).shift(r.topLeft);
  }

  void _picture(Canvas canvas, Rect slot, double width) {
    final image = photo == null ? null : ClipPhotos.instance[photo!];
    final r = Rect.fromCenter(
        center: slot.center,
        width: slot.width * _number('photoW', 1),
        height: slot.height * _number('photoH', 1));
    final frame = _frameOf(r);
    canvas.save();
    canvas.clipPath(frame);
    if (image != null) {
      _drawPhoto(canvas, r, image, max);
    } else {
      canvas.drawRect(
          r,
          Paint()
            ..shader = ui.Gradient.linear(r.topCenter, r.bottomCenter, [
              Color.lerp(paper, gray ? Colors.grey : accent, 0.22)!,
              Color.lerp(paper, gray ? Colors.black : accent, 0.42)!,
            ]));
      final hill = Path()
        ..moveTo(r.left, r.bottom)
        ..lineTo(r.left + r.width * 0.32, r.top + r.height * 0.48)
        ..lineTo(r.left + r.width * 0.52, r.top + r.height * 0.7)
        ..lineTo(r.left + r.width * 0.72, r.top + r.height * 0.55)
        ..lineTo(r.right, r.bottom)
        ..close();
      canvas.drawPath(hill, Paint()..color = const Color(0x66000000));
      canvas.drawCircle(
          r.topLeft + Offset(r.width * 0.74, r.height * 0.24),
          r.shortestSide * 0.09,
          Paint()..color = const Color(0xCCFFFFFF));
    }
    canvas.restore();
    canvas.drawPath(
        frame,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 0.003
          ..color = _ink.withValues(alpha: 0.5));
  }

  @override
  bool shouldRepaint(ClippingPainter old) =>
      old.signature != signature;
}

// القصاصة وحدها PNG بخلفية شفافة
Future<Uint8List> renderClipping(Json e, [double width = 1600]) async {
  final d = clipDesigns[(e['design'] as num).toInt()];
  final ratio =
      e['w'] == null ? d.aspect : num_(e, 'h') / max(1, num_(e, 'w'));
  final size = Size(width, width * ratio);
  for (final path in clippingImages(e)) {
    await ClipPhotos.instance.load(path);
  }
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final opacity = num_(e, 'opacity', 1).clamp(0.05, 1.0).toDouble();
  if (opacity < 1) {
    canvas.saveLayer(Offset.zero & size,
        Paint()..color = Colors.black.withValues(alpha: opacity));
  }
  ClippingPainter(e).paint(canvas, size);
  if (opacity < 1) canvas.restore();
  final picture = recorder.endRecording();
  final image =
      await picture.toImage(size.width.round(), size.height.round());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}
