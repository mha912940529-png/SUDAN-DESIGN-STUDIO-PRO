import 'dart:math';

import 'package:flutter/material.dart';

import 'background_manager.dart';
import 'editor_engine.dart';
import 'font_manager.dart';
import 'shapes.dart';
import 'tools_data.dart';
import 'settings/theme.dart';

const businessCard = CanvasSize('بطاقة أعمال', 600, 340);

// الخلفية، اللون الرئيسي، لون التمييز
const _schemes = <(int, int, int)>[
  (0xFFFFFFFF, 0xFF1F3A93, 0xFFD4AF37),
  (0xFFF5F0E1, 0xFF007A3D, 0xFFE67E22),
  (0xFFFFFFFF, 0xFFC0392B, 0xFF0E1116),
  (0xFFFFFFFF, 0xFF6C5CE7, 0xFFE91E63),
  (0xFF0E1116, 0xFFD4AF37, 0xFF2D7FF9),
];

class Template {
  Template(this.name, this.category, this._create);
  final String name;
  final String category;
  final Project Function() _create;

  late final Project preview = _create();
  Project create() => _create();
}

class _Builder {
  _Builder(String name, CanvasSize size, int background)
      : project = Project.blank(name, size) {
    project.color = background;
  }

  final Project project;

  void _put(Layer layer) {
    layer.data['id'] =
        DateTime.now().microsecondsSinceEpoch + project.layers.length * 1000;
    project.layers.add(layer);
  }

  void shape(String type, double x, double y, double w, double h, int color,
      {bool filled = true, double thickness = 8}) {
    final layer = Layer.create('shape', type, x, y, w: w, h: h);
    layer.data['color'] = color;
    layer.data['filled'] = filled;
    layer.data['thickness'] = thickness;
    _put(layer);
  }

  void text(String value, double x, double y, double size, int color,
      {double? width, String font = 'Cairo', int weight = 700}) {
    final scale = size / 40;
    final layer = Layer.create('text', value, x, y,
        w: (width ?? project.w - 60) / scale);
    layer.data['scale'] = scale;
    layer.data['color'] = color;
    layer.data['font'] = font;
    layer.data['weight'] = weight;
    _put(layer);
  }
}

Project _card(int index, int layout, String name, String job) {
  final (bg, main, accent) = _schemes[index % _schemes.length];
  final ink = bg == 0xFF0E1116 ? 0xFFFFFFFF : 0xFF1E1E1E;
  final b = _Builder('بطاقة', businessCard, bg);
  if (layout == 0) {
    b.shape('rect', 530, 170, 140, 340, main);
    b.shape('circle', 530, 80, 80, 80, accent);
    b.text(name, 230, 70, 34, main, width: 400);
    b.text(job, 230, 120, 20, ink, width: 400, weight: 500);
    b.shape('line', 230, 160, 360, 20, accent, thickness: 3);
    b.text('📞 0912345678', 230, 200, 18, ink, width: 400);
    b.text('✉️ name@example.com', 230, 240, 18, ink, width: 400);
    b.text('📍 الخرطوم - السودان', 230, 280, 18, ink, width: 400);
  } else {
    b.shape('rect', 300, 45, 600, 90, main);
    b.shape('rect', 300, 325, 600, 30, accent);
    b.text(name, 300, 45, 32, bg, width: 540);
    b.text(job, 300, 140, 22, main, width: 540);
    b.text('📞 0912345678', 300, 195, 18, ink, width: 540);
    b.text('✉️ name@example.com', 300, 235, 18, ink, width: 540);
    b.text('📍 بورتسودان - السودان', 300, 275, 18, ink, width: 540);
  }
  return b.project;
}

