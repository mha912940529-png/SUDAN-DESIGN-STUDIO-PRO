import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../clippings/painter.dart';
import '../shapes.dart';
import 'masks.dart';
import 'perspective.dart';

// ما يطبق على أي عنصر: المنظور والقص بالشكل والزوايا والصبغة والحدود

double _n(Map<String, dynamic> e, String k, [double other = 0]) =>
    ((e[k] ?? other) as num).toDouble();

Path outlineOf(Map<String, dynamic> e, Size size) {
  final mask = e['mask'] as Map?;
  if (mask != null) return maskPath(mask, size);
  final shape = e['clipShape'] as String?;
  if (shape != null) {
    return shapePath(shape, size, size.shortestSide * 0.04);
  }
  return Path()
    ..addRRect(RRect.fromRectAndRadius(
        Offset.zero & size, Radius.circular(_n(e, 'radius'))));
}

class _OutlineClipper extends CustomClipper<Path> {
  _OutlineClipper(this.e) : key = '${e['clipShape']}|${e['radius']}|${e['mask']}';
  final Map<String, dynamic> e;
  final String key;

  @override
  Path getClip(Size size) => outlineOf(e, size);

  @override
  bool shouldReclip(_OutlineClipper old) => old.key != key;
}

class StrokePainter extends CustomPainter {
  StrokePainter(this.e)
      : key = '${e['border']}|${e['borderColor']}|${e['borderStyle']}|'
            '${e['innerShadow']}|${e['radius']}|${e['clipShape']}|${e['mask']}';
  final Map<String, dynamic> e;
  final String key;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = outlineOf(e, size);
    final inner = _n(e, 'innerShadow');
    if (inner > 0) {
      canvas.save();
      canvas.clipPath(outline);
      final around = Path.combine(
          PathOperation.difference,
          Path()..addRect((Offset.zero & size).inflate(inner * 4)),
          outline);
      canvas.drawPath(
          around,
          Paint()
            ..color = const Color(0xB0000000)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, inner / 2)
            ..style = PaintingStyle.fill);
      canvas.drawPath(
          outline,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = inner
            ..color = const Color(0x70000000)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, inner / 2));
      canvas.restore();
    }
    final width = _n(e, 'border');
    if (width <= 0) return;
    final color = Color((e['borderColor'] ?? 0xFF000000) as int);
    Paint line(double w) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..color = color;
    // الخط يرسم داخل العنصر
    canvas.save();
    canvas.clipPath(outline);
    switch (e['borderStyle']) {
      case 'dashed':
        for (final m in outline.computeMetrics()) {
          final dash = max(4.0, width * 3);
          for (var d = 0.0; d < m.length; d += dash * 1.7) {
            canvas.drawPath(m.extractPath(d, d + dash), line(width * 2));
          }
        }
      case 'double':
        // خطان بينهما فراغ
        canvas.saveLayer(Offset.zero & size, Paint());
        canvas.drawPath(outline, line(width * 2));
        canvas.drawPath(outline, line(width * 4 / 3)..blendMode = BlendMode.clear);
        canvas.drawPath(outline, line(width * 2 / 3));
        canvas.restore();
      default:
        canvas.drawPath(outline, line(width * 2));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(StrokePainter old) => old.key != key;
}

// حد ملون وظل يتبعان شكل العنصر المقصوص نفسه لا مربعه
Widget sticker(Map<String, dynamic> e, Widget child) {
  final outline = _n(e, 'outline'), shadow = _n(e, 'cutShadow');
  if (outline <= 0 && shadow <= 0) return child;
  Widget copy(Color color) => ColorFiltered(
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn), child: child);
  Widget at(Offset offset, Widget layer) => Positioned.fill(
      child: Transform.translate(offset: offset, child: layer));
  return Stack(clipBehavior: Clip.none, children: [
    if (shadow > 0)
      at(
        Offset(outline + 10 * shadow, outline + 12 * shadow),
        ImageFiltered(
          imageFilter: ui.ImageFilter.blur(
              sigmaX: 2 + 7 * shadow,
              sigmaY: 2 + 7 * shadow,
              tileMode: TileMode.decal),
          child: copy(Colors.black.withValues(alpha: 0.25 + 0.4 * shadow)),
        ),
      ),
    if (outline > 0)
      for (var i = 0; i < 20; i++)
        at(
          Offset(cos(i * pi / 10), sin(i * pi / 10)) * outline,
          copy(Color((e['outlineColor'] ?? 0xFFFFFFFF) as int)),
        ),
    Positioned.fill(child: child),
  ]);
}

