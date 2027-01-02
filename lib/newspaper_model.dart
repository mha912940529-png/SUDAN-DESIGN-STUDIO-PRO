import 'dart:convert';
import 'dart:math';
import 'dart:ui';

typedef Json = Map<String, dynamic>;

// المقاسات بالمليمتر
const paperSizes = <String, (double, double)>{
  'A4': (210, 297),
  'A3': (297, 420),
  'Tabloid': (279, 432),
  'Letter': (216, 279),
  'Legal': (216, 356),
  'A5': (148, 210),
  'A6': (105, 148),
};

const ptPerMm = 72 / 25.4;
const pageMargin = 24.0;

Json blankDoc() => <String, dynamic>{
      'size': 'A4',
      'w': 210 * ptPerMm,
      'h': 297 * ptPerMm,
      'bg': 0xFFFFFFFF,
      'pages': <dynamic>[<dynamic>[]],
    };

double num_(Json e, String k, [double fallback = 0]) =>
    ((e[k] ?? fallback) as num).toDouble();

Json box(String type, double x, double y, double w, double h,
        [Json extra = const {}]) =>
    <String, dynamic>{
      'type': type,
      'x': x,
      'y': y,
      'w': w,
      'h': h,
      'color': 0xFF000000,
      ...extra,
    };

Json textBox(double x, double y, double w, double h, String text,
        {double size = 14,
        String font = 'Amiri',
        bool bold = false,
        String align = 'justify',
        int color = 0xFF000000}) =>
    box('text', x, y, w, h, {
      'text': text,
      'font': font,
      'size': size,
      'spacing': 1.5,
      'bold': bold,
      'italic': false,
      'underline': false,
      'strike': false,
      'align': align,
      'wrap': true,
      'bg': 0,
      'color': color,
    });

Json shapeBox(String shape, double x, double y, double w, double h, int color,
        {bool filled = true, double thickness = 2}) =>
    box('shape', x, y, w, h, {
      'shape': shape,
      'color': color,
      'filled': filled,
      'thickness': thickness,
    });

// يوزع الكلمات على عدد من الأعمدة دون فقدان
List<String> splitColumns(String text, int count) {
  final words =
      text.trim().split(' ').where((w) => w.isNotEmpty).toList();
  final each = (words.length / count).ceil();
  return [
    for (var i = 0; i < count; i++)
      words.skip(i * each).take(each).join(' '),
  ];
}

// المسافات المتاحة في سطر بعد استبعاد الصور، من اليمين لليسار
List<(double, double)> lineSegments(
    List<Rect> obstacles, double top, double lineHeight, double width) {
  var segments = <(double, double)>[(0, width)];
  for (final o in obstacles) {
    if (o.top >= top + lineHeight || o.bottom <= top) continue;
    segments = [
      for (final s in segments) ...[
        if (o.left > s.$1) (s.$1, min(s.$2, o.left)),
        if (o.right < s.$2) (max(s.$1, o.right), s.$2),
      ],
    ];
  }
  segments.sort((a, b) => b.$2.compareTo(a.$2));
  return segments;
}

// sx و sy: اتجاه المقبض (-1 أو 0 أو 1)، و delta بإحداثيات العنصر نفسه
void resizeElement(Json e, int sx, int sy, Offset delta,
    {bool scaleText = false}) {
  final w0 = num_(e, 'w');
  final h0 = num_(e, 'h');
  var w = max(20.0, w0 + sx * delta.dx);
  var h = max(12.0, h0 + sy * delta.dy);
  if (scaleText) {
    final old = num_(e, 'size', 14);
    final size = (old * w / w0).clamp(4.0, 300.0).toDouble();
    e['size'] = size;
    w = w0 * size / old;
    h = h0 * size / old;
  }
  final angle = num_(e, 'angle') * pi / 180;
  final dx = sx * (w - w0) / 2;
  final dy = sy * (h - h0) / 2;
  final cx = num_(e, 'x') + w0 / 2 + dx * cos(angle) - dy * sin(angle);
  final cy = num_(e, 'y') + h0 / 2 + dx * sin(angle) + dy * cos(angle);
  e['x'] = cx - w / 2;
  e['y'] = cy - h / 2;
  e['w'] = w;
  e['h'] = h;
}

// ───── التحجيم الحر ─────

const minSide = 10.0;

// العناصر التي يُرسم محتواها بنسبته الأصلية ثم يمتد مع المربع، فلا يُقص
const _stretchable = {'image', 'scene', 'quote', 'clipping', 'collage'};

