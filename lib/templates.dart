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

// ───── قوالب إضافية للشعارات والسوشيال والمنشورات ─────

Project _logoCoffee() {
  final b = _Builder('شعار', square, 0xFFF6EDE3);
  b.shape('circle', 300, 235, 320, 320, 0xFF5C3A21);
  b.shape('ring', 300, 235, 360, 360, 0xFFC8963E);
  b.shape('drop', 300, 225, 140, 180, 0xFFF6EDE3);
  b.text('بُن الصباح', 300, 470, 62, 0xFF5C3A21, font: 'Rakkas');
  b.text('قهوة محمصة', 300, 545, 26, 0xFFC8963E);
  return b.project;
}

Project _logoBuild() {
  final b = _Builder('شعار', square, 0xFFFFFFFF);
  b.shape('rect', 210, 290, 80, 180, 0xFF1F2A44);
  b.shape('rect', 300, 245, 80, 270, 0xFFF59F00);
  b.shape('rect', 390, 270, 80, 220, 0xFF1F2A44);
  b.shape('line', 300, 395, 340, 16, 0xFF1F2A44, thickness: 8);
  b.text('البنيان', 300, 465, 68, 0xFF1F2A44, font: 'Changa');
  b.text('للمقاولات العامة', 300, 540, 26, 0xFFF59F00);
  return b.project;
}

Project _logoBeauty() {
  final b = _Builder('شعار', square, 0xFFFFF0F3);
  b.shape('petals', 300, 230, 320, 320, 0xFFE0607E);
  b.shape('circle', 300, 230, 130, 130, 0xFFFFF0F3);
  b.text('ر', 300, 220, 74, 0xFFA61E4D, font: 'Aref Ruqaa', width: 120);
  b.text('رونق', 300, 465, 76, 0xFFA61E4D, font: 'Aref Ruqaa');
  b.text('مركز تجميل', 300, 545, 26, 0xFFE0607E);
  return b.project;
}

Project _logoSchool() {
  final b = _Builder('شعار', square, 0xFF0B3558);
  b.shape('seal', 300, 240, 380, 380, 0xFFFFD43B);
  b.shape('circle', 300, 240, 280, 280, 0xFF0B3558);
  b.shape('star', 300, 175, 80, 80, 0xFFFFD43B);
  b.text('العلم\nنور', 300, 280, 48, 0xFFFFFFFF, width: 220);
  b.text('مدارس المستقبل', 300, 510, 48, 0xFFFFFFFF, font: 'Changa');
  return b.project;
}

Project _logoMedical() {
  final b = _Builder('شعار', square, 0xFFFFFFFF);
  b.shape('squircle', 300, 230, 300, 300, 0xFF0CA678);
  b.shape('plus', 300, 230, 180, 180, 0xFFFFFFFF);
  b.text('عيادة الشفاء', 300, 455, 58, 0xFF087F5B);
  b.text('رعاية تثق بها', 300, 535, 26, 0xFF495057, weight: 500);
  return b.project;
}

Project _logoStore() {
  final b = _Builder('شعار', square, 0xFF7048E8);
  b.shape('bag', 300, 235, 300, 320, 0xFFFFFFFF);
  b.shape('heart', 300, 265, 110, 100, 0xFFF03E3E);
  b.text('متجر الفرح', 300, 470, 62, 0xFFFFFFFF, font: 'Lalezar');
  b.text('تسوق بابتسامة', 300, 545, 26, 0xFFE5DBFF);
  return b.project;
}

Project _logoCrown() {
  final b = _Builder('شعار', square, 0xFF1A1A1A);
  b.shape('crown', 300, 180, 240, 170, 0xFFD4AF37);
  b.shape('line', 300, 300, 300, 12, 0xFFD4AF37, thickness: 3);
  b.text('الملكي', 300, 385, 92, 0xFFFFFFFF, font: 'Reem Kufi');
  b.shape('line', 300, 470, 300, 12, 0xFFD4AF37, thickness: 3);
  b.text('عطور وهدايا', 300, 520, 28, 0xFFD4AF37);
  return b.project;
}