// الصبغة والقص والحدود حول محتوى العنصر
Widget decorate(Map<String, dynamic> e, Widget child) {
  var content = child;
  if (e['tint'] != null) {
    content = ColorFiltered(
      colorFilter: ColorFilter.mode(
          Color(e['tint'] as int).withValues(alpha: _n(e, 'tintAmount', 0.4)),
          BlendMode.srcATop),
      child: content,
    );
  }
  final feather = _n((e['mask'] as Map?)?.cast<String, dynamic>() ?? const {},
      'feather');
  if (feather > 0) {
    final key = '${e['mask']}';
    final inner = content;
    content = ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) =>
          featherShader(outlineOf(e, rect.size), rect, feather, key),
      child: inner,
    );
  } else if (e['mask'] != null ||
      e['clipShape'] != null ||
      _n(e, 'radius') > 0) {
    content = ClipPath(clipper: _OutlineClipper(e), child: content);
  }
  if (_n(e, 'border') > 0 || _n(e, 'innerShadow') > 0) {
    content = CustomPaint(foregroundPainter: StrokePainter(e), child: content);
  }
  return content;
}

Widget tilted(Map<String, dynamic> e, Widget child) {
  if (e['persp'] == null) return child;
  return LayoutBuilder(
    builder: (context, box) => Transform(
      transform: perspectiveMatrix(
          perspectiveOf(e), box.maxWidth, box.maxHeight),
      child: child,
    ),
  );
}

// صورة المستخدم تأخذ شكل العنصر نفسه. [mask] هو ما تُقص الصورة على شكله
Widget imageFilled(Map<String, dynamic> e, Widget child, {Widget? mask}) {
  final path = e['fillImage'] as String?;
  if (path == null) return child;
  return AnimatedBuilder(
    animation: ClipPhotos.instance,
    builder: (context, _) {
      final image = ClipPhotos.instance[path];
      if (image == null) {
        ClipPhotos.instance.load(path);
        return child;
      }
      return Stack(fit: StackFit.expand, children: [
        child,
        Opacity(
          opacity: _n(e, 'fillImageOpacity', 1),
          child: ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (rect) =>
                placedShader(e, 'fillImage', image, rect),
            child: mask ?? child,
          ),
        ),
      ]);
    },
  );
}

// العمق المجسم: نسخ معتمة من شكل العنصر خلفه باتجاه مختار
Widget extruded(Map<String, dynamic> e, Widget child) {
  final depth = _n(e, 'depth');
  if (depth <= 0) return child;
  final a = _n(e, 'depthAngle', 45) * pi / 180;
  final step = Offset(cos(a), sin(a));
  final count = depth.ceil().clamp(1, 24);
  return Stack(fit: StackFit.expand, clipBehavior: Clip.none, children: [
    for (var i = count; i > 0; i--)
      IgnorePointer(
        child: Transform.translate(
          offset: step * (depth * i / count),
          child: ColorFiltered(
            colorFilter: ColorFilter.mode(
                Color.lerp(const Color(0xFF6B6B6B), const Color(0xFF262626),
                    i / count)!,
                BlendMode.srcIn),
            child: child,
          ),
        ),
      ),
    child,
  ]);
}

// كل خصائص المظهر التي يزيلها زر «إعادة الأصل»
const lookKeys = [
  'outline', 'outlineColor', 'cutShadow', 'fx', //
  'mask', 'imgZoom', 'imgX', 'imgY', 'imgAngle', 'opacity', 'persp', 'border', 'borderColor', 'borderStyle', 'radius', //
  'innerShadow', 'shadow', 'tint', 'tintAmount', 'clipShape',
  'flipX', 'flipY', 'angle', 'gradient', 'fade', 'tiltX', 'tiltY', 'depth',
  'depthAngle', 'shadowOn', 'shadowAngle', 'shadowDist', 'shadowBlur',
  'shadowOpacity', 'fillImage', 'fillImageZoom', 'fillImageX', 'fillImageY',
  'fillImageOpacity', 'paperImage', 'paperImageZoom', 'paperImageX',
  'paperImageY', 'paperImageOpacity',
];
