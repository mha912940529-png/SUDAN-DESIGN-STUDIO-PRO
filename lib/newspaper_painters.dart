import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';

import 'ad_backgrounds.dart';
import 'color_sheet.dart';
import 'contour.dart';
import 'fade.dart';
import 'kashida.dart';
import 'font_manager.dart';
import 'clippings/painter.dart';
import 'newspaper_model.dart';
import 'collage/view.dart';
import 'press/paths.dart';
import 'press/effects.dart';
import 'press/fx.dart';
import 'press/page_header.dart';
import 'quote_marks.dart';
import 'scenes.dart';
import 'press/masks.dart';
import 'shadow.dart';
import 'shapes.dart';

// العناصر التي يلتف النص حولها (الصور تلقائياً)
List<Rect> _obstacles(Json text, List<dynamic> items) {
  final origin = Offset(num_(text, 'x'), num_(text, 'y'));
  final result = <Rect>[];
  for (final raw in items) {
    if ((raw as Map)['hidden'] == true) continue;
    final item = raw as Json;
    final type = item['type'];
    if (type == 'text' || type == 'frame') continue;
    if ((item['push'] ?? (type == 'image' || type == 'scene')) != true) continue;
    // القلب في اتجاه واحد يعكس زاوية الدوران
    final flipX = item['flipX'] == true, flipY = item['flipY'] == true;
    final a = num_(item, 'angle') * pi / 180 * (flipX != flipY ? -1 : 1);
    final w = num_(item, 'w');
    final h = num_(item, 'h');
    final center = Offset(num_(item, 'x') + w / 2, num_(item, 'y') + h / 2);
    // صورة شفافة: نلتف حول شكلها لا حول مربعها
    final contour = type == 'image' && item['tight'] != false
        ? contourCache[item['path']]
        : null;
    // الصورة الممدودة: شكلها يُحسب بمقاسها الأساسي ثم يمتد
    final base = (item['base'] as List?)?.cast<num>();
    final bw = base?[0].toDouble() ?? w;
    final bh = base?[1].toDouble() ?? h;
    final mask = item['mask'] as Map?;
    var parts = mask != null
        ? _maskParts(mask, Size(w, h))
        : contour
            ?.rects(Size(bw, bh), contain: item['fit'] == 'contain')
            .map((r) => Rect.fromLTRB(r.left * w / bw, r.top * h / bh,
                r.right * w / bw, r.bottom * h / bh))
            .toList() ??
        [Offset.zero & Size(w, h)];
    // أعلى وأسفل أو جهة واحدة: العنصر يحجز الأسطر التي يقطعها
    final mode = item['wrapMode'];
    if (mode != null) parts = [Offset.zero & Size(w, h)];
    for (final part in parts) {
      // المربع المحيط بالجزء بعد تدويره
      var c = part.center - Offset(w / 2, h / 2);
      c = Offset(flipX ? -c.dx : c.dx, flipY ? -c.dy : c.dy);
      var r = Rect.fromCenter(
        center: center +
            Offset(c.dx * cos(a) - c.dy * sin(a),
                c.dx * sin(a) + c.dy * cos(a)),
        width: part.width * cos(a).abs() + part.height * sin(a).abs(),
        height: part.width * sin(a).abs() + part.height * cos(a).abs(),
      ).inflate(num_(item, 'wrapGap', 4));
      const far = 100000.0;
      if (mode == 'bands' || mode == 'right') {
        r = Rect.fromLTRB(-far, r.top, r.right, r.bottom);
      }
      if (mode == 'bands' || mode == 'left') {
        r = Rect.fromLTRB(r.left, r.top, far, r.bottom);
      }
      result.add(r.shift(-origin));
    }
  }
  return result;
}

final _arabic = RegExp('[\u0600-\u06FF]');