Project _socialHiring() {
  final b = _Builder('قصة', story, 0xFF0B7285);
  b.shape('circle', 40, 40, 260, 260, 0xFF1098AD);
  b.shape('megaphone', 225, 190, 150, 140, 0xFFFFD43B);
  b.text('مطلوب\nموظفين', 225, 370, 66, _white, font: 'Lalezar', width: 400);
  b.shape('rounded', 225, 560, 380, 140, _white);
  b.text('دوام كامل أو جزئي\nالخبرة ميزة إضافية', 225, 560, 24, 0xFF0B3F47,
      width: 350);
  b.shape('pill', 225, 710, 320, 68, 0xFFFFD43B);
  b.text('أرسل سيرتك الذاتية', 225, 710, 24, 0xFF0B3F47, width: 300);
  return b.project;
}

Project _socialOpening() {
  final b = _Builder('قصة', story, 0xFFFFF4E6);
  b.shape('banner_arch', 225, 130, 390, 110, 0xFFD9480F);
  b.text('قريباً', 225, 130, 40, _white, width: 300);
  b.text('الافتتاح\nالكبير', 225, 330, 70, 0xFF5C2B0C,
      font: 'Rakkas', width: 420);
  b.shape('gift', 225, 510, 130, 130, 0xFFE8590C);
  b.text('يوم الجمعة · العاشرة صباحاً', 225, 640, 26, 0xFF5C2B0C, width: 420);
  b.text('هدايا لأول الحاضرين', 225, 710, 24, 0xFFD9480F, width: 420);
  return b.project;
}

Project _socialQuestion() {
  final b = _Builder('قصة', story, 0xFF5F3DC4);
  b.shape('bubble_round', 225, 270, 390, 300, _white);
  b.text('ما رأيك؟', 225, 245, 60, 0xFF3B1E8E, font: 'Lalezar', width: 330);
  b.text('اكتب سؤالك لمتابعيك هنا', 225, 460, 28, _white, width: 400);
  b.shape('pill', 225, 570, 340, 70, 0xFF7950F2);
  b.text('الخيار الأول', 225, 570, 28, _white, width: 320);
  b.shape('pill', 225, 660, 340, 70, 0xFF7950F2);
  b.text('الخيار الثاني', 225, 660, 28, _white, width: 320);
  return b.project;
}

Project _socialThanks() {
  final b = _Builder('قصة', story, 0xFF0B1020);
  b.shape('twinkle', 90, 110, 90, 90, 0xFFFFD43B);
  b.shape('sparkle', 370, 180, 60, 60, 0xFF74C0FC);
  b.shape('heart', 225, 270, 200, 180, 0xFFF06595);
  b.text('شكراً لكم', 225, 450, 70, _white, font: 'Aref Ruqaa', width: 420);
  b.text('وصلنا إلى', 225, 545, 28, 0xFF74C0FC, width: 420);
  b.text('10,000', 225, 630, 80, 0xFFFFD43B, font: 'Lalezar', width: 420);
  b.text('متابع', 225, 715, 28, _white, width: 420);
  return b.project;
}

Project _socialDelivery() {
  final b = _Builder('غلاف فيسبوك', const CanvasSize('غلاف فيسبوك', 820, 312),
      0xFFFFD43B);
  b.shape('circle', 140, 156, 240, 240, 0xFF212529);
  b.shape('bag', 140, 156, 120, 130, 0xFFFFD43B);
  b.text('توصيل سريع', 530, 100, 58, 0xFF212529,
      width: 500, font: 'Lalezar');
  b.text('لكل أحياء المدينة', 530, 180, 28, 0xFF212529, width: 500);
  b.shape('pill', 530, 250, 320, 56, 0xFF212529);
  b.text('اطلب: 0900000000', 530, 250, 22, _white, width: 300);
  return b.project;
}

