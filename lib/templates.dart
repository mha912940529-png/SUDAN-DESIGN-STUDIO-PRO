import 'dart:math';

import 'package:flutter/material.dart';

import 'background_manager.dart';
import 'editor_engine.dart';
import 'font_manager.dart';
import 'shapes.dart';
import 'tools_data.dart';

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
  Widget build(BuildContext context) {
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
