import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'font_manager.dart';
import 'shapes.dart';

// مكتبة العناصر الجاهزة: كلها مرسومة داخل التطبيق بخلفية شفافة

class StockItem {
  const StockItem(this.name, this.aspect, this.paint);
  final String name;
  final double aspect; // العرض ÷ الارتفاع
  final void Function(Canvas canvas, Size size) paint;
}

const _gold = Color(0xFFD4AF37);
const _darkGold = Color(0xFF8E6E2F);

Paint _gradient(Size s, Color a, Color b) => Paint()
  ..shader = ui.Gradient.linear(Offset.zero, Offset(0, s.height), [a, b]);

Paint _line(Color color, double width) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeCap = StrokeCap.round;

void _label(Canvas canvas, Size s, String text, Color color,
    [double width = 0.7, double height = 0.5]) {
  final painter = TextPainter(
    text: TextSpan(
        text: text,
        style: FontManager.style(
            'Cairo',
            TextStyle(
                fontSize: s.height * height,
                fontWeight: FontWeight.w900,
                color: color))),
    textDirection: TextDirection.rtl,
  )..layout();
  final scale = min(1.0,
      min(s.width * width / painter.width, s.height * 0.8 / painter.height));
  canvas
    ..save()
    ..translate(s.width / 2, s.height / 2)
    ..scale(scale);
  painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
  canvas.restore();
}

StockItem _badge(String text, String shape, Color color, double aspect,
        [String? name]) =>
    StockItem(name ?? text, aspect, (c, s) {
      c.drawPath(shapePath(shape, s, s.shortestSide * 0.05),
          _gradient(s, color, Color.lerp(color, Colors.black, 0.35)!));
      _label(c, s, text, Colors.white, aspect > 2 ? 0.7 : 0.62,
          aspect > 2 ? 0.48 : 0.3);
    });

StockItem _stamp(String text, Color color) => StockItem('ختم $text', 1, (c, s) {
      final center = s.center(Offset.zero), r = s.width / 2;
      c
        ..drawCircle(center, r * 0.95, _line(color, r * 0.06))
        ..drawCircle(center, r * 0.78, _line(color, r * 0.025))
        ..save()
        ..translate(center.dx, center.dy)
        ..rotate(-0.25)
        ..translate(-center.dx, -center.dy);
      for (var i = 0; i < 24; i++) {
        final a = i * pi / 12;
        c.drawCircle(center + Offset(cos(a), sin(a)) * r * 0.865, r * 0.022,
            Paint()..color = color);
      }
      _label(c, s, text, color, 0.62, 0.22);
      c.restore();
    });

StockItem _shape(String name, String shape, Color a, Color b,
        [double aspect = 1]) =>
    StockItem(name, aspect, (c, s) {
      c.drawPath(
          shapePath(shape, s, s.shortestSide * 0.05), _gradient(s, a, b));
    });

StockItem _icon(String name, IconData icon, Color color) =>
    StockItem(name, 1, (c, s) {
      c.drawCircle(s.center(Offset.zero), s.width / 2,
          _gradient(s, color, Color.lerp(color, Colors.black, 0.3)!));
      final painter = TextPainter(
        text: TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(
                fontSize: s.width * 0.6,
                fontFamily: icon.fontFamily,
                package: icon.fontPackage,
                color: Colors.white)),
        textDirection: TextDirection.ltr,
      )..layout();
      painter.paint(
          c,
          s.center(Offset.zero) -
              Offset(painter.width / 2, painter.height / 2));
    });

