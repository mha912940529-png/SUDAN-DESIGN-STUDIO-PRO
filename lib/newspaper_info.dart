import 'dart:math';

import 'newspaper_model.dart';

// بيانات العدد وبناء ترويسته. كل عنصر منها موسوم بـ masthead ليُستبدل عند التعديل.

const _days = [
  'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'
];
const _months = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
];
const _hijriMonths = [
  'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى', 'جمادى الآخرة',
  'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة'
];

String gregorianDate(DateTime d) =>
    '${_days[d.weekday - 1]} ${d.day} ${_months[d.month - 1]} ${d.year}م';

// التقويم الهجري الحسابي: قد يختلف بيوم عن رؤية الهلال، لذلك يبقى قابلاً للتعديل
String hijriDate(DateTime d) {
  final julian = DateTime.utc(d.year, d.month, d.day)
          .difference(DateTime.utc(1970, 1, 1))
          .inDays +
      2440588;
  var l = julian - 1948440 + 10632;
  final n = (l - 1) ~/ 10631;
  l = l - 10631 * n + 354;
  final j = ((10985 - l) ~/ 5316) * ((50 * l) ~/ 17719) +
      (l ~/ 5670) * ((43 * l) ~/ 15238);
  l = l -
      ((30 - j) ~/ 15) * ((17719 * j) ~/ 50) -
      (j ~/ 16) * ((15238 * j) ~/ 43) +
      29;
  final month = (24 * l) ~/ 709;
  final day = l - (709 * month) ~/ 24;
  final year = 30 * n + j - 30;
  return '$day ${_hijriMonths[month - 1]} $yearهـ';
}

List<Json> buildMasthead(NewsDoc doc, Json info) {
  String v(String key) => (info[key] as String? ?? '').trim();
  final s = min(doc.w, doc.h) / 595;
  final m = num_(doc.data, 'margin', pageMargin);
  final cw = doc.w - m * 2;
  final out = <Json>[];
  var y = m;

  void line(String text, double size, double height,
      {String font = 'Cairo',
      int color = 0xFF000000,
      bool bold = true,
      double inset = 0}) {
    out.add(textBox(m + inset, y, cw - inset * 2, height * s, text,
        size: size * s,
        font: font,
        bold: bold,
        align: 'center',
        color: color));
    y += height * s;
  }

  final logo = v('logo');
  if (logo.isNotEmpty) {
    out.add(box('image', m + cw - 70 * s, y, 70 * s, 70 * s,
        {'path': logo, 'fit': 'contain'}));
  }
  // الاسم الطويل يصغر حتى يبقى في سطر واحد
  final name = v('name');
  final room = logo.isEmpty ? cw : cw - 156 * s;
  final size = min(44.0, room / s / max(1, name.length) * 1.7);
  line(name, size, 76,
      font: 'Aref Ruqaa',
      color: 0xFF0B2A6F,
      inset: logo.isEmpty ? 0 : 78 * s);
  if (v('tagline').isNotEmpty) {
    line(v('tagline'), 12, 22, color: 0xFFC0392B);
  }

  final date = DateTime.tryParse(v('date'));
  final dates = [
    if (date != null) gregorianDate(date),
    if (v('hijri').isNotEmpty) v('hijri'),
    if (v('number').isNotEmpty) 'العدد (${v('number')})',
  ].join('  •  ');
  if (dates.isNotEmpty) {
    out.add(shapeBox('rect', m, y, cw, 24 * s, 0xFF0B2A6F));
    y += 2 * s;
    line(dates, 10.5, 22, color: 0xFFFFFFFF);
  }

  const roles = {
    'chief': 'رئيس التحرير',
    'editor': 'المحرر',
    'designer': 'التصميم',
    'printer': 'الطباعة',
  };
  final staff = [
    for (final r in roles.entries)
      if (v(r.key).isNotEmpty) '${r.value}: ${v(r.key)}',
  ].join('  |  ');
  if (staff.isNotEmpty) line(staff, 9, 30, bold: false);
  if (v('title').isNotEmpty) line(v('title'), 16, 30, color: 0xFFC0392B);
  out.add(shapeBox('double_line', m, y + 2 * s, cw, 10 * s, 0xFF000000));

  return [for (final e in out) e..['masthead'] = true];
}

// يستبدل ترويسة الصفحة الأولى ويترك بقية العناصر كما هي
void applyMasthead(NewsDoc doc, Json info) {
  doc.checkpoint();
  final first = doc.pages.first as List<dynamic>;
  first.removeWhere((e) => (e as Map)['masthead'] == true);
  first.addAll(buildMasthead(doc, info));
  doc.data['info'] = info;
}