TextStyle _styleOf(Json e) => FontManager.style(
      e['font'] as String,
      TextStyle(
        fontSize: num_(e, 'size'),
        color: Color(e['color'] as int),
        // زر العريض يغلب، وإلا فالسمك المختار
        fontWeight: e['bold'] == true
            ? FontWeight.w700
            : FontWeight.values[((e['weight'] ?? 400) as int) ~/ 100 - 1],
        fontStyle: e['italic'] == true ? FontStyle.italic : FontStyle.normal,
        // تباعد الحروف يقطع اتصال العربية، فهو للنص اللاتيني فقط
        letterSpacing: _arabic.hasMatch(e['text'] as String)
            ? null
            : num_(e, 'letterSpacing'),
        decoration: TextDecoration.combine([
          if (e['underline'] == true) TextDecoration.underline,
          if (e['strike'] == true) TextDecoration.lineThrough,
        ]),
      ),
    );

FlowPainter _flowOf(Json e, List<dynamic> items, TextStyle style,
        {bool selected = false}) =>
    FlowPainter(
      text: e['text'] as String,
      style: style,
      align: e['align'] as String,
      lineHeight: num_(e, 'size') * num_(e, 'spacing', 1.5),
      obstacles: [
        // النص داخل شكل: ما خارج الشكل عائق
        if (e['mask'] != null)
          for (final o in _outside(e['mask'] as Map,
              Size(max(1.0, num_(e, 'w')), max(1.0, num_(e, 'h')))))
            o.shift(Offset(-num_(e, 'pad'), -num_(e, 'pad'))),
        if (e['wrap'] == true)
          for (final o in _obstacles(e, items))
            o.shift(Offset(-num_(e, 'pad'), -num_(e, 'pad')))
      ],
      wordSpace: num_(e, 'wordSpace', 1),
      paragraphGap: num_(e, 'paraGap'),
      centerLast: e['mask'] != null,
      showOverflow: selected,
      stretch: num_(e, 'stretch', 1),
      ltr: e['dir'] == 'ltr',
      columns: num_(e, 'columns', 1).toInt(),
      gap: num_(e, 'colGap', 12),
      rule: e['rule'] == true,
    );

// عدد الكلمات التي يتسع لها مربع النص
int fittedWords(Json e, List<dynamic> items) => _flowOf(e, items, _styleOf(e))
    .layout(Size(max(1.0, num_(e, 'w') - num_(e, 'pad') * 2),
        max(1.0, num_(e, 'h') - num_(e, 'pad') * 2)))
    .placed;

final _outsideCache = <String, List<Rect>>{};

// مستطيلات ما خارج الشكل داخل مربعه، شرائح رفيعة أفقية
List<Rect> _outside(Map mask, Size size) {
  final id = '$mask|${size.width}|${size.height}';
  final old = _outsideCache[id];
  if (old != null) return old;
  const rows = 96, cols = 90;
  final path = maskPath(mask, size);
  final out = <Rect>[];
  for (var r = 0; r < rows; r++) {
    final top = size.height * r / rows, bottom = size.height * (r + 1) / rows;
    int? from;
    for (var c = 0; c <= cols; c++) {
      // الخانة داخل الشكل إن كان أعلاها وأسفلها فيه، فلا تُقص الحروف
      final x = size.width * (c + 0.5) / cols;
      final outside = c < cols &&
          !(path.contains(Offset(x, top + 0.3)) &&
              path.contains(Offset(x, bottom - 0.3)));
      if (outside) {
        from ??= c;
      } else if (from != null) {
        out.add(Rect.fromLTRB(
            from == 0 ? -1000 : size.width * from / cols,
            top,
            c == cols ? size.width + 1000 : size.width * c / cols,
            bottom));
        from = null;
      }
    }
  }
  if (_outsideCache.length > 40) {
    _outsideCache.remove(_outsideCache.keys.first);
  }
  return _outsideCache[id] = out;
}

// ───── احتواء النص كله تلقائياً ─────

// هل يظهر النص كله بهذا الحجم وهذه المساحة؟
bool textFits(Json e, List<dynamic> items,
    {double? size, double? w, double? h}) {
  final t = Map<String, dynamic>.from(e);
  final cx = num_(e, 'x') + num_(e, 'w') / 2;
  if (size != null) t['size'] = size;
  if (w != null) {
    t['w'] = w;
    t['x'] = cx - w / 2;
  }
  if (h != null) t['h'] = h;
  final pad = num_(t, 'pad');
  return !_flowOf(t, items, _styleOf(t))
      .layout(Size(
          max(1.0, num_(t, 'w') - pad * 2), max(1.0, num_(t, 'h') - pad * 2)))
      .overflow;
}

