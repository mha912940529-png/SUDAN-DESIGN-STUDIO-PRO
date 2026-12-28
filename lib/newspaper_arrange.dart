import 'dart:math';

import 'newspaper_model.dart';

// التجميع والمحاذاة والتوزيع وفحص ما قبل الطباعة: دوال على عناصر الصفحة

// العنصر ومعه بقية مجموعته
List<Json> withGroup(List<dynamic> items, Json e) {
  final id = e['group'];
  if (id == null) return [e];
  return [
    for (final item in items.cast<Json>())
      if (item['group'] == id) item,
  ];
}

void groupElements(List<Json> list) {
  final id = 'g${DateTime.now().microsecondsSinceEpoch}';
  for (final e in list) {
    e['group'] = id;
  }
}

void ungroupElements(List<Json> list) {
  for (final e in list) {
    e.remove('group');
  }
}

// يحاذي العناصر على حدود المستطيل الذي يحيط بها جميعاً
void alignElements(List<Json> list, String how) {
  if (list.length < 2) return;
  final left = list.map((e) => num_(e, 'x')).reduce(min);
  final top = list.map((e) => num_(e, 'y')).reduce(min);
  final right = list.map((e) => num_(e, 'x') + num_(e, 'w')).reduce(max);
  final bottom = list.map((e) => num_(e, 'y') + num_(e, 'h')).reduce(max);
  for (final e in list) {
    final w = num_(e, 'w'), h = num_(e, 'h');
    switch (how) {
      case 'left':
        e['x'] = left;
      case 'right':
        e['x'] = right - w;
      case 'center':
        e['x'] = (left + right - w) / 2;
      case 'top':
        e['y'] = top;
      case 'bottom':
        e['y'] = bottom - h;
      case 'middle':
        e['y'] = (top + bottom - h) / 2;
    }
  }
}

// مسافات متساوية بين العناصر مع ثبات الأول والأخير
void distributeElements(List<Json> list, {required bool horizontal}) {
  if (list.length < 3) return;
  final pos = horizontal ? 'x' : 'y', size = horizontal ? 'w' : 'h';
  final sorted = [...list]
    ..sort((a, b) => num_(a, pos).compareTo(num_(b, pos)));
  final start = num_(sorted.first, pos);
  final end = num_(sorted.last, pos) + num_(sorted.last, size);
  final used = sorted.fold<double>(0, (sum, e) => sum + num_(e, size));
  final gap = (end - start - used) / (sorted.length - 1);
  var at = start;
  for (final e in sorted) {
    e[pos] = at;
    at += num_(e, size) + gap;
  }
}

class Warning {
  const Warning(this.page, this.message, [this.element]);
  final int page;
  final String message;
  final Json? element;
}

const _placeholders = [
  'بدلاً من هذا النص المؤقت',
  'ضع صورتك هنا',
  'اكتب مقدمة',
  'اكتب الخبر',
  'اكتب العنوان',
  'اكتب نص الخبر',
];

// overflows: هل النص أطول من مربعه. pixelWidth: عرض ملف الصورة بالبكسل
List<Warning> preflight(
  NewsDoc doc, {
  required bool Function(Json e, List<dynamic> items) overflows,
  Map<String, int> pixelWidth = const {},
}) {
  final out = <Warning>[];
  for (var page = 0; page < doc.pages.length; page++) {
    final items = doc.pages[page] as List<dynamic>;
    if (items.isEmpty) {
      out.add(Warning(page, 'الصفحة فارغة'));
      continue;
    }
    final texts = <Json>[];
    for (final e in items.cast<Json>()) {
      if (e['hidden'] == true) continue;
      final x = num_(e, 'x'), y = num_(e, 'y');
      final w = num_(e, 'w'), h = num_(e, 'h');
      if (x < -1 || y < -1 || x + w > doc.w + 1 || y + h > doc.h + 1) {
        out.add(Warning(page, 'عنصر خارج حدود الصفحة', e));
      }
      if (e['type'] == 'text') {
        final text = e['text'] as String;
        if (text.trim().isEmpty) continue;
        texts.add(e);
        if (overflows(e, items)) {
          out.add(Warning(page, 'نص أطول من مربعه: ${_short(text)}', e));
        }
        if (_placeholders.any(text.contains)) {
          out.add(Warning(page, 'نص مؤقت لم يُستبدل: ${_short(text)}', e));
        }
      }
      if (e['type'] == 'image') {
        final pixels = pixelWidth[e['path']];
        if (pixels != null && w > 0 && pixels / (w / 72) < 100) {
          out.add(Warning(page, 'صورة دقتها ضعيفة وقد تظهر مشوشة', e));
        }
      }
    }
    for (var i = 0; i < texts.length; i++) {
      for (var j = i + 1; j < texts.length; j++) {
        final a = _rect(texts[i]), b = _rect(texts[j]);
        final w = min(a.$3, b.$3) - max(a.$1, b.$1);
        final h = min(a.$4, b.$4) - max(a.$2, b.$2);
        if (w <= 0 || h <= 0) continue;
        final smaller = min(
            (a.$3 - a.$1) * (a.$4 - a.$2), (b.$3 - b.$1) * (b.$4 - b.$2));
        if (w * h > smaller * 0.15) {
          out.add(Warning(
              page,
              'نصان متداخلان: ${_short(texts[j]['text'] as String)}',
              texts[j]));
        }
      }
    }
  }
  return out;
}

(double, double, double, double) _rect(Json e) => (
      num_(e, 'x'),
      num_(e, 'y'),
      num_(e, 'x') + num_(e, 'w'),
      num_(e, 'y') + num_(e, 'h'),
    );

String _short(String text) {
  final one = text.replaceAll('\n', ' ').trim();
  return one.length <= 24 ? one : '${one.substring(0, 24)}…';
}
