import 'dart:math';

import 'newspaper_model.dart';
import 'quote_marks.dart';

// صفحات صحف سودانية وعربية وأجنبية بتوزيع صحفي حقيقي.
// أسماء الصحف والأخبار فيها من خيال التطبيق، ويستبدلها المستخدم.

enum PressLayout { broadsheet, tabloid, feature, festival }

class PressPage {
  const PressPage({
    required this.name,
    required this.region,
    required this.category,
    required this.layout,
    required this.paper,
    required this.date,
    required this.color,
    required this.scene,
    required this.headline,
    required this.deck,
    required this.caption,
    required this.body,
    required this.side,
    required this.quote,
    required this.second,
    this.sideTitle = 'باختصار',
    this.scene2 = 'city',
    this.paperColor = 0xFFFFFFFF,
    this.ltr = false,
  });

  final String name, region, category, paper, date, scene, scene2;
  final String headline, deck, caption, quote, second, sideTitle;
  final List<String> body; // فقرات الخبر
  final List<(String, String)> side; // أخبار قصيرة: عنوان ونص
  final PressLayout layout;
  final int color, paperColor;
  final bool ltr;
}

const _m = pageMargin;
const _ink = 0xFF151515;
const _white = 0xFFFFFFFF;

// يبني عناصر الصفحة، ويعكس المواضع للغات التي تكتب من اليسار
class _Builder {
  _Builder(this.page) {
    doc.data['bg'] = page.paperColor;
  }

  final PressPage page;
  final doc = NewsDoc();
  final out = <Json>[];

  double get w => doc.contentWidth;
  double get h => doc.h;
  String get serif => 'Amiri';
  String get sans => page.ltr ? 'Rubik' : 'Cairo';

  // x تقاس من يسار المحتوى في التصميم العربي
  double _x(double x, double width) =>
      _m + (page.ltr ? w - x - width : x);

  String _align(String align) {
    if (!page.ltr) return align;
    return switch (align) { 'right' => 'left', 'left' => 'right', _ => align };
  }

  Json _add(Json e) {
    out.add(e);
    return e;
  }

  // عنوان في سطر واحد: يصغر حتى يتسع له العرض
  Json line(double x, double y, double width, String text, double size,
      {int color = _ink,
      String? font,
      bool bold = true,
      String align = 'right'}) {
    final per = page.ltr ? 0.56 : 0.52;
    final fitted = min(size, (width - 4) / max(1, text.length * per));
    return _add(textBox(_x(x, width), y, width, size * 1.8, text,
        size: fitted,
        font: font ?? sans,
        bold: bold,
        align: _align(align),
        color: color))
      ..['wrap'] = false
      ..['dir'] = page.ltr ? 'ltr' : 'rtl';
  }

  Json para(double x, double y, double width, double height, String text,
      {double size = 10,
      int columns = 1,
      bool bold = false,
      int color = _ink,
      String align = 'justify'}) {
    final e = _add(textBox(_x(x, width), y, width, height, text,
        size: size,
        font: serif,
        bold: bold,
        align: _align(align),
        color: color))
      ..['dir'] = page.ltr ? 'ltr' : 'rtl'
      ..['spacing'] = 1.4;
    if (columns > 1) {
      e['columns'] = columns;
      e['rule'] = true;
    }
    return e;
  }

  // فقرات تكفي لملء المساحة
  String text(int from) => [
        for (var i = 0; i < 12; i++) page.body[(from + i) % page.body.length],
      ].join('\n');

  void fill(double x, double y, double width, double height, int color,
          {String shape = 'rect', bool filled = true, double thickness = 1}) =>
      _add(shapeBox(shape, _x(x, width), y, width, height, color,
          filled: filled, thickness: thickness));

  void rule(double y, {int color = _ink, double thickness = 1}) =>
      fill(0, y, w, 6, color, shape: 'line', thickness: thickness);

  void photo(double x, double y, double width, double height, String scene,
          [int seed = 0]) =>
      _add(box('scene', _x(x, width), y, width, height,
          {'scene': scene, 'seed': seed}));

  void quoteMark(double x, double y, double size, int design) {
    final e = quoteElement(
        quoteDesigns[design], page.color, _x(x, size), y, size);
    if (page.ltr) e['quoteMode'] = 'open';
    _add(e);
  }

  // الترويسة: اسم الصحيفة وشريط التاريخ
  double masthead({bool block = false}) {
    if (block) {
      fill(0, _m, w, 66, page.color);
      line(8, _m + 4, w - 16, page.paper, 36,
          color: _white, font: serif, align: 'center');
    } else {
      line(0, _m - 4, w, page.paper, 40,
          color: page.color, font: serif, align: 'center');
    }
    const top = _m + 70;
    rule(top, color: page.color, thickness: 2);
    line(0, top + 6, w, page.date, 9, bold: false, align: 'center');
    rule(top + 24, thickness: 0.7);
    return top + 34;
  }