Project _poster(
    int index, int layout, String title, String subtitle, String body) {
  final (bg, main, accent) = _schemes[index % _schemes.length];
  final ink = bg == 0xFF0E1116 ? 0xFFFFFFFF : 0xFF1E1E1E;
  final b = _Builder('بوستر', a4, bg);
  switch (layout) {
    case 0:
      b.shape('rect', 300, 130, 600, 260, main);
      b.text(title, 300, 100, 64, bg, font: 'Lalezar');
      b.text(subtitle, 300, 205, 28, bg);
      b.shape('circle', 300, 450, 320, 320, accent);
      b.text('ضع صورتك هنا', 300, 450, 24, 0xFFFFFFFF, width: 260);
      b.text(body, 300, 690, 28, ink);
      b.shape('rounded', 300, 790, 360, 60, main);
      b.text('📞 0912345678', 300, 790, 24, bg, width: 340);
    case 1:
      b.shape('circle', 560, 40, 420, 420, main);
      b.shape('circle', 40, 800, 360, 360, accent);
      b.text(title, 300, 300, 72, main, font: 'Rakkas');
      b.text(subtitle, 300, 420, 32, ink);
      b.shape('line', 300, 480, 300, 30, accent, thickness: 6);
      b.text(body, 300, 560, 28, ink);
      b.text('📞 0912345678', 300, 680, 28, main);
    case 2:
      b.shape('rect', 300, 425, 550, 800, main,
          filled: false, thickness: 14);
      b.shape('rect', 300, 425, 510, 760, accent,
          filled: false, thickness: 4);
      b.shape('star', 300, 140, 110, 110, accent);
      b.text(title, 300, 290, 60, main, width: 460, font: 'Aref Ruqaa');
      b.text(subtitle, 300, 420, 30, ink, width: 460);
      b.text(body, 300, 560, 26, ink, width: 460);
      b.text('📞 0912345678', 300, 730, 26, main, width: 460);
    default:
      b.text(subtitle, 300, 90, 28, ink);
      b.text(title, 300, 210, 76, main, font: 'Lalezar');
      b.shape('rounded', 300, 440, 480, 280, accent);
      b.text('ضع صورتك هنا', 300, 440, 26, 0xFFFFFFFF, width: 420);
      b.shape('rect', 300, 740, 600, 220, main);
      b.text(body, 300, 700, 28, bg);
      b.text('📞 0912345678', 300, 790, 28, bg);
  }
  return b.project;
}

// القوالب المميزة المعروضة في الواجهة الرئيسية
Project _sudan() {
  final b = _Builder('بوستر', a4, 0xFF5DADE2);
  b.shape('rect', 320, 150, 440, 90, 0xFFD21034);
  b.shape('rect', 320, 240, 440, 90, 0xFFFFFFFF);
  b.shape('rect', 320, 330, 440, 90, 0xFF000000);
  b.shape('triangle', 185, 240, 270, 170, 0xFF007229);
  b.project.layers.last.data['rotation'] = pi / 2;
  b.shape('rect', 90, 440, 14, 700, 0xFFB7950B);
  b.shape('rect', 300, 750, 600, 200, 0xFF1F2A44);
  b.text('كلنا السودان', 300, 740, 72, 0xFFFFFFFF, font: 'Lalezar');
  return b.project;
}

Project _goldCard() {
  final b = _Builder('بطاقة', businessCard, 0xFF0E1116);
  b.shape('circle', 620, 170, 420, 420, 0xFFD4AF37);
  b.shape('circle', 645, 170, 390, 390, 0xFF0E1116);
  b.text('بطاقة أعمال', 250, 130, 48, 0xFFFFFFFF, width: 380);
  b.text('معاً نحو النجاح', 250, 200, 24, 0xFFD4AF37,
      width: 380, weight: 500);
  b.text('📞 0912345678', 250, 270, 20, 0xFFFFFFFF, width: 380);
  return b.project;
}

Project _song() {
  final b = _Builder('بوستر', a4, 0xFF1B1464);
  b.shape('circle', 300, 370, 440, 440, 0xFF6C5CE7);
  b.text('أغنية', 300, 90, 56, 0xFFF1C40F, font: 'Aref Ruqaa');
  b.text('🎤', 300, 370, 200, 0xFFFFFFFF, width: 300);
  b.text('أغنية جديدة', 300, 710, 68, 0xFFFFFFFF, font: 'Lalezar');
  b.text('استمعوا الآن', 300, 790, 28, 0xFFF1C40F);
  return b.project;
}