Project _socialLive() {
  final b = _Builder('ثامنيل', const CanvasSize('ثامنيل يوتيوب', 640, 360),
      0xFF101828);
  b.shape('pill', 520, 60, 170, 56, 0xFFD92D20);
  b.text('مباشر', 520, 60, 28, _white, width: 150);
  b.text('لقاء خاص\nمع ضيف الأسبوع', 400, 180, 44, _white,
      width: 420, font: 'Changa');
  b.shape('circle', 100, 180, 150, 150, 0xFF2D7FF9);
  b.shape('play', 105, 180, 70, 70, _white);
  b.text('الليلة · التاسعة مساءً', 400, 305, 24, 0xFF74C0FC, width: 420);
  return b.project;
}

Project _socialBeforeAfter() {
  final b = _Builder('غلاف فيسبوك', const CanvasSize('غلاف فيسبوك', 820, 312),
      0xFFF8F9FA);
  b.shape('rect', 615, 156, 410, 312, 0xFF868E96);
  b.shape('rect', 205, 156, 410, 312, 0xFF2B8A3E);
  b.text('قبل', 615, 156, 72, _white, width: 300, font: 'Lalezar');
  b.text('بعد', 205, 156, 72, _white, width: 300, font: 'Lalezar');
  b.shape('circle', 410, 156, 80, 80, _white);
  b.shape('arrow_left', 410, 156, 46, 40, 0xFF212529);
  return b.project;
}

Project _postNewProduct() {
  final b = _Builder('منشور', square, 0xFF111111);
  b.shape('burst24', 300, 290, 380, 380, 0xFF2D2D2D);
  b.shape('circle', 300, 290, 270, 270, 0xFFD4AF37);
  b.text('صورة المنتج', 300, 290, 28, 0xFF111111, width: 220);
  b.text('جديدنا وصل', 300, 70, 56, _white, font: 'Lalezar');
  b.text('اسم المنتج وسعره', 300, 520, 30, 0xFFD4AF37);
  return b.project;
}

Project _postRamadan() {
  final b = _Builder('منشور', square, 0xFF10203F);
  b.shape('moon', 455, 130, 150, 150, 0xFFFFD43B);
  b.shape('star', 360, 90, 40, 40, 0xFFFFD43B);
  b.shape('star', 130, 160, 30, 30, 0xFFFFD43B);
  b.text('رمضان كريم', 300, 310, 78, 0xFFF6E27A, font: 'Aref Ruqaa');
  b.text('كل عام وأنتم بخير', 300, 420, 32, _white);
  b.shape('line', 300, 490, 260, 16, 0xFFFFD43B, thickness: 3);
  b.text('اسم مؤسستكم', 300, 540, 24, 0xFFBAC8FF);
  return b.project;
}

Project _postEid() {
  final b = _Builder('منشور', square, 0xFFF3FBF7);
  b.shape('arch', 300, 300, 440, 540, 0xFF0B6E4F);
  b.shape('sparkle', 300, 130, 80, 80, 0xFFFFD43B);
  b.text('عيد مبارك', 300, 280, 70, _white, font: 'Aref Ruqaa', width: 380);
  b.text('تقبل الله طاعتكم', 300, 390, 30, 0xFFFFE066, width: 380);
  b.text('أسرة المؤسسة', 300, 480, 22, _white, width: 380);
  return b.project;
}

