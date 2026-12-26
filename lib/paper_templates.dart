import 'package:flutter/material.dart';

import 'color_sheet.dart';
import 'newspaper_model.dart';
import 'newspaper_painters.dart';
import 'press_content.dart';
import 'press_templates.dart';
import 'settings/theme.dart';

// قوالب صفحات جاهزة تفتح في محرر الصحف، والنصوص فيها مؤقتة للاستبدال
class PaperTemplate {
  PaperTemplate(this.name, this.category, this._create,
      {this.region = 'عامة'});
  final String name, category, region;
  final NewsDoc Function() _create;

  late final NewsDoc preview = _create();
  String create() => _create().encode();
}

const _m = pageMargin;
const _red = 0xFFC0392B;
const _black = 0xFF000000;
const _white = 0xFFFFFFFF;

String _body(int times) =>
    List.filled(times, 'اكتب نص الخبر هنا بدلاً من هذا النص المؤقت.').join(' ');

Json _title(double x, double y, double w, String text, double size,
        {int color = _black, String font = 'Cairo', String align = 'center'}) =>
    textBox(x, y, w, size * 1.8, text,
        size: size, font: font, bold: true, align: align, color: color);

Json _columns(double x, double y, double w, double h, int count) =>
    textBox(x, y, w, h, _body(90), size: 11)
      ..['columns'] = count
      ..['rule'] = true;

// رسمة توضيحية مكان الصورة، تُستبدل من: الصور ثم «استبدال الصورة»
List<Json> _photo(double x, double y, double w, double h,
        [String scene = 'city', int seed = 0]) =>
    [
      box('scene', x, y, w, h, {'scene': scene, 'seed': seed}),
    ];

List<Json> _bar(double y, double w, String text, int color) => [
      shapeBox('rect', _m, y, w, 30, color),
      _title(_m, y + 2, w, text, 15, color: _white),
    ];

NewsDoc _front() {
  final doc = NewsDoc();
  final w = doc.contentWidth;
  doc.addAll([
    _title(_m, _m, w, 'اسم الصحيفة', 44, color: _red, font: 'Aref Ruqaa'),
    ..._bar(108, w, 'اليوم والتاريخ  •  العدد (1)', 0xFF007A3D),
    _title(_m, 146, w, 'المانشيت الرئيسي للعدد', 32),
    ..._photo(_m, 212, w, 230, 'parliament'),
    _columns(_m, 454, w, doc.h - 454 - _m, 3),
  ]);
  return doc;
}

NewsDoc _inner() {
  final doc = NewsDoc();
  final w = doc.contentWidth;
  doc.addAll([
    ..._bar(_m, w, 'الأخبار المحلية', _black),
    _title(_m, 62, w, 'عنوان الموضوع الرئيسي', 26),
    _columns(_m, 116, w, doc.h - 116 - _m, 4),
  ]);
  return doc;
}

NewsDoc _court() {
  final doc = NewsDoc();
  final w = doc.contentWidth;
  final width = (w - 16) / 3;
  final height = (doc.h - 70 - _m - 16) / 3;
  doc.addAll([
    ..._bar(_m, w, 'إعلانات المحاكم', _black),
    for (var row = 0; row < 3; row++)
      for (var col = 0; col < 3; col++) ...[
        shapeBox('rect', _m + col * (width + 8), 70 + row * (height + 8),
            width, height, _black,
            filled: false, thickness: 1),
        textBox(
            _m + col * (width + 8) + 6,
            70 + row * (height + 8) + 6,
            width - 12,
            height - 12,
            'السلطة القضائية\nمحكمة:\nالنمرة:\nإعلان بالنشر\n'
                'إلى المدعى عليه:\nالتاريخ:\nالقاضي:',
            size: 11,
            bold: true,
            align: 'right'),
      ],
  ]);
  return doc;
}

NewsDoc _sports() {
  final doc = NewsDoc();
  final w = doc.contentWidth;
  doc.addAll([
    ..._bar(_m, w, 'الرياضة', 0xFF007A3D),
    _title(_m, 64, w, 'فوز مثير في المباراة', 34, color: 0xFF007A3D),
    ..._photo(_m, 134, w, 300, 'football'),
    _title(_m, 444, w, 'تفاصيل اللقاء ونجوم المباراة', 18),
    _columns(_m, 482, w, doc.h - 482 - _m, 2),
  ]);
  return doc;
}