  double headlines(double y, {double size = 30}) {
    line(0, y, w, page.headline, size, align: 'center');
    line(0, y + size * 1.7, w, page.deck, 13,
        color: page.color, align: 'center');
    return y + size * 1.7 + 28;
  }

  void caption(double x, double y, double width) =>
      line(x, y, width, page.caption, 8.5,
          color: 0xFF555555, bold: false);

  // عمود الأخبار القصيرة داخل صندوق ملون
  void sidebar(double x, double y, double width, double height) {
    fill(x, y, width, height, 0xFFEFF2F6);
    fill(x, y, width, 22, page.color);
    line(x + 6, y + 1, width - 12, page.sideTitle, 11,
        color: _white, align: 'center');
    final step = (height - 28) / page.side.length;
    for (var i = 0; i < page.side.length; i++) {
      final top = y + 28 + i * step;
      final (title, body) = page.side[i];
      line(x + 6, top, width - 12, title, 11, color: page.color);
      para(x + 8, top + 22, width - 16, step - 28, body, size: 9.5);
    }
  }

  void broadsheet() {
    var y = masthead();
    y = headlines(y);
    const side = 162.0;
    final main = w - side - 12;
    final left = side + 12;
    photo(left, y, main, 214, page.scene);
    caption(left, y + 217, main);
    sidebar(0, y, side, 232 + 160);
    para(left, y + 238, main, 154, text(0), columns: 2);
    final bottom = y + 402;
    rule(bottom, color: page.color, thickness: 2);
    photo(w - 150, bottom + 14, 150, h - bottom - 14 - _m, page.scene2, 1);
    line(0, bottom + 10, w - 162, page.second, 18);
    para(0, bottom + 46, w - 162, h - bottom - 46 - _m, text(2), columns: 3);
  }

  void tabloid() {
    var y = masthead(block: true);
    y = headlines(y, size: 38);
    photo(0, y, w, 252, page.scene);
    fill(0, y + 226, w, 26, page.color);
    line(8, y + 227, w - 16, page.caption, 11, color: _white, align: 'center');
    final top = y + 264;
    const side = 172.0;
    sidebar(0, top, side, h - top - _m);
    line(side + 12, top, w - side - 12, page.second, 18, color: page.color);
    para(side + 12, top + 36, w - side - 12, h - top - 36 - _m, text(1),
        columns: 2);
  }

  void feature() {
    var y = masthead();
    y = headlines(y, size: 27);
    const picture = 232.0;
    final rest = w - picture - 12;
    photo(w - picture, y, picture, 268, page.scene, 2);
    caption(w - picture, y + 271, picture);
    para(0, y, rest, 292, text(0), size: 10.5, columns: 2);
    final q = y + 300;
    fill(0, q, w, 62, 0xFFF6F1E7);
    quoteMark(w - 54, q + 6, 46, 0);
    line(60, q + 16, w - 120, page.quote, 18,
        color: page.color, font: serif, align: 'center');
    final low = q + 74;
    line(0, low, w - 174, page.second, 17, color: page.color);
    para(0, low + 34, w - 174, h - low - 34 - _m, text(1), columns: 2);
    sidebar(w - 162, low, 162, h - low - _m);
  }

  void festival() {
    const flags = [0xFFC0392B, 0xFFF1C40F, 0xFF1E8449, 0xFF2471A3];
    for (var i = 0; i < 18; i++) {
      fill(i * w / 18, 6, w / 18 - 4, 16, flags[i % 4], shape: 'triangle');
    }
    var y = masthead(block: true);
    y = headlines(y, size: 30);
    photo(0, y, w, 214, page.scene);
    caption(0, y + 217, w);
    final row = y + 238;
    final half = (w - 12) / 2;
    photo(w - half, row, half, 118, page.scene2, 1);
    photo(0, row, half, 118, 'graduation');
    final low = row + 130;
    const side = 178.0;
    sidebar(0, low, side, h - low - _m);
    line(side + 12, low, w - side - 12, page.second, 16, color: page.color);
    para(side + 12, low + 32, w - side - 12, h - low - 32 - _m, text(0),
        columns: 2);
  }

  NewsDoc build() {
    switch (page.layout) {
      case PressLayout.broadsheet:
        broadsheet();
      case PressLayout.tabloid:
        tabloid();
      case PressLayout.feature:
        feature();
      case PressLayout.festival:
        festival();
    }
    doc.addAll(out);
    return doc;
  }
}

NewsDoc buildPressPage(PressPage page) => _Builder(page).build();