Project _postCourse() {
  final b = _Builder('منشور', square, 0xFFFFFFFF);
  b.shape('rect', 300, 100, 600, 200, 0xFF1F3A93);
  b.text('دورة تدريبية', 300, 70, 52, _white, font: 'Changa');
  b.text('أساسيات التصميم', 300, 145, 30, 0xFFFFD43B);
  const facts = ['المدة: أربعة أسابيع', 'شهادة مشاركة', 'المقاعد محدودة'];
  for (var i = 0; i < facts.length; i++) {
    final y = 260.0 + i * 80;
    b.shape('check', 520, y, 46, 46, 0xFF2B8A3E);
    b.text(facts[i], 270, y, 30, 0xFF1F2A44, width: 400);
  }
  b.shape('pill', 300, 535, 360, 66, 0xFF1F3A93);
  b.text('سجل الآن: 0900000000', 300, 535, 24, _white, width: 340);
  return b.project;
}

Project _postCondolence() {
  final b = _Builder('منشور', square, 0xFF1F1F1F);
  b.shape('rect', 300, 300, 530, 530, 0xFFADB5BD, filled: false, thickness: 3);
  b.text('إنا لله وإنا إليه راجعون', 300, 160, 40, _white,
      font: 'Amiri', width: 490);
  b.shape('line', 300, 230, 240, 16, 0xFFADB5BD, thickness: 2);
  b.text('ننعى إليكم ببالغ الحزن', 300, 300, 26, 0xFFCED4DA, width: 490);
  b.text('اسم المرحوم', 300, 380, 46, _white, font: 'Amiri', width: 490);
  b.text('نسأل الله له الرحمة والمغفرة', 300, 470, 24, 0xFFCED4DA,
      width: 490);
  return b.project;
}

Project _postMorning() {
  final b = _Builder('منشور', square, 0xFFFFF3BF);
  b.shape('sun', 300, 170, 230, 230, 0xFFF59F00);
  b.shape('semicircle', 300, 530, 600, 180, 0xFF74B816);
  b.text('صباح الخير', 300, 350, 76, 0xFF5C3A00, font: 'Rakkas');
  b.text('يومكم مليء بالنجاح', 300, 430, 30, 0xFF5C3A00);
  return b.project;
}

Project _postQuestion() {
  final b = _Builder('منشور', square, 0xFFE64980);
  b.shape('bubble', 300, 260, 440, 340, _white);
  b.text('هل تعلم؟', 300, 200, 60, 0xFFA61E4D, font: 'Lalezar', width: 380);
  b.text('اكتب المعلومة هنا\nفي سطرين', 300, 300, 28, 0xFF343A40, width: 370);
  b.text('شاركها مع أصدقائك', 300, 520, 30, _white);
  return b.project;
}

final extraTemplates = <Template>[
  Template('شعار مقهى', 'شعارات', _logoCoffee),
  Template('شعار مقاولات', 'شعارات', _logoBuild),
  Template('شعار تجميل', 'شعارات', _logoBeauty),
  Template('شعار مدرسة', 'شعارات', _logoSchool),
  Template('شعار عيادة', 'شعارات', _logoMedical),
  Template('شعار متجر', 'شعارات', _logoStore),
  Template('شعار ملكي', 'شعارات', _logoCrown),
  Template('قصة وظائف', 'سوشيال', _socialHiring),
  Template('قصة افتتاح', 'سوشيال', _socialOpening),
  Template('قصة استطلاع رأي', 'سوشيال', _socialQuestion),
  Template('قصة شكر المتابعين', 'سوشيال', _socialThanks),
  Template('غلاف توصيل', 'سوشيال', _socialDelivery),
  Template('ثامنيل بث مباشر', 'سوشيال', _socialLive),
  Template('غلاف قبل وبعد', 'سوشيال', _socialBeforeAfter),
  Template('منشور منتج جديد', 'منشورات', _postNewProduct),
  Template('منشور رمضان', 'منشورات', _postRamadan),
  Template('منشور العيد', 'منشورات', _postEid),
  Template('منشور دورة', 'منشورات', _postCourse),
  Template('منشور نعي', 'منشورات', _postCondolence),
  Template('منشور صباح الخير', 'منشورات', _postMorning),
  Template('منشور هل تعلم', 'منشورات', _postQuestion),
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
    ...extraTemplates,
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