NewsDoc _condolence() {
  final doc = NewsDoc();
  final w = doc.contentWidth;
  doc.addAll([
    box('frame', _m, _m, w, doc.h - _m * 2,
        {'frame': 'mourning', 'thickness': 8.0}),
    _title(_m + 20, 90, w - 40, 'إنا لله وإنا إليه راجعون', 28,
        font: 'Amiri'),
    _title(_m + 20, 200, w - 40, 'نعي أليم', 46, font: 'Aref Ruqaa'),
    textBox(_m + 50, 310, w - 100, 300,
        'ينعى (اسم الجهة) ببالغ الحزن والأسى المغفور له بإذن الله\n'
            '(اسم المتوفى)\n'
            'سائلين الله أن يتغمده بواسع رحمته، وأن يلهم أهله الصبر والسلوان.',
        size: 18, align: 'center'),
  ]);
  return doc;
}

NewsDoc _magazine() {
  final doc = NewsDoc();
  final w = doc.contentWidth;
  doc.data['bg'] = 0xFF14213D;
  doc.addAll([
    _title(_m, 34, w, 'المجلة', 72, color: 0xFFFCA311, font: 'Lalezar'),
    ..._photo(_m + 40, 180, w - 80, 400, 'portrait', 1),
    _title(_m, 610, w, 'موضوع الغلاف الرئيسي', 30, color: _white),
    shapeBox('line', _m + 100, 674, w - 200, 14, 0xFFFCA311, thickness: 3),
    _title(_m, 702, w, 'حوار خاص  •  تحقيقات  •  منوعات', 16,
        color: 0xFFE5E5E5),
  ]);
  return doc;
}

Json _text(double x, double y, double w, double h, String text,
        {double size = 12,
        bool bold = false,
        int color = _black,
        String align = 'right'}) =>
    textBox(x, y, w, h, text,
        size: size, bold: bold, color: color, align: align);

// خبر قصير: شريط تصنيف ثم عنوان ثم نص
List<Json> _story(
        double x, double y, double w, double h, String label, int color) =>
    [
      shapeBox('rect', x, y, w, 22, color),
      _title(x, y, w, label, 11, color: _white),
      _title(x, y + 26, w, 'عنوان الخبر', 15),
      textBox(x, y + 56, w, h - 56, _body(20), size: 10),
    ];

NewsDoc _page(List<Json> Function(double w, double h) build) {
  final doc = NewsDoc();
  doc.addAll(build(doc.contentWidth, doc.h));
  return doc;
}

NewsDoc _politics() => _page((w, h) {
      final half = (w - 12) / 2;
      return [
        ..._bar(_m, w, 'الشؤون السياسية', 0xFF0B2A6F),
        _title(_m, 62, w, 'العنوان السياسي الرئيسي', 28),
        ..._photo(_m, 122, half, 260, 'conference'),
        _columns(_m + half + 12, 122, half, 260, 1),
        shapeBox('line', _m, 392, w, 12, _red, thickness: 2),
        ..._story(_m, 414, half, h - 414 - _m, 'تصريحات', _red),
        ..._story(_m + half + 12, 414, half, h - 414 - _m, 'متابعات', _red),
      ];
    });

NewsDoc _economy() => _page((w, h) {
      final cell = (w - 24) / 4;
      const names = ['الدولار', 'الذهب', 'النفط', 'القمح'];
      return [
        ..._bar(_m, w, 'الاقتصاد والأعمال', 0xFF13803A),
        _title(_m, 62, w, 'أبرز أحداث السوق', 28, color: 0xFF13803A),
        for (var i = 0; i < 4; i++) ...[
          shapeBox('rect', _m + i * (cell + 8), 120, cell, 64, 0xFF13803A,
              filled: false, thickness: 1),
          _text(_m + i * (cell + 8) + 4, 126, cell - 8, 52,
              '${names[i]}\nاكتب السعر',
              size: 12, bold: true, align: 'center'),
        ],
        ..._photo(_m, 196, w, 200, 'sea'),
        _columns(_m, 408, w, h - 408 - _m, 3),
      ];
    });