Project _wedding() {
  final b = _Builder('بوستر', a4, 0xFFFDF2EC);
  b.shape('rect', 300, 425, 540, 790, 0xFFD4AF37, filled: false, thickness: 6);
  b.text('🌹🌸🌹', 300, 110, 70, 0xFFC0392B, width: 420);
  b.text('دعوة زفاف', 300, 330, 70, 0xFF5D3A1A, font: 'Aref Ruqaa');
  b.text('نتشرف بدعوتكم لحضور حفل الزفاف', 300, 440, 26, 0xFF5D3A1A,
      width: 480, weight: 500);
  b.text('💍', 300, 580, 110, 0xFFD4AF37, width: 200);
  b.text('🌸🌹🌸', 300, 740, 70, 0xFFC0392B, width: 420);
  return b.project;
}

final featuredTemplates = <Template>[
  Template('كلنا السودان', 'بوسترات', _sudan),
  Template('بطاقة أعمال ذهبية', 'بطاقات', _goldCard),
  Template('أغنية جديدة', 'بوسترات', _song),
  Template('دعوة زفاف مزخرفة', 'بوسترات', _wedding),
];

// ───── الدفعة الثانية: المنشورات والسوشيال والشعارات والكتب ─────

const _white = 0xFFFFFFFF;

// منشورات 600×600
Project _postQuote() {
  final b = _Builder('منشور', square, 0xFFFFF4E6);
  b.shape('circle', 80, 80, 260, 260, 0xFFFFD8A8);
  b.text('“', 300, 130, 150, 0xFFE8590C, font: 'Amiri');
  b.text('النجاح رحلة\nتبدأ بخطوة', 300, 310, 54, 0xFF3B2416,
      font: 'Amiri', width: 520);
  b.shape('line', 300, 430, 160, 16, 0xFFE8590C, thickness: 5);
  b.text('اقتباس اليوم', 300, 480, 22, 0xFFE8590C);
  return b.project;
}

Project _postOffer() {
  final b = _Builder('منشور', square, 0xFF5F3DC4);
  b.shape('burst', 160, 160, 240, 240, 0xFFFFD43B);
  b.text('50%', 160, 160, 60, 0xFF3B1E8E, width: 200, font: 'Lalezar');
  b.text('عرض\nنهاية الأسبوع', 390, 350, 56, _white,
      width: 360, font: 'Lalezar');
  b.shape('pill', 300, 520, 320, 70, _white);
  b.text('اطلب الآن', 300, 520, 28, 0xFF5F3DC4, width: 300);
  return b.project;
}

Project _postNews() {
  final b = _Builder('منشور', square, 0xFF101828);
  b.shape('rect', 300, 80, 600, 110, 0xFFD92D20);
  b.text('خبر عاجل', 300, 80, 56, _white, font: 'Lalezar');
  b.text('اكتب عنوان الخبر\nالرئيسي هنا', 300, 290, 46, _white, width: 540);
  b.shape('line', 300, 400, 520, 12, 0xFFD92D20, thickness: 4);
  b.text('تفاصيل مختصرة للخبر في سطر أو سطرين', 300, 450, 22, 0xFFD0D5DD,
      weight: 500, width: 540);
  b.text('تابعونا للمزيد', 300, 550, 22, 0xFFFDA29B);
  return b.project;
}

Project _postCongrats() {
  final b = _Builder('منشور', square, 0xFF0B3D2E);
  b.shape('rect', 300, 300, 540, 540, 0xFFD4AF37, filled: false, thickness: 4);
  b.shape('star8', 300, 110, 90, 90, 0xFFD4AF37);
  b.text('ألف مبروك', 300, 250, 82, 0xFFF6E27A, font: 'Aref Ruqaa');
  b.text('بمناسبة تخرجكم المشرف', 300, 370, 28, _white, width: 480);
  b.text('مع أطيب التمنيات بالتوفيق', 300, 440, 22, 0xFFB7E4C7,
      weight: 500, width: 480);
  return b.project;
}

