import 'package:flutter/material.dart';

import 'newspaper_model.dart';
import 'newspaper_painters.dart';

// قوالب صفحات جاهزة تفتح في محرر الصحف، والنصوص فيها مؤقتة للاستبدال
class PaperTemplate {
  PaperTemplate(this.name, this._create);
  final String name;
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

List<Json> _photo(double x, double y, double w, double h) => [
      shapeBox('rect', x, y, w, h, 0xFFD9D9D9),
      _title(x, y + h / 2 - 14, w, 'ضع صورتك هنا', 14, color: 0xFF555555),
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
    ..._photo(_m, 212, w, 230),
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
    ..._photo(_m, 134, w, 300),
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
    ..._photo(_m + 40, 180, w - 80, 400),
    _title(_m, 610, w, 'موضوع الغلاف الرئيسي', 30, color: _white),
    shapeBox('line', _m + 100, 674, w - 200, 14, 0xFFFCA311, thickness: 3),
    _title(_m, 702, w, 'حوار خاص  •  تحقيقات  •  منوعات', 16,
        color: 0xFFE5E5E5),
  ]);
  return doc;
}

final paperTemplates = <PaperTemplate>[
  PaperTemplate('الصفحة الأولى', _front),
  PaperTemplate('صفحة داخلية بأربعة أعمدة', _inner),
  PaperTemplate('صفحة إعلانات المحاكم', _court),
  PaperTemplate('الصفحة الرياضية', _sports),
  PaperTemplate('صفحة نعي', _condolence),
  PaperTemplate('غلاف مجلة', _magazine),
];

class PaperPreview extends StatelessWidget {
  const PaperPreview(this.doc, {super.key});
  final NewsDoc doc;

  @override
  Widget build(BuildContext context) {
    final items = doc.items;
    return FittedBox(
      child: Container(
        width: doc.w,
        height: doc.h,
        color: Color(doc.background),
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