NewsDoc _society() => _page((w, h) => [
      ..._bar(_m, w, 'المجتمع', 0xFF6A1FD0),
      ..._photo(_m, 70, 180, 180, 'market'),
      _title(_m + 195, 100, w - 195, 'قصة من المجتمع', 30, color: 0xFF6A1FD0),
      _text(_m + 195, 164, w - 195, 80, 'اكتب مقدمة قصيرة للقصة هنا.',
          size: 14, bold: true),
      _columns(_m, 264, w, 390, 2),
      shapeBox('rect', _m, 668, w, h - 668 - _m, 0xFF6A1FD0,
          filled: false, thickness: 2),
      _title(_m + 10, 680, w - 20, 'مناسبات وتهانٍ', 18, color: 0xFF6A1FD0),
      _text(_m + 14, 718, w - 28, h - 728 - _m, 'اكتب التهنئة أو المناسبة هنا.',
          align: 'center'),
    ]);

NewsDoc _culture() => _page((w, h) {
      const brown = 0xFF7B4B1E;
      return [
        _title(_m, _m, w, 'الثقافة والأدب', 30, color: brown, font: 'Amiri'),
        shapeBox('double_line', _m, 84, w, 12, brown),
        ..._photo(_m, 108, 230, 340, 'books'),
        _title(_m + 242, 112, w - 242, 'قراءة في كتاب', 22, color: brown),
        _columns(_m + 242, 160, w - 242, 288, 1),
        shapeBox('rect', _m, 462, w, 76, 0xFFF3E9DC),
        _text(_m + 16, 476, w - 32, 50, '«اكتب اقتباساً مختاراً هنا»',
            size: 20, bold: true, color: brown, align: 'center'),
        _columns(_m, 552, w, h - 552 - _m, 3),
      ];
    });

NewsDoc _general() => _page((w, h) {
      final half = (w - 12) / 2;
      final row = (h - 70 - _m - 24) / 3;
      return [
        ..._bar(_m, w, 'أخبار عامة', _black),
        for (var r = 0; r < 3; r++)
          for (var c = 0; c < 2; c++)
            ..._story(_m + c * (half + 12), 70 + r * (row + 12), half, row,
                'خبر', 0xFF0B2A6F),
      ];
    });

NewsDoc _breaking() => _page((w, h) => [
      shapeBox('rect', _m, _m, w, 110, _red),
      _title(_m, _m + 2, w, 'عاجل', 58, color: _white),
      _title(_m, 150, w, 'اكتب الخبر العاجل هنا', 32),
      ..._photo(_m, 222, w, 300, 'city'),
      _text(_m, 534, w, 60, 'اكتب ملخص الخبر في سطرين.',
          size: 16, bold: true, align: 'center'),
      _columns(_m, 604, w, h - 604 - _m, 2),
    ]);

NewsDoc _headlines() => _page((w, h) {
      const sizes = [44.0, 34.0, 28.0, 24.0];
      const colors = [_red, _black, 0xFF0B2A6F, _black];
      final row = (h - _m * 2) / 4;
      return [
        for (var i = 0; i < 4; i++) ...[
          _title(_m, _m + i * row + 20, w, 'المانشيت رقم ${i + 1}', sizes[i],
              color: colors[i]),
          _text(_m, _m + i * row + 110, w, 50, 'اكتب سطراً توضيحياً للعنوان.',
              size: 14, align: 'center'),
          if (i < 3)
            shapeBox('line', _m, _m + (i + 1) * row - 8, w, 12, _black,
                thickness: 3),
        ],
      ];
    });

NewsDoc _report() => _page((w, h) => [
      shapeBox('rect', _m, _m, 110, 30, _red),
      _title(_m, _m + 2, 110, 'تحقيق', 15, color: _white),
      _title(_m, 64, w, 'عنوان التحقيق الصحفي', 32),
      ..._photo(_m, 132, w, 280, 'oldtown'),
      _text(_m, 422, w, 24, 'تحقيق: اسم الصحفي', size: 11, bold: true),
      _text(_m, 450, w, 56, 'اكتب مقدمة التحقيق التي تلخص القضية.',
          size: 15, bold: true, align: 'justify'),
      _columns(_m, 514, w, h - 514 - _m, 4),
    ]);