Project _postTips() {
  final b = _Builder('منشور', square, 0xFFE7F5FF);
  b.shape('rounded', 300, 90, 520, 110, 0xFF1971C2);
  b.text('٣ نصائح للصحة', 300, 90, 40, _white, width: 480);
  const tips = ['اشرب الماء بانتظام', 'نم ساعات كافية', 'تحرك كل يوم'];
  for (var i = 0; i < tips.length; i++) {
    final y = 240.0 + i * 120;
    b.shape('rounded', 300, y, 520, 96, _white);
    b.shape('circle', 505, y, 66, 66, 0xFF1971C2);
    b.text('${i + 1}', 505, y, 32, _white, width: 60);
    b.text(tips[i], 260, y, 30, 0xFF0B3558, width: 370);
  }
  return b.project;
}

// سوشيال ميديا
Project _storySale() {
  final b = _Builder('قصة', story, 0xFFF03E3E);
  b.shape('circle', 420, 60, 330, 330, 0xFFFF8787);
  b.text('تخفيضات', 225, 220, 72, _white, font: 'Lalezar', width: 420);
  b.text('حتى', 225, 310, 36, 0xFFFFE066, width: 420);
  b.text('70%', 225, 420, 130, 0xFFFFE066, font: 'Lalezar', width: 420);
  b.shape('pill', 225, 640, 300, 76, _white);
  b.text('تسوق الآن', 225, 640, 30, 0xFFC92A2A, width: 280);
  return b.project;
}

Project _storyEvent() {
  final b = _Builder('قصة', story, 0xFF12002E);
  b.shape('arch', 225, 270, 330, 420, 0xFF7048E8);
  b.shape('sparkle', 80, 90, 70, 70, 0xFFFFD43B);
  b.shape('sparkle', 380, 150, 46, 46, 0xFFFFD43B);
  b.text('أمسية\nثقافية', 225, 300, 68, _white, font: 'Aref Ruqaa', width: 320);
  b.text('الخميس · السابعة مساءً', 225, 560, 28, 0xFFFFD43B, width: 420);
  b.text('قاعة المدينة الكبرى', 225, 620, 26, _white,
      width: 420, weight: 500);
  b.text('الدعوة عامة', 225, 720, 24, 0xFFD0BFFF, width: 420);
  return b.project;
}

Project _fbCover() {
  final b = _Builder('غلاف فيسبوك', const CanvasSize('غلاف فيسبوك', 820, 312),
      0xFF0C4A6E);
  b.shape('parallelogram', 90, 156, 300, 312, 0xFF0EA5E9);
  b.shape('parallelogram', 190, 156, 160, 312, 0xFF38BDF8);
  b.text('اسم مؤسستك', 560, 110, 56, _white, width: 440, font: 'Changa');
  b.text('نصنع الفرق في كل تفصيلة', 560, 185, 26, 0xFFBAE6FD, width: 440);
  b.text('📞 0900000000', 560, 250, 20, _white, width: 440, weight: 500);
  return b.project;
}

Project _thumbnailVideo() {
  final b = _Builder('ثامنيل', const CanvasSize('ثامنيل يوتيوب', 640, 360),
      0xFFFFD43B);
  b.shape('rect', 450, 180, 380, 360, 0xFF111111);
  b.text('شاهد\nقبل الحذف!', 450, 160, 56, _white,
      width: 340, font: 'Lalezar');
  b.shape('circle', 130, 180, 170, 170, 0xFFE03131);
  b.shape('play', 135, 180, 80, 80, _white);
  b.text('الحلقة الأولى', 450, 310, 24, 0xFFFFD43B, width: 340);
  return b.project;
}