// أصغر أو أكبر قيمة تحقق الشرط، بالتنصيف
double _search(double low, double high, bool Function(double) ok,
    {required bool largest}) {
  for (var i = 0; i < 11; i++) {
    final mid = (low + high) / 2;
    if (ok(mid) == largest) {
      low = mid;
    } else {
      high = mid;
    }
  }
  return largest ? low : high;
}

void _bestSize(Json e, List<dynamic> items) => e['size'] = (_search(
                3, 200, (v) => textFits(e, items, size: v), largest: true) *
            10)
        .floor() /
    10;

// يضبط النصوص ذات الاحتواء التلقائي. ما يغيره المستخدم يبقى، والآخر يتكيف:
// غيّر الخط فيتكيف المربع، أو اسحب المربع فيتكيف الخط.
// يعيد true إن تغير شيء
bool fitTexts(List<dynamic> items, double pageHeight) {
  var changed = false;
  for (final raw in items) {
    final e = raw as Json;
    if (e['type'] != 'text' || e['auto'] == null || e['hidden'] == true) {
      continue;
    }
    final last = (e['fitBox'] as List?)?.cast<num>();
    if (last != null) {
      final sized = (num_(e, 'size', 14) - (e['fitSize'] as num)).abs() > 0.01;
      final boxed = (num_(e, 'h') - last[1]).abs() > 0.5;
      if (boxed) {
        e['auto'] = 'size';
      } else if (sized) {
        e['auto'] = 'height';
      }
    }
    final key = [
      e['auto'], e['text'].hashCode, e['size'], e['w'], e['h'], e['x'], //
      e['y'], e['font'], e['spacing'], e['columns'], e['colGap'], e['pad'],
      '${e['mask']}', e['bold'], e['italic'], e['stretch'], e['wordSpace'],
      e['paraGap'], e['spacingLetters'], e['align'], e['dir'],
      if (e['wrap'] == true) _obstacles(e, items).join(),
    ].join('|');
    if (key == e['fitKey']) continue;
    if (e['auto'] == 'size') {
      _bestSize(e, items);
    } else {
      final limit = max(40.0, pageHeight - num_(e, 'y') - 4);
      if (e['mask'] != null) {
        // الشكل يكبر أو يصغر بنسبته
        final w = num_(e, 'w'), h = num_(e, 'h');
        final most = limit / h;
        if (textFits(e, items, w: w * most, h: h * most)) {
          final k = _search(
              0.05, most, (k) => textFits(e, items, w: w * k, h: h * k),
              largest: false);
          e['x'] = num_(e, 'x') + (w - w * k) / 2;
          e['w'] = w * k;
          e['h'] = h * k;
        } else {
          _bestSize(e, items);
        }
      } else if (textFits(e, items, h: limit)) {
        e['h'] = _search(8, limit, (v) => textFits(e, items, h: v),
                largest: false)
            .ceilToDouble();
      } else {
        // لا يسعه ما بقي من الصفحة: يصغر الخط حتى يظهر كله
        e['h'] = limit;
        _bestSize(e, items);
      }
    }
    e['fitSize'] = num_(e, 'size', 14);
    e['fitBox'] = [num_(e, 'w'), num_(e, 'h')];
    e['fitKey'] = [
      e['auto'], e['text'].hashCode, e['size'], e['w'], e['h'], e['x'], //
      e['y'], e['font'], e['spacing'], e['columns'], e['colGap'], e['pad'],
      '${e['mask']}', e['bold'], e['italic'], e['stretch'], e['wordSpace'],
      e['paraGap'], e['spacingLetters'], e['align'], e['dir'],
      if (e['wrap'] == true) _obstacles(e, items).join(),
    ].join('|');
    changed = true;
  }
  return changed;
}