// يحفظ المقاس الأصلي مرة واحدة قبل أول تغيير
void beginTransform(Json e) {
  e['orig'] ??= [
    num_(e, 'w'),
    num_(e, 'h'),
    if (e['type'] == 'text') num_(e, 'size', 14),
  ];
  if (_stretchable.contains(e['type'])) {
    e['base'] ??= [num_(e, 'w'), num_(e, 'h')];
  }
}

// سحب مقبض: start حالة العنصر عند بدء السحب، و delta المسافة الكلية بإحداثياته.
// الجانب يغير بعداً واحداً، والزاوية بعدين، وقفل التناسب يبقي النسبة.
void transformElement(Json e, Json start, int sx, int sy, Offset delta) {
  final w0 = num_(start, 'w'), h0 = num_(start, 'h');
  var w = max(minSide, w0 + sx * delta.dx);
  var h = max(minSide, h0 + sy * delta.dy);
  if (e['lockRatio'] == true) {
    var k = sx == 0
        ? h / h0
        : sy == 0
            ? w / w0
            : (w / w0 - 1).abs() >= (h / h0 - 1).abs()
                ? w / w0
                : h / h0;
    k = max(k, minSide / min(w0, h0));
    if (e['type'] == 'text') {
      final size0 = num_(start, 'size', 14);
      final size = (size0 * k).clamp(4.0, 300.0).toDouble();
      e['size'] = size;
      k = size / size0;
    }
    w = w0 * k;
    h = h0 * k;
  }
  // الطرف المقابل يبقى مكانه حتى مع التدوير
  final a = num_(start, 'angle') * pi / 180;
  final dx = sx * (w - w0) / 2;
  final dy = sy * (h - h0) / 2;
  final cx = num_(start, 'x') + w0 / 2 + dx * cos(a) - dy * sin(a);
  final cy = num_(start, 'y') + h0 / 2 + dx * sin(a) + dy * cos(a);
  e['x'] = cx - w / 2;
  e['y'] = cy - h / 2;
  e['w'] = w;
  e['h'] = h;
}

// إدخال العرض أو الارتفاع رقمياً، ومع القفل يتبعه الآخر
void setSide(Json e, {double? width, double? height}) {
  beginTransform(e);
  final w0 = num_(e, 'w'), h0 = num_(e, 'h');
  var w = (width ?? w0).clamp(minSide, 3000.0).toDouble();
  var h = (height ?? h0).clamp(minSide, 3000.0).toDouble();
  if (e['lockRatio'] == true) {
    final k = width != null ? w / w0 : h / h0;
    w = w0 * k;
    h = h0 * k;
    if (e['type'] == 'text') {
      e['size'] = (num_(e, 'size', 14) * k).clamp(4.0, 300.0).toDouble();
    }
  }
  e['w'] = w;
  e['h'] = h;
}

// يرجع المقاس الأصلي ويبقي مركز العنصر، ويرجع false إن لم يتغير أصلاً
bool resetSize(Json e) {
  final orig = (e['orig'] as List?)?.cast<num>();
  if (orig == null) return false;
  final w = orig[0].toDouble(), h = orig[1].toDouble();
  e['x'] = num_(e, 'x') + (num_(e, 'w') - w) / 2;
  e['y'] = num_(e, 'y') + (num_(e, 'h') - h) / 2;
  e['w'] = w;
  e['h'] = h;
  if (orig.length > 2) e['size'] = orig[2].toDouble();
  forgetSize(e);
  return true;
}

// محتوى جديد (قص أو استبدال): مقاسه الأصلي يبدأ من جديد
Json forgetSize(Json e) => e
  ..remove('orig')
  ..remove('base');

final _wordPattern = RegExp('[^ \n]+');

int countWords(String text) => _wordPattern.allMatches(text).length;

// يقسم النص بعد عدد من الكلمات مع الحفاظ على الفقرات
(String, String) splitAfter(String text, int words) {
  final all = _wordPattern.allMatches(text).toList();
  if (words <= 0) return ('', text);
  if (words >= all.length) return (text, '');
  return (
    text.substring(0, all[words - 1].end),
    text.substring(all[words].start),
  );
}

// النسخ لا تدخل في سلسلة النص الأصلية
void _dropChain(Json e) => e
  ..remove('chain')
  ..remove('chainIndex')
  ..remove('chainSep');

class NewsDoc {
  NewsDoc([Json? data]) : data = data ?? blankDoc();

  Json data;
  int page = 0;
  final _undo = <String>[];
  final _redo = <String>[];