Project _storyMenu() {
  final b = _Builder('قصة', story, 0xFF2B1D14);
  b.text('قائمة اليوم', 225, 90, 56, 0xFFFFD8A8, font: 'Rakkas', width: 420);
  b.shape('line', 225, 145, 220, 16, 0xFFE8590C, thickness: 4);
  const meals = [
    ('وجبة الإفطار', '2500'),
    ('طبق الغداء', '4000'),
    ('عصير طازج', '1000'),
    ('حلوى البيت', '1500'),
  ];
  for (var i = 0; i < meals.length; i++) {
    final y = 240.0 + i * 100;
    b.shape('rounded', 225, y, 390, 76, 0xFF46301F);
    b.text(meals[i].$1, 290, y, 28, _white, width: 230);
    b.text(meals[i].$2, 95, y, 28, 0xFFFFD43B, width: 110);
  }
  b.text('للطلب: 0900000000', 225, 700, 26, 0xFFFFD8A8, width: 420);
  return b.project;
}

// شعارات 600×600
Project _logoMonogram() {
  final b = _Builder('شعار', square, 0xFF111111);
  b.shape('hexagon', 300, 240, 340, 340, 0xFFD4AF37,
      filled: false, thickness: 14);
  b.text('ن', 300, 225, 170, 0xFFD4AF37, font: 'Reem Kufi', width: 260);
  b.text('النخبة', 300, 480, 60, _white, font: 'Reem Kufi');
  return b.project;
}

Project _logoNature() {
  final b = _Builder('شعار', square, _white);
  b.shape('circle', 300, 230, 280, 280, 0xFF2B8A3E);
  b.shape('leaf', 300, 230, 170, 170, _white);
  b.text('طبيعتنا', 300, 440, 66, 0xFF1B5E2A, font: 'Lemonada');
  b.text('منتجات طبيعية', 300, 525, 26, 0xFF5C940D);
  return b.project;
}

Project _logoTech() {
  final b = _Builder('شعار', square, 0xFF0B1020);
  b.shape('rounded', 300, 220, 240, 240, 0xFF2D7FF9);
  b.shape('lightning', 300, 220, 140, 170, _white);
  b.text('تقنية', 300, 420, 72, _white, font: 'Alexandria');
  b.text('SMART TECH', 300, 505, 30, 0xFF74C0FC);
  return b.project;
}

Project _logoFood() {
  final b = _Builder('شعار', square, 0xFFFFF9DB);
  b.shape('seal', 300, 260, 400, 400, 0xFFC92A2A);
  b.shape('circle', 300, 260, 290, 290, 0xFFFFF9DB);
  b.text('مطعم\nالضيافة', 300, 260, 56, 0xFFC92A2A, font: 'Rakkas', width: 260);
  b.text('طعم الأصالة', 300, 520, 34, 0xFF862E08);
  return b.project;
}

Project _logoShield() {
  final b = _Builder('شعار', square, 0xFFF1F3F5);
  b.shape('shield', 300, 240, 300, 340, 0xFF1F3A93);
  b.shape('star', 300, 215, 130, 130, 0xFFFFD43B);
  b.text('الأمان', 300, 480, 66, 0xFF1F3A93, font: 'Changa');
  return b.project;
}

// كتب ومطبوعات
Project _bookNovel() {
  final b = _Builder('غلاف كتاب', a4, 0xFF1C2541);
  b.shape('circle', 300, 330, 300, 300, 0xFFF4D35E);
  b.shape('circle', 360, 290, 280, 280, 0xFF1C2541);
  b.text('ليالي المدينة', 300, 580, 70, _white, font: 'Aref Ruqaa');
  b.text('رواية', 300, 660, 28, 0xFFF4D35E);
  b.text('اسم المؤلف', 300, 780, 28, 0xFFBFC9E0, weight: 500);
  return b.project;
}

Project _bookReport() {
  final b = _Builder('تقرير', a4, _white);
  b.shape('rect', 540, 425, 120, 850, 0xFF0B7285);
  b.shape('rect', 450, 425, 24, 850, 0xFF66D9E8);
  b.text('التقرير\nالسنوي', 220, 230, 74, 0xFF0B3F47, width: 380);
  b.text('2026', 220, 380, 90, 0xFF0B7285, font: 'Lalezar', width: 380);
  b.shape('line', 220, 460, 300, 16, 0xFF0B7285, thickness: 5);
  b.text('اسم المؤسسة', 220, 760, 30, 0xFF0B3F47, width: 380);
  return b.project;
}