// الصورة داخل إطارها أو قناعها: تكبير وتحريك وتدوير دون تغيير الإطار
Widget placedImage(Json e, Widget child) {
  final zoom = num_(e, 'imgZoom', 1), angle = num_(e, 'imgAngle');
  final x = num_(e, 'imgX'), y = num_(e, 'imgY');
  if (zoom == 1 && angle == 0 && x == 0 && y == 0) return child;
  return ClipRect(
    child: LayoutBuilder(
      builder: (context, box) => Transform.translate(
        offset: Offset(x * box.maxWidth, y * box.maxHeight),
        child: Transform.rotate(
          angle: angle * pi / 180,
          child: Transform.scale(
              scale: zoom, child: SizedBox.expand(child: child)),
        ),
      ),
    ),
  );
}

// مقاطع أفقية لشكل القناع حتى يلتف النص حول حدوده الفعلية
List<Rect> _maskParts(Map mask, Size size) {
  const rows = 24, cols = 40;
  final path = maskPath(mask, size);
  final parts = <Rect>[];
  for (var r = 0; r < rows; r++) {
    final y = size.height * (r + 0.5) / rows;
    double? from, to;
    for (var c = 0; c < cols; c++) {
      if (!path.contains(Offset(size.width * (c + 0.5) / cols, y))) continue;
      from ??= size.width * c / cols;
      to = size.width * (c + 1) / cols;
    }
    if (from != null) {
      parts.add(Rect.fromLTRB(
          from, size.height * r / rows, to!, size.height * (r + 1) / rows));
    }
  }
  return parts;
}

// يمد المحتوى مع المربع دون أن يقص منه شيئاً
Widget _stretched(Json e, Widget child) {
  final base = (e['base'] as List?)?.cast<num>();
  if (base == null) return child;
  return FittedBox(
    fit: BoxFit.fill,
    child: SizedBox(
        width: base[0].toDouble(), height: base[1].toDouble(), child: child),
  );
}

Widget _inner(Json e, List<dynamic> items, bool selected) {
  final color = Color(e['color'] as int);
  switch (e['type']) {
    case 'text':
      final style = _styleOf(e);
      FlowPainter flow(TextStyle s) =>
          _flowOf(e, items, s, selected: selected);
      final outline = num_(e, 'outline');
      return DecoratedBox(
        decoration: BoxDecoration(
          color: Color((e['bg'] ?? 0) as int),
          gradient: e['bgGradient'] == null
              ? null
              : blendGradient((e['bgGradient'] as List).cast<int>(),
                  (e['bgType'] ?? 'linear') as String),
        ),
        child: Padding(
          padding: EdgeInsets.all(num_(e, 'pad')),
          child: Stack(
          fit: StackFit.expand,
          children: [
            // حدود الحروف تُرسم تحت النص
            if (outline > 0)
              CustomPaint(
                painter: flow(TextStyle(
                  fontFamily: style.fontFamily,
                  fontVariations: style.fontVariations,
                  fontSize: style.fontSize,
                  fontWeight: style.fontWeight,
                  fontStyle: style.fontStyle,
                  letterSpacing: style.letterSpacing,
                  foreground: Paint()
                    ..style = PaintingStyle.stroke
                    ..strokeWidth = outline * 2
                    ..strokeJoin = StrokeJoin.round
                    ..color =
                        Color((e['outlineColor'] ?? 0xFFFFFFFF) as int),
                )),
              ),
            _gradient(e, CustomPaint(painter: flow(style))),
          ],
        ),
        ),
      );
    case 'image':
      return sticker(
          e,
          applyFx(
              e,
              _stretched(
        e,
        placedImage(
          e,
          Image.file(
            File(e['path'] as String),
            fit: e['fit'] == 'contain' ? BoxFit.contain : BoxFit.cover,
            filterQuality: FilterQuality.medium,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.broken_image, color: Colors.grey),
          ),
        ),
      )));
    case 'scene':
      return _stretched(
        e,
        CustomPaint(
          size: Size.infinite,
          painter: ScenePainter((e['scene'] ?? 'city') as String,
              ((e['seed'] ?? 0) as num).toInt()),
        ),
      );
    case 'clipping':
      return _stretched(
          e, CustomPaint(size: Size.infinite, painter: ClippingPainter(e)));
    case 'quote':
      return _stretched(e,
          _gradient(e, CustomPaint(size: Size.infinite, painter: QuotePainter.of(e))));
    case 'backdrop':
      return CustomPaint(
        painter: AdBackdropPainter((e['design'] ?? 0) as int, color,
            Color((e['color2'] ?? 0xFFFFFFFF) as int)),
      );
    case 'frame':
      return _gradient(
        e,
        CustomPaint(
          painter: FramePainter(
              e['frame'] as String, color, num_(e, 'thickness', 6)),
        ),
      );
    case 'draw':
      return _gradient(e, CustomPaint(painter: _DrawPainter(e)));
    case 'header':
      return CustomPaint(
          painter: HeaderPainter((e['header'] as Map).cast<String, dynamic>()),
          child: const SizedBox.expand());
    case 'collage':
      return CollageView((e['collage'] as Map).cast<String, dynamic>());
    case 'path':
      return _gradient(
          e, CustomPaint(size: Size.infinite, painter: PathPainter(e)));
    default:
      return _gradient(
        e,
        CustomPaint(
          painter: ShapePainter(
            (e['shape'] ?? e['type']) as String,
            color,
            e['filled'] == true,
            num_(e, 'thickness', 2),
          ),
        ),
      );
  }
}

