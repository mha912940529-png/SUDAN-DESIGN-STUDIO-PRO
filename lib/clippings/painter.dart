import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../font_manager.dart';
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
      : design = clipDesigns[(e['design'] as num).toInt()],
        texts = Map<String, dynamic>.from((e['texts'] ?? const {}) as Map),
        accent = Color((e['color'] ?? 0xFF1A1A1A) as int),
        paper = Color((e['paper'] ??
            clipDesigns[(e['design'] as num).toInt()].look.paper) as int),
        font = e['font'] as String?,
        photo = e['photo'] as String?,
        gray = (e['gray'] ??
            clipDesigns[(e['design'] as num).toInt()].look.age) as bool,
        super(repaint: ClipPhotos.instance) {
    if (photo != null) ClipPhotos.instance.load(photo!);
  }

  final ClipDesign design;
  final Map<String, dynamic> texts;
  final Color accent, paper;
  final String? font, photo;
  final bool gray;

  bool get _dark => paper.computeLuminance() < 0.3;
  Color get _ink => _dark ? Colors.white : const Color(0xFF191919);

  String _text(int i) =>
      texts['$i'] as String? ?? design.sample(i) ?? '';

  @override
  void paint(Canvas canvas, Size size) {
    final look = design.look;
    final random = Random(design.id * 31 + 7);
    final margin = size.width * 0.035;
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
    canvas.drawShadow(outline, Colors.black, size.width * 0.012, true);
    canvas.drawPath(outline, Paint()..color = paper);
    canvas.save();
    canvas.clipPath(outline);
    if (look.age) _age(canvas, sheet, random);
    final inside = sheet.deflate(size.width * 0.05);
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
      ..strokeWidth = r.width * 0.005
      ..color = accent;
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
        _fit(canvas, r, _text(i), _ink.withValues(alpha: 0.72),
            FontWeight.w600, 1,
            limit: width * 0.045);
      case 'N':
        _fit(canvas, r, _text(i), accent, FontWeight.w900, 1);
      case 'K':
        canvas.drawRect(r, Paint()..color = accent);
        _fit(canvas, r.deflate(r.height * 0.06), _text(i), onAccent,
            FontWeight.w800, 1);
      case 'O':
        final radius = r.shortestSide / 2;
        canvas.drawCircle(r.center, radius, Paint()..color = accent);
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
        _picture(canvas, r, width);
      case 'R':
        canvas.drawRect(
            Rect.fromLTWH(r.left, r.top, r.width, max(thin, r.height)),
            Paint()..color = accent);
      case 'V':
        canvas.drawRect(
            Rect.fromLTWH(r.left, r.top, max(thin, r.width), r.height),
            Paint()..color = accent);
      case 'X':
        final line = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = thin * 1.6
          ..color = accent;
        canvas.drawRect(r, line);
        canvas.drawRect(r.deflate(width * 0.012), line..strokeWidth = thin * 0.6);
      case 'Q':
        _fit(canvas, r, '”', accent, FontWeight.w900, 1);
    }
  }

  TextStyle _style(double size, Color color, FontWeight weight,
          [double? height]) =>
      FontManager.style(
          font ?? design.look.font,
          TextStyle(
              fontSize: size,
              color: color,
              fontWeight: weight,
              height: height ?? 1.3));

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
        canvas.drawRect(row, Paint()..color = accent.withValues(alpha: 0.13));
      }
      canvas.drawRect(Rect.fromLTWH(r.left, row.bottom - 1, r.width, 1),
          Paint()..color = accent.withValues(alpha: 0.5));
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
  void _picture(Canvas canvas, Rect r, double width) {
    final image = photo == null ? null : ClipPhotos.instance[photo!];
    canvas.save();
    canvas.clipRect(r);
    if (image != null) {
      paintImage(
          canvas: canvas,
          rect: r,
          image: image,
          fit: BoxFit.cover,
          colorFilter: gray
              ? const ColorFilter.matrix([
                  0.2126, 0.7152, 0.0722, 0, 0, //
                  0.2126, 0.7152, 0.0722, 0, 0,
                  0.2126, 0.7152, 0.0722, 0, 0,
                  0, 0, 0, 1, 0,
                ])
              : null,
          filterQuality: FilterQuality.medium);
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
    canvas.drawRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 0.003
          ..color = _ink.withValues(alpha: 0.5));
  }

  @override
  bool shouldRepaint(ClippingPainter old) =>
      old.design.id != design.id ||
      old.accent != accent ||
      old.paper != paper ||
      old.font != font ||
      old.photo != photo ||
      old.gray != gray ||
      old.texts.toString() != texts.toString();
}

// القصاصة وحدها PNG بخلفية شفافة
Future<Uint8List> renderClipping(Json e, [double width = 1600]) async {
  final d = clipDesigns[(e['design'] as num).toInt()];
  final ratio =
      e['w'] == null ? d.aspect : num_(e, 'h') / max(1, num_(e, 'w'));
  final size = Size(width, width * ratio);
  if (e['photo'] != null) await ClipPhotos.instance.load(e['photo'] as String);
  final recorder = ui.PictureRecorder();
  ClippingPainter(e).paint(Canvas(recorder), size);
  final picture = recorder.endRecording();
  final image =
      await picture.toImage(size.width.round(), size.height.round());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}