Project _certificate() {
  final b = _Builder('شهادة', const CanvasSize('شهادة', 850, 600), 0xFFFFFDF5);
  b.shape('rect', 425, 300, 810, 560, 0xFFB8860B, filled: false, thickness: 10);
  b.shape('rect', 425, 300, 770, 520, 0xFFB8860B, filled: false, thickness: 2);
  b.text('شهادة تقدير', 425, 120, 64, 0xFF8A6508, font: 'Aref Ruqaa');
  b.text('تمنح هذه الشهادة إلى', 425, 220, 26, 0xFF333333, weight: 500);
  b.text('اسم المكرم', 425, 300, 52, 0xFF1F1F1F, font: 'Amiri');
  b.shape('line', 425, 345, 420, 12, 0xFFB8860B, thickness: 2);
  b.text('تقديراً لجهوده المتميزة وعطائه المستمر', 425, 400, 24, 0xFF333333,
      weight: 500);
  b.shape('seal', 140, 480, 110, 110, 0xFFB8860B);
  b.text('التوقيع: ..............', 620, 490, 22, 0xFF333333, width: 300);
  return b.project;
}

Project _bookSchool() {
  final b = _Builder('غلاف كتاب', a4, 0xFFFFE066);
  b.shape('semicircle', 300, 770, 600, 300, 0xFF1C7ED6);
  b.shape('circle', 130, 440, 140, 140, 0xFFFF6B6B);
  b.shape('triangle', 300, 440, 150, 140, 0xFF37B24D);
  b.shape('rect', 470, 440, 130, 130, 0xFF7048E8);
  b.text('الرياضيات', 300, 150, 86, 0xFF1C3D5A, font: 'Lalezar');
  b.text('الصف الرابع', 300, 260, 36, 0xFF1C3D5A);
  b.text('اسم الطالب: .................', 300, 740, 28, _white);
  return b.project;
}

Project _bookInvoice() {
  final b = _Builder('فاتورة', a4, _white);
  b.shape('rect', 300, 75, 600, 150, 0xFF212529);
  b.text('فاتورة', 440, 75, 60, _white, width: 240);
  b.text('اسم المتجر', 160, 75, 30, 0xFFFFD43B, width: 260);
  b.text('العميل: ....................', 300, 200, 24, 0xFF212529);
  b.shape('rect', 300, 270, 540, 56, 0xFFE9ECEF);
  b.text('الصنف', 440, 270, 24, 0xFF212529, width: 220);
  b.text('الكمية', 250, 270, 24, 0xFF212529, width: 120);
  b.text('السعر', 110, 270, 24, 0xFF212529, width: 120);
  for (var i = 0; i < 6; i++) {
    b.shape('line', 300, 350.0 + i * 60, 540, 10, 0xFFCED4DA, thickness: 2);
  }
  b.shape('rect', 170, 730, 280, 70, 0xFF212529);
  b.text('الإجمالي: .........', 170, 730, 24, _white, width: 260);
  return b.project;
}