// اتجاه التدرج بالدرجات
(Alignment, Alignment) _direction(double degrees) {
  final a = degrees * pi / 180;
  final end = Alignment(cos(a), sin(a));
  return (Alignment(-end.x, -end.y), end);
}

// خطي أو دائري أو زاوي، بلونين أو ثلاثة
Gradient gradientOf(Json e, Alignment begin, Alignment end) {
  final colors = [
    Color(e['color'] as int),
    if (e['color3'] != null) Color(e['color3'] as int),
    Color((e['color2'] ?? 0xFF2D7FF9) as int),
  ];
  return switch (e['gradType']) {
    'radial' => RadialGradient(colors: colors, radius: 0.75),
    'sweep' => SweepGradient(
        colors: [...colors, colors.first],
        transform: GradientRotation(num_(e, 'gradAngle', 90) * pi / 180)),
    _ => LinearGradient(begin: begin, end: end, colors: colors),
  };
}

// يلون المحتوى بالتدرج
Widget _gradient(Json e, Widget child) {
  if (e['gradient'] != true) return child;
  final (begin, end) = _direction(num_(e, 'gradAngle', 90));
  return ShaderMask(
    blendMode: BlendMode.srcIn,
    shaderCallback: (rect) => gradientOf(e, begin, end).createShader(rect),
    child: child,
  );
}

// التلاشي: إلى شفافية أو إلى لون مختار
Widget _fade(Json e, Widget child) {
  if (num_(e, 'fade') <= 0 || fadeModeOf(e) == 'none') return child;
  // التصاميم القديمة كانت بزاوية
  if (e['fadeMode'] == null && e['fadeAngle'] != null) {
    final (begin, end) = _direction(num_(e, 'fadeAngle', 90));
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => LinearGradient(
        begin: begin,
        end: end,
        colors: const [Colors.black, Colors.black, Colors.transparent],
        stops: [0, 1 - num_(e, 'fade').clamp(0.0, 1.0).toDouble(), 1],
      ).createShader(rect),
      child: child,
    );
  }
  return ShaderMask(
    blendMode: e['fadeColor'] == null ? BlendMode.dstIn : BlendMode.srcATop,
    shaderCallback: (rect) => fadeGradient(e, rect).createShader(rect),
    child: child,
  );
}

// محتوى العنصر، وصورة المستخدم داخل شكله إن اختارها.
// النص تملأ الصورة حروفه فقط ولا تغطي خلفيته
Widget _filled(Json e, List<dynamic> items, bool selected) {
  final inner = _inner(e, items, selected);
  if (e['type'] == 'image' || e['type'] == 'clipping') return inner;
  return imageFilled(e, inner,
      mask: e['type'] == 'text'
          ? _inner(
              Map<String, dynamic>.from(e)
                ..remove('bg')
                ..remove('bgGradient'),
              items,
              false)
          : null);
}

// محتوى العنصر مع التدوير والشفافية والحدود والظل
Widget elementContent(Json e, List<dynamic> items, {bool selected = false}) {
  if (e['hidden'] == true) return const SizedBox.shrink();
  final content = _content(e, items, selected: selected);
  if (e['flipX'] != true && e['flipY'] != true) return content;
  return Transform.flip(
      flipX: e['flipX'] == true, flipY: e['flipY'] == true, child: content);
}