StockItem _divider(String name, int style, Color color) =>
    StockItem(name, 10, (c, s) {
      final w = s.width, h = s.height, mid = h / 2;
      final thin = _line(color, h * 0.06), fill = Paint()..color = color;
      void diamond(double x, double r) => c.drawPath(
          Path()
            ..moveTo(x, mid - r)
            ..lineTo(x + r, mid)
            ..lineTo(x, mid + r)
            ..lineTo(x - r, mid)
            ..close(),
          fill);
      void sides([double gap = 0.1, double y = 0.5]) => c
        ..drawLine(Offset(h * 0.2, h * y), Offset(w * (0.5 - gap), h * y), thin)
        ..drawLine(
            Offset(w * (0.5 + gap), h * y), Offset(w - h * 0.2, h * y), thin);
      switch (style) {
        case 0:
          sides();
          diamond(w / 2, h * 0.38);
          diamond(w * 0.45, h * 0.18);
          diamond(w * 0.55, h * 0.18);
        case 1:
          sides(0.1, 0.35);
          sides(0.1, 0.65);
          c.drawCircle(Offset(w / 2, mid), h * 0.34, _line(color, h * 0.1));
        case 2:
          for (var i = -6; i <= 6; i++) {
            c.drawCircle(
                Offset(w / 2 + i * w * 0.07, mid), h * (0.3 - i.abs() * 0.035),
                fill);
          }
        case 3:
          final wave = Path()..moveTo(h * 0.2, mid);
          for (var x = h * 0.2; x <= w - h * 0.2; x += 2) {
            wave.lineTo(x, mid + sin(x / w * pi * 16) * h * 0.25);
          }
          c.drawPath(wave, _line(color, h * 0.1));
        case 4:
          sides(0.09);
          c.drawPath(
              shapePath('star', Size.square(h * 0.8), 2)
                  .shift(Offset(w / 2 - h * 0.4, h * 0.1)),
              fill);
        case 5:
          c.drawPath(
              Path()
                ..moveTo(0, mid)
                ..quadraticBezierTo(w / 2, h * 0.1, w, mid)
                ..quadraticBezierTo(w / 2, h * 0.9, 0, mid),
              fill);
        case 6:
          c.drawLine(Offset(0, h * 0.3), Offset(w, h * 0.3),
              _line(color, h * 0.2));
          c.drawLine(Offset(0, h * 0.72), Offset(w, h * 0.72), thin);
        default:
          sides(0.12);
          for (final d in [-1.0, 1.0]) {
            c.drawArc(
                Rect.fromCircle(
                    center: Offset(w / 2 + d * h * 0.45, mid), radius: h * 0.35),
                d < 0 ? 0 : pi,
                pi * 1.6,
                false,
                _line(color, h * 0.09));
          }
          diamond(w / 2, h * 0.2);
      }
    });

// زاوية لأعلى اليمين، وتقلب لبقية الزوايا
StockItem cornerOrnament(int style, Color color) =>
    StockItem('زاوية ${style + 1}', 1, (c, s) {
      final w = s.width;
      final bold = _line(color, w * 0.045), thin = _line(color, w * 0.015);
      final fill = Paint()..color = color;
      Offset p(double x, double y) => Offset(w - x * w, y * w);
      void angle(double inset, Paint paint, [double length = 0.95]) =>
          c.drawPath(
              Path()
                ..moveTo(p(length, inset).dx, p(length, inset).dy)
                ..lineTo(p(inset, inset).dx, p(inset, inset).dy)
                ..lineTo(p(inset, length).dx, p(inset, length).dy),
              paint);
      switch (style) {
        case 0:
          angle(0.05, bold);
          angle(0.14, thin, 0.7);
        case 1:
          angle(0.05, bold);
          c
            ..drawCircle(p(0.22, 0.22), w * 0.08, fill)
            ..drawCircle(p(0.42, 0.18), w * 0.045, fill)
            ..drawCircle(p(0.18, 0.42), w * 0.045, fill)
            ..drawCircle(p(0.58, 0.17), w * 0.025, fill)
            ..drawCircle(p(0.17, 0.58), w * 0.025, fill);
        case 2:
          for (var i = 1; i <= 4; i++) {
            c.drawArc(
                Rect.fromCircle(center: p(0.03, 0.03), radius: w * 0.2 * i),
                pi / 2,
                pi / 2,
                false,
                i.isOdd ? bold : thin);
          }
        default:
          angle(0.05, thin);
          c.drawPath(
              Path()
                ..moveTo(p(0.05, 0.05).dx, p(0.05, 0.05).dy)
                ..lineTo(p(0.6, 0.05).dx, p(0.6, 0.05).dy)
                ..quadraticBezierTo(p(0.15, 0.15).dx, p(0.15, 0.15).dy,
                    p(0.05, 0.6).dx, p(0.05, 0.6).dy)
                ..close(),
              fill);
          c.drawCircle(p(0.38, 0.38), w * 0.05, fill);
      }
    });