// أحدث القوالب المضافة
final newTemplates = <Template>[
  Template('منشور اقتباس', 'منشورات', _postQuote),
  Template('عرض نهاية الأسبوع', 'منشورات', _postOffer),
  Template('خبر عاجل', 'منشورات', _postNews),
  Template('تهنئة تخرج', 'منشورات', _postCongrats),
  Template('نصائح صحية', 'منشورات', _postTips),
  Template('قصة تخفيضات', 'سوشيال', _storySale),
  Template('قصة أمسية ثقافية', 'سوشيال', _storyEvent),
  Template('غلاف فيسبوك للمؤسسات', 'سوشيال', _fbCover),
  Template('ثامنيل فيديو', 'سوشيال', _thumbnailVideo),
  Template('قصة قائمة طعام', 'سوشيال', _storyMenu),
  Template('شعار حرف ذهبي', 'شعارات', _logoMonogram),
  Template('شعار طبيعي', 'شعارات', _logoNature),
  Template('شعار تقني', 'شعارات', _logoTech),
  Template('شعار مطعم', 'شعارات', _logoFood),
  Template('شعار الدرع', 'شعارات', _logoShield),
  Template('غلاف رواية', 'كتب', _bookNovel),
  Template('غلاف تقرير سنوي', 'كتب', _bookReport),
  Template('شهادة تقدير', 'كتب', _certificate),
  Template('غلاف كتاب مدرسي', 'كتب', _bookSchool),
  Template('فاتورة مبيعات', 'كتب', _bookInvoice),
];

List<Template> buildTemplates() {
  const cards = [
    ('د. محمد أحمد', 'طبيب أسنان'),
    ('أ. سارة عثمان', 'محامية وموثقة عقود'),
    ('م. خالد الطيب', 'مهندس معماري'),
    ('مؤسسة النيل', 'للتجارة العامة'),
    ('استوديو الإبداع', 'تصميم وطباعة'),
  ];
  const posters = [
    ('تخفيضات كبرى', 'خصم يصل إلى 50%', 'لفترة محدودة\nسارع بالشراء'),
    ('الافتتاح الكبير', 'يسرنا دعوتكم', 'يوم الجمعة القادم\nالسوق الكبير'),
    ('دورة تدريبية', 'أساسيات الحاسوب', 'شهادة معتمدة\nالمقاعد محدودة'),
    ('دعوة زفاف', 'نتشرف بدعوتكم', 'لحضور حفل الزفاف\nالخميس بعد المغرب'),
    ('فرصة عمل', 'مطلوب موظفين', 'دوام كامل\nأرسل سيرتك الذاتية'),
  ];
  return [
    ...featuredTemplates,
    ...newTemplates,
    for (var layout = 0; layout < 2; layout++)
      for (var i = 0; i < cards.length; i++)
        Template('${cards[i].$2} ${layout + 1}', 'بطاقات',
            () => _card(i, layout, cards[i].$1, cards[i].$2)),
    for (var layout = 0; layout < 4; layout++)
      for (var i = 0; i < posters.length; i++)
        Template(
            '${posters[i].$1} ${layout + 1}',
            'بوسترات',
            () => _poster(i + layout, layout, posters[i].$1, posters[i].$2,
                posters[i].$3)),
  ];
}

class TemplatePreview extends StatelessWidget {
  const TemplatePreview(this.project, {super.key});
  final Project project;

  Widget _content(Layer l) {
    if (l.type == 'text') {
      return SizedBox(
        width: l.number('w'),
        child: Text(
          l.value,
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: FontManager.style(
            l.font,
            TextStyle(
              fontSize: 40,
              color: Color(l.color),
              fontWeight: FontWeight.values[l.weight ~/ 100 - 1],
            ),
          ),
        ),
      );
    }
    return CustomPaint(
      size: Size(l.number('w'), l.number('h')),
      painter: ShapePainter(
          l.value, Color(l.color), l.flag('filled'), l.number('thickness')),
    );
  }

  @override
  Widget build(BuildContext context) =>
      DesignSurface(child: _page(context));

  Widget _page(BuildContext context) {
    return FittedBox(
      child: SizedBox(
        width: project.w,
        height: project.h,
        child: ClipRect(
          child: Stack(
            children: [
              Positioned.fill(
                child: BackgroundView(
                  color: project.color,
                  gradient: project.gradient,
                  pattern: project.pattern,
                ),
              ),
              for (final l in project.layers)
                Positioned(
                  left: l.number('x'),
                  top: l.number('y'),
                  child: FractionalTranslation(
                    translation: const Offset(-0.5, -0.5),
                    child: Transform.scale(
                      scale: l.number('scale'),
                      child: Transform.rotate(
                        angle: l.number('rotation'),
                        child: _content(l),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