Widget _content(Json e, List<dynamic> items, {required bool selected}) {
  return Transform.rotate(
    angle: num_(e, 'angle') * pi / 180,
    child: Opacity(
      opacity: num_(e, 'opacity', 1).clamp(0.0, 1.0).toDouble(),
      child: tilted(
        e,
        DecoratedBox(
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
          child: SizedBox.expand(
            child: withShadow(
                e,
                extruded(
                    e,
                    decorate(
                        e,
                        _fade(
                            e,
                            SizedBox.expand(
                                child: _filled(e, items, selected)))))),
          ),
        ),
      ),
    ),
  );
}

typedef FlowLayout = ({
  List<(TextPainter, Offset)> words,
  int placed,
  double height,
  bool overflow
});

// يرص الكلمات على الأعمدة سطراً سطراً ويتجنب الصور
class FlowPainter extends CustomPainter {
  FlowPainter({
    required this.text,
    required this.style,
    required this.align,
    required this.lineHeight,
    required this.obstacles,
    required this.showOverflow,
    this.stretch = 1,
    this.ltr = false,
    this.columns = 1,
    this.gap = 12,
    this.rule = false,
    this.wordSpace = 1,
    this.paragraphGap = 0,
    this.centerLast = false,
  });

  final double wordSpace, paragraphGap;
  // السطر الأخير من الفقرة في وسط الشكل بدل طرفه
  final bool centerLast;

  final String text;
  final TextStyle style;
  final String align;
  final double lineHeight;
  final List<Rect> obstacles;
  final bool showOverflow;
  final double stretch;
  final bool ltr;
  final int columns;
  final double gap;
  final bool rule;

  // الكلمات اللاتينية المتتالية تبقى معاً
  List<String> _tokens(String paragraph) {
    final latin = RegExp('[A-Za-z]');
    final result = <String>[];
    for (final word in paragraph.split(' ')) {
      if (word.isEmpty) continue;
      // في النص اللاتيني كل كلمة وحدها حتى يلتف السطر
      if (!ltr &&
          result.isNotEmpty &&
          latin.hasMatch(word) &&
          latin.hasMatch(result.last)) {
        result.last = '${result.last} $word';
      } else {
        result.add(word);
      }
    }
    return result;
  }