NewsDoc _opinion() => _page((w, h) {
      final row = (h - 70 - _m - 24) / 3;
      return [
        ..._bar(_m, w, 'الرأي', 0xFF0F7C8C),
        for (var i = 0; i < 3; i++) ...[
          ..._photo(
              _m + w - 70, 70 + i * (row + 12), 70, 70, 'portrait', i),
          _text(_m + w - 90, 144 + i * (row + 12), 90, 24, 'اسم الكاتب',
              size: 11, bold: true, align: 'center'),
          _title(_m, 70 + i * (row + 12), w - 100, 'عنوان المقال', 18),
          _columns(_m, 106 + i * (row + 12), w - 100, row - 40, 2),
          if (i < 2)
            shapeBox('line', _m, 72 + i * (row + 12) + row, w, 8, 0xFF0F7C8C,
                thickness: 1),
        ],
      ];
    });

NewsDoc _world() => _page((w, h) {
      const side = 160.0;
      final main = w - side - 12;
      return [
        ..._bar(_m, w, 'أخبار العالم', 0xFF0B2A6F),
        _title(_m + side + 12, 64, main, 'الحدث الدولي الأبرز', 24),
        ..._photo(_m + side + 12, 116, main, 240, 'nile'),
        _columns(_m + side + 12, 368, main, h - 368 - _m, 2),
        shapeBox('rect', _m, 64, side, h - 64 - _m, 0xFFEDF2FD),
        for (var i = 0; i < 5; i++) ...[
          _title(_m + 6, 74 + i * 146, side - 12, 'من العواصم', 13,
              color: 0xFF0B2A6F),
          _text(_m + 8, 100 + i * 146, side - 16, 100, _body(3),
              size: 10, align: 'justify'),
        ],
      ];
    });

NewsDoc _magazinePage() => _page((w, h) => [
      _text(_m, _m, w, 20, 'ملف العدد', bold: true, color: _red),
      _title(_m, 46, w, 'عنوان موضوع المجلة', 36, font: 'Lalezar'),
      ..._photo(_m, 120, w, 330, 'mountains'),
      _columns(_m, 462, w, 150, 2),
      shapeBox('line', _m + 80, 622, w - 160, 12, _red, thickness: 3),
      _text(_m + 40, 640, w - 80, 56, '«اكتب عبارة بارزة من الموضوع»',
          size: 20, bold: true, color: _red, align: 'center'),
      shapeBox('line', _m + 80, 700, w - 160, 12, _red, thickness: 3),
      _columns(_m, 720, w, h - 720 - _m, 2),
    ]);

NewsDoc _interview() => _page((w, h) => [
      ..._bar(_m, w, 'حوار العدد', 0xFF0F7C8C),
      _title(_m, 62, w, '«أبرز ما قاله الضيف»', 28),
      ..._photo(_m, 122, 220, 280, 'portrait', 2),
      _title(_m + 232, 126, w - 232, 'اسم الضيف', 20, color: 0xFF0F7C8C),
      _text(_m + 232, 170, w - 232, 40, 'اكتب صفة الضيف', bold: true),
      _text(_m + 232, 220, w - 232, 180, 'اكتب مقدمة الحوار.',
          size: 14, align: 'justify'),
      shapeBox('line', _m, 410, w, 10, 0xFF0F7C8C, thickness: 2),
      _text(_m, 426, w, h - 426 - _m,
          List.filled(5, 'س: اكتب السؤال\nج: اكتب الإجابة').join('\n'))
        ..['columns'] = 2
        ..['rule'] = true,
    ]);