StockItem _frame(String name, int style, Color color) =>
    StockItem(name, 1, (c, s) {
      final r = Offset.zero & s, w = s.width;
      switch (style) {
        case 0:
          c.drawOval(r.deflate(w * 0.04), _line(color, w * 0.06));
        case 1:
          c.drawOval(r.deflate(w * 0.03), _line(color, w * 0.03));
          c.drawOval(r.deflate(w * 0.1), _line(color, w * 0.015));
        case 2:
          c.drawRRect(
              RRect.fromRectAndRadius(
                  r.deflate(w * 0.04), Radius.circular(w * 0.12)),
              _line(color, w * 0.06));
        case 3:
          c.drawRect(r.deflate(w * 0.03), _line(color, w * 0.045));
          c.drawRect(r.deflate(w * 0.09), _line(color, w * 0.012));
        default:
          c.drawPath(
              Path.combine(
                  PathOperation.difference,
                  Path()..addRect(r),
                  Path()
                    ..addRect(Rect.fromLTRB(
                        w * 0.06, w * 0.06, w * 0.94, s.height * 0.8))),
              Paint()..color = color);
      }
    });

const _red = Color(0xFFC0392B);
const _green = Color(0xFF13803A);
const _blue = Color(0xFF0F52D9);
const _navy = Color(0xFF0B2A6F);
const _orange = Color(0xFFE67E22);
const _purple = Color(0xFF6A1FD0);
const _teal = Color(0xFF0F7C8C);
const _ink = Color(0xFF17233D);

const _iconGroups = <String, (Color, Map<String, IconData>)>{
  'تواصل': (
    _blue,
    {
      'هاتف': Icons.call,
      'بريد': Icons.email,
      'موقع': Icons.location_on,
      'إنترنت': Icons.language,
      'محادثة': Icons.chat,
      'مشاركة': Icons.share,
      'واي فاي': Icons.wifi,
      'العالم': Icons.public,
      'كاميرا': Icons.photo_camera,
      'ميكروفون': Icons.mic,
      'فيديو': Icons.videocam,
      'راديو': Icons.radio,
      'تلفزيون': Icons.tv,
      'إرسال': Icons.send,
    }
  ),
  'رياضة': (
    _green,
    {
      'كرة قدم': Icons.sports_soccer,
      'كرة سلة': Icons.sports_basketball,
      'تنس': Icons.sports_tennis,
      'كأس': Icons.emoji_events,
      'جري': Icons.directions_run,
      'سباحة': Icons.pool,
      'كرة طائرة': Icons.sports_volleyball,
      'لياقة': Icons.fitness_center,
      'دراجة': Icons.directions_bike,
      'ملاكمة': Icons.sports_mma,
      'يد': Icons.sports_handball,
      'صفارة': Icons.sports,
    }
  ),
  'اقتصاد': (
    _teal,
    {
      'صعود': Icons.trending_up,
      'هبوط': Icons.trending_down,
      'نقود': Icons.attach_money,
      'مصرف': Icons.account_balance,
      'تسوق': Icons.shopping_cart,
      'نسب': Icons.pie_chart,
      'أعمدة بيانية': Icons.bar_chart,
      'ادخار': Icons.savings,
      'متجر': Icons.store,
      'بطاقة': Icons.credit_card,
      'مصنع': Icons.factory,
      'زراعة': Icons.agriculture,
    }
  ),
  'تعليم وصحة': (
    _purple,
    {
      'مدرسة': Icons.school,
      'كتاب': Icons.menu_book,
      'مستشفى': Icons.local_hospital,
      'إسعاف': Icons.medical_services,
      'قلب': Icons.favorite,
      'علوم': Icons.science,
      'لقاح': Icons.vaccines,
      'قلم': Icons.edit,
      'تخرج': Icons.workspace_premium,
      'حاسبة': Icons.calculate,
      'صحة نفسية': Icons.spa,
      'تبرع': Icons.volunteer_activism,
    }
  ),
  'مواصلات وطقس': (
    _orange,
    {
      'طائرة': Icons.flight,
      'سيارة': Icons.directions_car,
      'شاحنة': Icons.local_shipping,
      'حافلة': Icons.directions_bus,
      'شمس': Icons.wb_sunny,
      'سحاب': Icons.cloud,
      'مطر': Icons.water_drop,
      'عاصفة': Icons.thunderstorm,
      'قطار': Icons.train,
      'سفينة': Icons.directions_boat,
      'ليل': Icons.nightlight,
      'حرارة': Icons.thermostat,
    }
  ),
};