  // مواضع الكلمات، وعدد ما اتسع منها، والارتفاع المستخدم
  FlowLayout layout(Size box) {
    final width = box.width / stretch;
    final blocked = [
      for (final o in obstacles)
        Rect.fromLTRB(o.left / stretch, o.top, o.right / stretch, o.bottom),
    ];
    final count = max(1, columns);
    final columnWidth = max(1.0, (width - gap * (count - 1)) / count);
    final fontSize = style.fontSize!;
    final space = fontSize * 0.27 * wordSpace;
    final result = <(TextPainter, Offset)>[];
    var column = 0;
    var y = 0.0;
    var tallest = 0.0;
    var placed = 0;

    double columnLeft() => ltr
        ? column * (columnWidth + gap)
        : width - columnWidth - column * (columnWidth + gap);
    FlowLayout done(bool overflow) => (
              words: result,
              placed: placed,
              height: max(tallest, y),
              overflow: overflow
            );

    var first = true;
    for (final paragraph in text.split('\n')) {
      if (!first && y > 0) y += paragraphGap;
      first = false;
      final tokens = _tokens(paragraph);
      final words = [
        for (final t in tokens)
          TextPainter(
            text: TextSpan(text: t, style: style),
            textDirection: ltr ? TextDirection.ltr : TextDirection.rtl,
          )..layout(),
      ];
      if (words.isEmpty) {
        y += lineHeight;
        continue;
      }
      var i = 0;
      while (i < words.length) {
        // امتلأ العمود: ننتقل للذي يليه
        if (y + lineHeight > box.height + 2) {
          tallest = max(tallest, y);
          column++;
          y = 0;
          if (column >= count || lineHeight > box.height + 2) {
            return done(true);
          }
        }
        final left = columnLeft();
        final local = [for (final o in blocked) o.shift(Offset(-left, 0))];
        for (final s in lineSegments(local, y, lineHeight, columnWidth)) {
          final room = s.$2 - s.$1;
          if (room < fontSize * 2 && room < columnWidth) continue;
          final first = i;
          var used = 0.0;
          while (i < words.length) {
            final next = used + (i == first ? 0 : space) + words[i].width;
            if (next > room) break;
            used = next;
            i++;
          }
          // كلمة أطول من العمود تأخذ سطراً وحدها
          if (i == first && room >= columnWidth - 1) {
            used = words[i].width;
            i++;
          }
          final taken = i - first;
          if (taken == 0) continue;

          var between = space;
          final justified = align == 'justify' && i < words.length;
          if (justified) {
            // المسافة لا تتجاوز حداً، والباقي تملؤه الكشيدة
            final widest = space * 2.4;
            var missing = room - used - (widest - space) * (taken - 1);
            if (!ltr && missing > 0) {
              final unit = (TextPainter(
                      text: TextSpan(text: tatweel, style: style),
                      textDirection: TextDirection.rtl)
                    ..layout())
                  .width;
              final open = [
                for (var k = first; k < i; k++)
                  if (kashidaSpot(tokens[k]) >= 0) k,
              ];
              final added = <int, int>{};
              var turn = 0;
              while (open.isNotEmpty &&
                  unit > 0 &&
                  missing >= unit &&
                  turn < open.length * 6) {
                final k = open[turn++ % open.length];
                added[k] = (added[k] ?? 0) + 1;
                missing -= unit;
              }
              for (final m in added.entries) {
                final longer = TextPainter(
                  text: TextSpan(
                      text: stretchWord(tokens[m.key], m.value),
                      style: style),
                  textDirection: TextDirection.rtl,
                )..layout();
                // لا يتجاوز السطر مساحته
                final grown = used + longer.width - words[m.key].width;
                if (grown > room) continue;
                used = grown;
                words[m.key] = longer;
              }
            }
            if (taken > 1) {
              between = min(
                  space + (room - used) / (taken - 1), space * 3.5);
            }
          }
          final length = justified && taken > 1
              ? used + (between - space) * (taken - 1)
              : used;
          final start = align == 'center' ||
                  (centerLast && align == 'justify' && i >= words.length)
              ? s.$1 + (room - used) / 2
              : align == 'left'
                  ? s.$1
                  : align == 'right'
                      ? s.$2 - used
                      : ltr
                          ? s.$1
                          : s.$2 - length;
          var x = ltr ? start : start + length;
          for (var k = first; k < i; k++) {
            if (!ltr) x -= words[k].width;
            result.add((words[k], Offset(left + x, y)));
            x += ltr ? words[k].width + between : -between;
            placed += tokens[k].split(' ').length;
          }
          if (i >= words.length) break;
        }
        y += lineHeight;
      }
    }
    return done(false);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final flow = layout(size);
    // تمديد الحروف أفقياً دون تغيير الارتفاع
    canvas.save();
    canvas.scale(stretch, 1);
    for (final (word, offset) in flow.words) {
      word.paint(canvas, offset);
    }
    canvas.restore();
    if (rule && columns > 1) {
      final columnWidth = (size.width - gap * stretch * (columns - 1)) / columns;
      final line = Paint()
        ..color = style.color ?? Colors.black
        ..strokeWidth = 0.6;
      for (var i = 1; i < columns; i++) {
        final x = i * (columnWidth + gap * stretch) - gap * stretch / 2;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
      }
    }
    if (flow.overflow && showOverflow) {
      canvas.drawCircle(
          Offset(8, size.height - 8), 6, Paint()..color = Colors.red);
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
  GuidePainter(this.grid, this.columns, {this.margin = 0, this.safe = 0});
  final double margin, safe; // صفر يعني بلا دليل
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
    if (margin > 0) {
      paint.color = const Color(0x990F52D9);
      canvas.drawRect((Offset.zero & size).deflate(margin), paint);
    }
    if (safe > 0) {
      paint.color = const Color(0x9913803A);
      canvas.drawRect((Offset.zero & size).deflate(margin + safe), paint);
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
      old.grid != grid ||
      old.columns != columns ||
      old.margin != margin ||
      old.safe != safe;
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