NewsDoc _statistics() => _page((w, h) {
      const blue = 0xFF0B2A6F;
      final half = (w - 12) / 2;
      return [
        ..._bar(_m, w, 'بالأرقام', blue),
        _title(_m, 62, w, 'عنوان الإحصائية', 28, color: blue),
        for (var i = 0; i < 6; i++) ...[
          shapeBox('rect', _m + (i % 2) * (half + 12), 126 + (i ~/ 2) * 160,
              half, 148, 0xFFEDF2FD),
          _title(_m + (i % 2) * (half + 12), 142 + (i ~/ 2) * 160, half,
              'الرقم', 40, color: blue),
          _text(_m + (i % 2) * (half + 12) + 10, 224 + (i ~/ 2) * 160,
              half - 20, 40, 'اكتب ما يعنيه الرقم',
              size: 13, align: 'center'),
        ],
        _text(_m, 614, w, 24, 'المصدر: اكتب مصدر الأرقام', bold: true),
        _columns(_m, 646, w, h - 646 - _m, 3),
      ];
    });

NewsDoc _newsCards() => _page((w, h) {
      final row = (h - 70 - _m - 30) / 4;
      return [
        ..._bar(_m, w, 'بطاقات الأخبار', _red),
        for (var i = 0; i < 4; i++) ...[
          shapeBox('rect', _m, 70 + i * (row + 10), w, row, _black,
              filled: false, thickness: 1),
          ..._photo(_m + w - 168, 78 + i * (row + 10), 160, row - 16,
              const ['parliament', 'football', 'market', 'school'][i]),
          _title(_m + 8, 78 + i * (row + 10), w - 184, 'عنوان الخبر', 18),
          _text(_m + 12, 114 + i * (row + 10), w - 192, row - 52,
              'اكتب ملخص الخبر هنا.', align: 'justify'),
        ],
      ];
    });

final paperTemplates = <PaperTemplate>[
  PaperTemplate('الصفحة الأولى', 'أخبار', _front),
  PaperTemplate('صفحة داخلية بأربعة أعمدة', 'أخبار', _inner),
  PaperTemplate('صفحة إعلانات المحاكم', 'إعلانات', _court),
  PaperTemplate('الصفحة الرياضية', 'رياضة', _sports),
  PaperTemplate('صفحة نعي', 'إعلانات', _condolence),
  PaperTemplate('غلاف مجلة', 'مجلات', _magazine),
  PaperTemplate('الصفحة السياسية', 'أخبار', _politics),
  PaperTemplate('الصفحة الاقتصادية', 'اقتصاد', _economy),
  PaperTemplate('الصفحة الاجتماعية', 'مجتمع وثقافة', _society),
  PaperTemplate('الصفحة الثقافية', 'مجتمع وثقافة', _culture),
  PaperTemplate('أخبار عامة', 'أخبار', _general),
  PaperTemplate('أخبار عاجلة', 'أخبار', _breaking),
  PaperTemplate('صفحة مانشيتات', 'أخبار', _headlines),
  PaperTemplate('تحقيق صحفي', 'حوارات وتحقيقات', _report),
  PaperTemplate('صفحة الرأي', 'حوارات وتحقيقات', _opinion),
  PaperTemplate('صفحة دولية', 'أخبار', _world),
  PaperTemplate('صفحة مجلة', 'مجلات', _magazinePage),
  PaperTemplate('حوار صحفي', 'حوارات وتحقيقات', _interview),
  PaperTemplate('صفحة إحصائيات', 'إحصائيات', _statistics),
  PaperTemplate('بطاقات أخبار', 'أخبار', _newsCards),
  for (final p in pressPages)
    PaperTemplate(p.name, p.category, () => buildPressPage(p),
        region: p.region),
];

class PaperPreview extends StatelessWidget {
  const PaperPreview(this.doc, {super.key});
  final NewsDoc doc;

  @override
  Widget build(BuildContext context) =>
      DesignSurface(child: _page(context));

  Widget _page(BuildContext context) {
    final items = doc.items;
    return FittedBox(
      child: Container(
        width: doc.w,
        height: doc.h,
        decoration: BoxDecoration(
          color: Color(doc.background),
          gradient: doc.backgroundBlend == null
              ? null
              : blendGradient(doc.backgroundBlend!,
                  (doc.data['bgType'] ?? 'linear') as String),
        ),
        child: IgnorePointer(
          child: Stack(
            children: [
              for (final item in items)
                Positioned(
                  left: num_(item as Json, 'x'),
                  top: num_(item, 'y'),
                  width: num_(item, 'w'),
                  height: num_(item, 'h'),
                  child: elementContent(item, items),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