final stockElements = <String, List<StockItem>>{
  'شارات الأخبار': [
    _badge('عاجل', 'ribbon_ends', _red, 3),
    _badge('مباشر', 'pill', _red, 2.8),
    _badge('حصري', 'burst', _orange, 1),
    _badge('جديد', 'seal', _green, 1),
    _badge('مهم', 'tag', _purple, 2.4),
    _badge('تنويه', 'bubble', _blue, 1.6),
    _badge('إعلان', 'ticket', _darkGold, 2.4),
    _badge('خاص', 'shield', _navy, 1),
    _badge('عرض', 'burst24', _red, 1),
    _badge('شكر وتقدير', 'ribbon', _darkGold, 3),
    _badge('بث مباشر', 'banner_slant', _red, 3),
    _badge('تغطية خاصة', 'hex_flat', _navy, 3.2),
    _badge('الآن', 'squircle', _orange, 1),
    _badge('مؤكد', 'star_circle', _green, 1, 'وسام مؤكد'),
    _badge('قريباً', 'banner_arch', _teal, 2.6),
    _badge('مجاناً', 'wavy_circle', _purple, 1),
  ],
  'أشرطة العناوين': [
    for (final (i, t) in [
      'أخبار', 'رياضة', 'اقتصاد', 'ثقافة', 'مقالات', 'منوعات', 'محليات',
      'عالمية', 'تحقيقات', 'إعلانات'
    ].indexed)
      _badge(
          t,
          const ['parallelogram', 'chevron', 'cut_corners', 'hex_flat',
              'banner_wave'][i % 5],
          const [_navy, _green, _teal, _purple, _red][i % 5],
          4.5,
          'شريط $t'),
  ],
  'أختام': [
    _stamp('معتمد', _green),
    _stamp('سري', _red),
    _stamp('عاجل', _red),
    _stamp('نسخة أصلية', _navy),
    _stamp('مجاز', _blue),
    _stamp('منتهي', _ink),
    _stamp('مدفوع', _green),
    _stamp('مرفوض', _red),
    _stamp('عرض خاص', _orange),
    _stamp('أصلي', _darkGold),
    _stamp('هام جداً', _red),
    _stamp('تمت المراجعة', _purple),
  ],
  'فقاعات وتعليقات': [
    for (final (name, shape, color) in const [
      ('فقاعة', 'bubble', _blue),
      ('فقاعة دائرية', 'bubble_round', _green),
      ('فقاعة بيضاوية', 'bubble_oval', _orange),
      ('فقاعة يسار', 'bubble_left', _purple),
      ('تفكير', 'bubble_thought', _teal),
      ('صيحة', 'bubble_burst', _red),
      ('سحابة', 'cloud', _navy),
      ('فقاعة مربعة', 'bubble_square', _blue),
      ('فقاعة يمين', 'bubble_right', _green),
      ('فقاعة اقتباس', 'bubble_quote', _purple),
    ])
      _shape(name, shape, color, Color.lerp(color, Colors.white, 0.35)!, 1.4),
  ],
  'نجوم ولمعات': [
    for (final (name, shape) in const [
      ('لمعة', 'sparkle'),
      ('نجمة رباعية', 'star4'),
      ('نجمة', 'star'),
      ('نجمة سداسية', 'star6'),
      ('نجمة ثمانية', 'star8'),
      ('انفجار', 'burst'),
      ('شمس', 'sun'),
      ('ختم مسنن', 'seal'),
      ('تاج', 'crown'),
      ('نجمة 16', 'star16'),
      ('لمعتان', 'twinkle'),
      ('بتلات', 'petals'),
      ('وسام', 'ribbon_award'),
      ('جوهرة', 'gem'),
    ])
      _shape(name, shape, const Color(0xFFF6E27A), _darkGold),
  ],
  'أسهم': [
    for (final (name, shape) in const [
      ('سهم يمين', 'arrow'),
      ('سهم يسار', 'arrow_left'),
      ('سهم مزدوج', 'arrow_both'),
      ('سهم منحني', 'arrow_bent'),
      ('سهم مشقوق', 'arrow_notched'),
      ('سهم خماسي', 'arrow_pentagon'),
      ('شيفرون', 'chevrons'),
      ('شيفرون ثلاثي', 'chevrons3'),
      ('سهم مقوس', 'arrow_curve'),
      ('سهم بذيل', 'arrow_tail'),
      ('رأس سهم', 'arrow_triangle'),
      ('صعود مزدوج', 'arrow_double_up'),
    ])
      _shape(name, shape, _red, const Color(0xFF7F0000), 1.6),
  ],
  'فواصل': [
    for (final (i, name) in const [
      'فاصل معين', 'فاصل حلقة', 'فاصل نقاط', 'فاصل موجة', 'فاصل نجمة',
      'فاصل انسيابي', 'خط مزدوج', 'فاصل زخرفي'
    ].indexed)
      _divider(name, i, _ink),
    _divider('فاصل ذهبي', 0, _gold),
    _divider('موجة زرقاء', 3, _blue),
    _divider('فاصل أحمر', 4, _red),
    _divider('فاصل أخضر', 2, _green),
    _divider('حلقة ذهبية', 1, _gold),
    _divider('انسيابي ذهبي', 5, _gold),
  ],
  'زوايا': [
    for (var i = 0; i < 4; i++) cornerOrnament(i, _ink),
    for (var i = 0; i < 4; i++) cornerOrnament(i, _gold),
    for (var i = 0; i < 4; i++) cornerOrnament(i, _blue),
  ],
  'إطارات صور': [
    _frame('إطار دائري', 0, _ink),
    _frame('دائرتان ذهبيتان', 1, _gold),
    _frame('إطار ناعم', 2, _blue),
    _frame('إطار مزدوج', 3, _ink),
    _frame('إطار ذهبي', 3, _gold),
    _frame('بولارويد', 4, const Color(0xFFF5F0E1)),
    _frame('دائرة حمراء', 0, _red),
    _frame('إطار أخضر', 2, _green),
    _frame('مزدوج أزرق', 3, _blue),
    _frame('دائرتان', 1, _ink),
  ],
  'أسعار وعروض': [
    _badge('خصم ٥٠٪', 'burst', _red, 1),
    _badge('خصم ٢٥٪', 'seal', _orange, 1),
    _badge('تخفيضات', 'ribbon_ends', _red, 3),
    _badge('السعر', 'tag', _blue, 2.4),
    _badge('توصيل مجاني', 'pill', _green, 3.2),
    _badge('الكمية محدودة', 'banner_wave', _purple, 3.4),
    _badge('اطلب الآن', 'chevron', _orange, 3),
    _badge('هدية', 'burst24', _teal, 1),
  ],
  'سوشيال': [
    _badge('تابعنا', 'pill', _blue, 2.8),
    _badge('اشترك', 'pill', _red, 2.8),
    _badge('شارك', 'bubble', _green, 1.8),
    _badge('اسحب للأعلى', 'banner_arch', _purple, 2.6),
    _badge('رأيك؟', 'bubble_thought', _teal, 1.4),
    _badge('سؤال اليوم', 'bubble_square', _navy, 1.8),
    _icon('إعجاب', Icons.thumb_up, _blue),
    _icon('تعليق', Icons.mode_comment, _teal),
    _icon('حفظ', Icons.bookmark, _orange),
    _icon('تنبيه', Icons.notifications_active, _red),
    _icon('رابط', Icons.link, _purple),
    _icon('تشغيل', Icons.play_arrow, _red),
  ],
  for (final g in _iconGroups.entries)
    g.key: [
      for (final i in g.value.$2.entries) _icon(i.key, i.value, g.value.$1),
    ],
};

// يرسم العنصر صورة PNG شفافة
Future<Uint8List> renderStock(StockItem item) async {
  final size = item.aspect >= 1
      ? Size(900, 900 / item.aspect)
      : Size(900 * item.aspect, 900);
  final recorder = ui.PictureRecorder();
  item.paint(Canvas(recorder), size);
  final picture = recorder.endRecording();
  final image =
      await picture.toImage(size.width.round(), size.height.round());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  image.dispose();
  return data!.buffer.asUint8List();
}