  double get w => num_(data, 'w');
  double get h => num_(data, 'h');
  double get contentWidth => w - pageMargin * 2;
  int get background => (data['bg'] ?? 0xFFFFFFFF) as int;
  List<int>? get backgroundBlend => (data['bgGradient'] as List?)?.cast<int>();
  List<dynamic> get pages => data['pages'] as List<dynamic>;
  List<dynamic> get items => pages[page] as List<dynamic>;
  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  String encode() => jsonEncode(data);

  void checkpoint() {
    _undo.add(encode());
    if (_undo.length > 50) _undo.removeAt(0);
    _redo.clear();
  }

  void _travel(List<String> from, List<String> to) {
    if (from.isEmpty) return;
    to.add(encode());
    data = jsonDecode(from.removeLast()) as Json;
    page = min(page, pages.length - 1);
  }

  void undo() => _travel(_undo, _redo);
  void redo() => _travel(_redo, _undo);

  void load(String source) {
    checkpoint();
    data = jsonDecode(source) as Json;
    page = 0;
  }

  void addAll(List<Json> elements) {
    checkpoint();
    items.addAll(elements);
  }

  void remove(Json e) {
    checkpoint();
    items.remove(e);
  }

  Json duplicate(Json e) {
    final copy = jsonDecode(jsonEncode(e)) as Json;
    copy['x'] = num_(e, 'x') + 14;
    copy['y'] = num_(e, 'y') + 14;
    copy['locked'] = false;
    copy.remove('masthead'); // النسخة لا تُستبدل عند تحديث الترويسة
    copy.remove('group');
    _dropChain(copy);
    addAll([copy]);
    return copy;
  }

  // ينسخ عدة عناصر معاً ويحافظ على تجمعها في مجموعة جديدة
  List<Json> copies(List<Json> list) {
    final suffix = DateTime.now().microsecondsSinceEpoch;
    final out = <Json>[];
    for (final e in list) {
      final copy = jsonDecode(jsonEncode(e)) as Json
        ..['x'] = num_(e, 'x') + 14
        ..['y'] = num_(e, 'y') + 14
        ..['locked'] = false
        ..remove('masthead');
      _dropChain(copy);
      if (copy['group'] != null) copy['group'] = '${copy['group']}-$suffix';
      out.add(copy);
    }
    items.addAll(out);
    return out;
  }

  void order(Json e, int to) {
    final from = items.indexOf(e);
    final target = to.clamp(0, items.length - 1).toInt();
    if (from < 0 || from == target) return;
    checkpoint();
    items.insert(target, items.removeAt(from));
  }

  // يكمل النص الزائد في صفحات جديدة، ويرجع عدد الصفحات المضافة
  int pour(Json e, int Function(Json, List<dynamic>) placedWords) {
    var current = e;
    var placed = placedWords(current, items);
    if (placed <= 0 || placed >= countWords(current['text'] as String)) {
      return 0;
    }
    checkpoint();
    var added = 0;
    while (added < 30 &&
        placed > 0 &&
        placed < countWords(current['text'] as String)) {
      final (head, tail) = splitAfter(current['text'] as String, placed);
      final next = jsonDecode(jsonEncode(current)) as Json
        ..['text'] = tail
        ..['x'] = pageMargin
        ..['y'] = pageMargin
        ..['w'] = contentWidth
        ..['h'] = h - pageMargin * 2
        ..['angle'] = 0
        ..['locked'] = false;
      _dropChain(next);
      current['text'] = head;
      added++;
      final sheet = <dynamic>[next];
      pages.insert(page + added, sheet);
      current = next;
      placed = placedWords(current, sheet);
    }
    return added;
  }

  void addPage() {
    checkpoint();
    pages.insert(page + 1, <dynamic>[]);
    page++;
  }

  void duplicatePage() {
    checkpoint();
    final copy = jsonDecode(jsonEncode(items)) as List<dynamic>;
    copy.cast<Json>().forEach(_dropChain);
    pages.insert(page + 1, copy);
    page++;
  }

  void removePage() {
    if (pages.length == 1) return;
    checkpoint();
    pages.removeAt(page);
    page = min(page, pages.length - 1);
  }

  void movePage(int from, int to) {
    if (from == to) return;
    checkpoint();
    final active = items;
    pages.insert(to, pages.removeAt(from));
    page = pages.indexWhere((p) => identical(p, active));
  }

  void setSize(String name, double widthMm, double heightMm) {
    checkpoint();
    data['size'] = name;
    data['w'] = widthMm * ptPerMm;
    data['h'] = heightMm * ptPerMm;
  }
}
