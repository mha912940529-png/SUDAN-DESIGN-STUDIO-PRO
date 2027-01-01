import 'package:sudan_design_studio/stock_elements.dart';
import 'package:sudan_design_studio/shadow.dart';
import 'package:flutter/services.dart';
import 'package:sudan_design_studio/wrap_icon.dart';
import 'package:sudan_design_studio/fade.dart';
import 'package:sudan_design_studio/kashida.dart';
import 'package:sudan_design_studio/smart_cutout.dart';
import 'package:sudan_design_studio/element_library.dart';
import 'package:sudan_design_studio/eyedropper.dart';
import 'package:sudan_design_studio/template_io.dart';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show PictureRecorder;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/showcase/banner.dart';
import 'package:sudan_design_studio/ad_backgrounds.dart';
import 'package:sudan_design_studio/color_studio.dart';
import 'package:sudan_design_studio/contour.dart';
import 'package:sudan_design_studio/editor_engine.dart';
import 'package:sudan_design_studio/export_sheet.dart';
import 'package:sudan_design_studio/library.dart';
import 'package:sudan_design_studio/main.dart' show HomeScreen;
import 'package:sudan_design_studio/newspaper_arrange.dart';
import 'package:sudan_design_studio/newspaper_flow.dart';
import 'package:sudan_design_studio/newspaper_hub.dart';
import 'package:sudan_design_studio/newspaper_info.dart';
import 'package:sudan_design_studio/newspaper_layout.dart';
import 'package:sudan_design_studio/newspaper_model.dart';
import 'package:sudan_design_studio/newspaper_painters.dart';
import 'package:sudan_design_studio/newspaper_studio.dart';
import 'package:sudan_design_studio/paper_templates.dart';
import 'package:sudan_design_studio/photo_ops.dart';
import 'package:sudan_design_studio/photo_render.dart';
import 'package:sudan_design_studio/photo_studio.dart';
import 'package:sudan_design_studio/settings_screen.dart';
import 'package:sudan_design_studio/shapes.dart';
import 'package:sudan_design_studio/templates.dart';
import 'package:sudan_design_studio/tools_data.dart';

import 'studio_helpers.dart';

Future<String> draft() async =>
    (await SharedPreferences.getInstance()).getString('paper_draft') ?? '';

Future<void> open(WidgetTester tester,
    [Size screen = const Size(900, 420)]) async {
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(
    home: Directionality(
        textDirection: TextDirection.rtl, child: NewspaperStudio()),
  ));
  await tester.pumpAndSettle();
}

// يفتح قسم الأدوات السفلي ثم يضغط الأداة
Future<void> tool(WidgetTester tester, String category, String label) async {
  if (find.text(label).evaluate().isEmpty) {
    await closeSection(tester);
    await pressOn(tester, find.text(category));
    await revealTool(tester, find.text(label));
  }
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

Future<void> addText(WidgetTester tester, String text) async {
  await closeSection(tester);
  await pressOn(tester, find.text('النصوص'));
  await revealTool(tester, find.text('فقرة'));
  await tester.ensureVisible(find.text('فقرة'));
  await tester.tap(find.text('فقرة'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.text('موافق'));
  await tester.pumpAndSettle();
  // نغلق القسم حتى تعود مساحة العمل
  await closeSection(tester);
}

void main() {
  // البنر المتحرك يُختبر في banner_test، ويُوقف هنا حتى تستقر الشاشة
  HomeShowcase.autoPlay = false;
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('النموذج: إضافة وتراجع وإعادة', () {
    final doc = NewsDoc()..addAll([textBox(0, 0, 100, 50, 'خبر')]);
    expect(doc.items.length, 1);
    doc.undo();
    expect(doc.items, isEmpty);
    doc.redo();
    expect(doc.items.length, 1);
  });

  test('النموذج: النسخ مستقل والترتيب يعمل', () {
    final doc = NewsDoc()..addAll([textBox(0, 0, 100, 50, 'أصل')]);
    final first = doc.items.first as Json;
    final copy = doc.duplicate(first);
    copy['text'] = 'نسخة';
    expect(first['text'], 'أصل');
    doc.order(copy, 0);
    expect(identical(doc.items.first, copy), isTrue);
  });

  test('النموذج: الصفحات', () {
    final doc = NewsDoc()..addAll([textBox(0, 0, 100, 50, 'أولى')]);
    doc.addPage();
    expect(doc.pages.length, 2);
    expect(doc.page, 1);
    doc.movePage(1, 0);
    expect(doc.page, 0);
    expect(doc.items, isEmpty);
    doc.duplicatePage();
    expect(doc.pages.length, 3);
    doc.removePage();
    expect(doc.pages.length, 2);
  });

  test('النموذج: الحفظ وإعادة الفتح', () {
    final doc = NewsDoc()..addAll([textBox(5, 6, 100, 50, 'محفوظ')]);
    doc.setSize('A3', 297, 420);
    final other = NewsDoc()..load(doc.encode());
    expect(other.encode(), doc.encode());
  });

  test('الأعمدة لا تفقد أي كلمة', () {
    final parts = splitColumns('أ ب ت ث ج ح خ', 3);
    expect(parts.length, 3);
    expect(parts.join(' ').trim(), 'أ ب ت ث ج ح خ');
  });

  test('التفاف النص: السطر ينقسم حول الصورة', () {
    final parts =
        lineSegments([const Rect.fromLTWH(40, 0, 20, 30)], 10, 15, 100);
    expect(parts, [(60.0, 100.0), (0.0, 40.0)]);
    expect(lineSegments([const Rect.fromLTWH(40, 0, 20, 30)], 40, 15, 100),
        [(0.0, 100.0)]);
  });

  testWidgets('الواجهة: تظهر على شاشة أفقية دون تجاوز', (tester) async {
    await open(tester);
    expect(find.text('النصوص'), findsOneWidget);
    expect(find.text('خصائص الصفحة'), findsOneWidget);
    expect(find.text('الصفحات'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('الأدوات: نص ثم تراجع ثم إعادة', (tester) async {
    await open(tester);
    await addText(tester, 'خبر عاجل');
    expect(await draft(), contains('خبر عاجل'));
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(await draft(), isNot(contains('خبر عاجل')));
    await tester.tap(find.text('إعادة'));
    await tester.pumpAndSettle();
    expect(await draft(), contains('خبر عاجل'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('الأدوات: استعادة آخر مشروع', (tester) async {
    final doc = NewsDoc()..addAll([textBox(0, 0, 100, 50, 'سابق')]);
    doc.addPage();
    SharedPreferences.setMockInitialValues({'paper_draft': doc.encode()});
    await open(tester);
    expect(find.text('1 / 2'), findsOneWidget);
  });

  testWidgets('الأدوات: إضافة صفحة', (tester) async {
    await open(tester);
    await tool(tester, 'الصفحات', 'صفحة جديدة');
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
  });

  testWidgets('الواجهة: الوضع الطولي دون تجاوز', (tester) async {
    await open(tester, const Size(400, 840));
    expect(find.text('النصوص'), findsOneWidget);
    await tester.tap(find.byTooltip('الخصائص'));
    await tester.pumpAndSettle();
    expect(find.text('خصائص الصفحة'), findsOneWidget);
    // سهم الرجوع يغلق الخصائص ويعيد الأقسام
    await tester.tap(find.byTooltip('رجوع للأقسام'));
    await tester.pumpAndSettle();
    await addText(tester, 'طولي');
    expect(await draft(), contains('طولي'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('أوامر القسم شبكة مثل الأقسام مع زر رجوع', (tester) async {
    await open(tester, const Size(400, 840));
    await tester.tap(find.text('الصور'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('command-grid')), findsOneWidget);
    // خمسة في الصف، والصف الثاني تحت الأول
    final first = tester.getCenter(find.text('إضافة صورة'));
    final next = tester.getCenter(find.text('صورة بقناع'));
    expect(next.dy, moreOrLessEquals(first.dy, epsilon: 1));
    expect(find.text('الصفحات'), findsNothing);
    await tester.tap(find.byTooltip('رجوع للأقسام'));
    await tester.pumpAndSettle();
    expect(find.text('الصفحات'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('كل الأشكال والبراويز والخلفيات ترسم دون خطأ', (tester) async {
    void draw(CustomPainter painter) {
      final recorder = PictureRecorder();
      painter.paint(Canvas(recorder), const Size(200, 140));
      recorder.endRecording().dispose();
    }

    for (final group in shapeGroups.values) {
      for (final type in group.keys) {
        final path = shapePath(type, const Size(200, 140), 3);
        expect(path.getBounds().isEmpty, isFalse, reason: type);
        draw(ShapePainter(type, Colors.black, true, 3));
      }
    }
    for (final frame in const [
      'thin', 'thick', 'double_thin', 'inset', 'corners', 'corner_round',
      'scallop_frame', 'dotted_frame', 'dash_dot_frame', 'film', 'stamp',
      'news', 'shadow_box', 'silver', 'copper', 'sudan', 'zigzag_frame',
      'wave_frame', 'tab', 'notch', 'stars', 'mourning',
    ]) {
      draw(FramePainter(frame, Colors.black, 6));
    }
    expect(adBackgrounds.length, 20);
    for (var i = 0; i < adBackgrounds.length; i++) {
      draw(AdBackdropPainter(i, Colors.white, Colors.red));
    }
    expect(tester.takeException(), isNull);
  });

  test('تغيير الحجم يثبت الطرف المقابل', () {
    final e = textBox(0, 0, 100, 50, 'نص', size: 20);
    resizeElement(e, -1, 0, const Offset(-10, 0));
    expect([num_(e, 'x'), num_(e, 'w')], [-10, 110]);
    final r = textBox(0, 0, 100, 50, 'نص')..['angle'] = 90;
    resizeElement(r, 1, 0, const Offset(10, 0));
    expect(num_(r, 'x'), closeTo(-5, 0.001));
    expect(num_(r, 'y'), closeTo(5, 0.001));
    final s = textBox(0, 0, 100, 50, 'نص', size: 20);
    resizeElement(s, 1, 1, const Offset(50, 0), scaleText: true);
    expect([num_(s, 'size'), num_(s, 'w'), num_(s, 'h')], [30, 150, 75]);
  });

  testWidgets('عنصر بتدرج واختفاء ومقابض دون أخطاء', (tester) async {
    final text = textBox(40, 40, 300, 100, 'عنوان متدرج', size: 30)
      ..addAll({
        'gradient': true,
        'color2': 0xFF2D7FF9,
        'fade': 0.5,
        'outline': 2.0,
        'stretch': 1.4,
        'angle': 15,
      });
    final doc = NewsDoc()..addAll([text]);
    SharedPreferences.setMockInitialValues({'paper_draft': doc.encode()});
    await open(tester, const Size(400, 840));
    await tester.tap(find.byTooltip('الخصائص'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('طبقات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عنوان متدرج').first);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.rotate_right), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('تقسيم النص يحافظ على الفقرات ولا يفقد كلمة', () {
    expect(splitAfter('أ ب\nج د', 2), ('أ ب', 'ج د'));
    expect(splitAfter('أ ب', 5), ('أ ب', ''));
    expect(countWords('أ  ب\n\nج'), 3);
  });

  testWidgets('النص يتدفق من العمود الأيمن إلى الأيسر', (tester) async {
    final flow = FlowPainter(
      text: List.filled(200, 'خبر').join(' '),
      style: const TextStyle(fontSize: 10),
      align: 'justify',
      lineHeight: 15,
      obstacles: const [],
      showOverflow: false,
      columns: 2,
    ).layout(const Size(400, 90));
    expect(flow.overflow, isTrue);
    expect(flow.words.first.$2.dx, greaterThan(200));
    expect(flow.words.last.$2.dx, lessThan(200));
    expect(flow.words.last.$2.dy, lessThan(90));
  });

  testWidgets('الكلمات لا تدخل مكان الصورة', (tester) async {
    const image = Rect.fromLTWH(100, 0, 100, 60);
    final flow = FlowPainter(
      text: List.filled(60, 'خبر').join(' '),
      style: const TextStyle(fontSize: 10),
      align: 'justify',
      lineHeight: 15,
      obstacles: const [image],
      showOverflow: false,
    ).layout(const Size(300, 200));
    for (final (word, at) in flow.words) {
      expect((at & word.size).deflate(0.5).overlaps(image), isFalse);
    }
  });

  testWidgets('النص الزائد يكمل في صفحات جديدة', (tester) async {
    final text = List.generate(900, (i) => 'كلمة$i').join(' ');
    final doc = NewsDoc()..addAll([textBox(24, 24, 500, 300, text)]);
    final added = doc.pour(doc.items.first as Json, fittedWords);
    expect(added, greaterThan(0));
    final parts = [
      for (final page in doc.pages)
        ((page as List).first as Json)['text'] as String,
    ];
    expect(parts.join(' '), text);
    doc.undo();
    expect(doc.pages.length, 1);
  });

  test('البحث العربي يتجاهل الهمزات والتشكيل', () {
    expect(matchesQuery('اسنان', ['طبيب أسنان']), isTrue);
    expect(matchesQuery('مُحاميه', ['محامية وموثقة']), isTrue);
    expect(matchesQuery('طبيب مهندس', ['طبيب أسنان']), isFalse);
    expect(searchBackgrounds('ورق'), isNotEmpty);
    expect(searchElements('دائره'), isNotEmpty);
  });

  test('المكتبة: أعداد القوالب حقيقية ومعرفاتها غير مكررة', () {
    final all = buildTemplates();
    expect(all.map((t) => t.name).toSet().length, all.length);
    var total = 0;
    for (final s in librarySections) {
      total += templatesOf(all, s.id).length;
    }
    expect(total, all.length);
  });

  test('المفضلة والاستخدام تبقى بعد إعادة الفتح', () async {
    final store = LibraryStore.instance;
    await store.load();
    await store.toggle('b:1');
    await store.used('t:أ');
    await store.used('t:ب');
    await store.used('t:ب');
    await store.load();
    expect(store.favorites, contains('b:1'));
    expect(store.mostUsed('t:').first, 't:ب');
    expect(store.recent.first, 't:ب');
    await store.toggle('b:1');
    await store.load();
    expect(store.favorites, isEmpty);
  });

  testWidgets('الرئيسية: تظهر على هاتف طولي دون تجاوز', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await LibraryStore.instance.load();
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
          textDirection: TextDirection.rtl, child: HomeScreen()),
    ));
    await tester.pumpAndSettle();
    for (var i = 0; i < 8; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('المكتبة: المفضلة تعمل والأقسام تظهر', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await LibraryStore.instance.load();
    final all = buildTemplates();
    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          body: LibraryScreen(
              templates: all, onOpen: (_) async {}, onBlank: (_) {}),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    final heart = find.byKey(ValueKey('fav-t:${all.first.name}'));
    await tester.ensureVisible(heart);
    await tester.pumpAndSettle();
    await tester.tap(heart);
    await tester.pumpAndSettle();
    expect(LibraryStore.instance.favorites, contains('t:${all.first.name}'));
    expect(tester.takeException(), isNull);
  });

  test('شكل الصورة الشفافة يضيق عن مربعها', () {
    // مربع معتم في وسط صورة شفافة
    final rgba = Uint8List(100 * 100 * 4);
    for (var y = 30; y < 70; y++) {
      for (var x = 40; x < 60; x++) {
        rgba[(y * 100 + x) * 4 + 3] = 255;
      }
    }
    final contour = contourFromRgba(rgba, 100, 100)!;
    final rects = contour.rects(const Size(200, 200));
    expect(rects.first.top, closeTo(60, 6));
    expect(rects.first.left, closeTo(80, 3));
    expect(rects.first.right, closeTo(120, 3));
    // صورة معتمة بالكامل تبقى بمربعها
    final solid = Uint8List(10 * 10 * 4)..fillRange(0, 400, 255);
    expect(contourFromRgba(solid, 10, 10), isNull);
  });

  test('النص يقترب من شكل الصورة فيتسع لكلمات أكثر', () {
    final text = textBox(0, 0, 400, 200, List.filled(600, 'كلمة').join(' '));
    final picture =
        box('image', 100, 0, 200, 200, {'path': 'شكل', 'fit': 'cover'});
    contourCache['شكل'] = Contour(1, List.filled(10, (0.4, 0.6)));
    final tight = fittedWords(text, [text, picture]);
    picture['tight'] = false;
    expect(tight, greaterThan(fittedWords(text, [text, picture])));
    contourCache.remove('شكل');
  });

  test('إزالة الخلفية البيضاء تبقي الشكل وتحذف المحيط', () {
    final source = img.Image(width: 20, height: 20);
    img.fill(source, color: img.ColorRgb8(255, 255, 255));
    img.fillRect(source,
        x1: 5, y1: 5, x2: 14, y2: 14, color: img.ColorRgb8(200, 0, 0));
    final out =
        img.decodePng(removeWhiteBackground(img.encodePng(source))!)!;
    expect(out.getPixel(0, 0).a, 0);
    expect(out.getPixel(10, 10).a, 255);
  });

  testWidgets('أقسام الأدوات تعمل: قلب وحجم الخط وشفافية', (tester) async {
    await open(tester, const Size(400, 840));
    await addText(tester, 'خبر');
    await tool(tester, 'تعديل', 'قلب أفقي');
    expect(await draft(), contains('"flipX":true'));
    await tool(tester, 'الخط', 'خط أكبر');
    expect(await draft(), contains('"size":15'));
    await tool(tester, 'تعديل', 'شفافية');
    await tester.tap(find.text('60%'));
    await tester.pumpAndSettle();
    expect(await draft(), contains('"opacity":0.6'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('المحرر: الأقسام كلها ظاهرة ومساحة التصميم كبيرة',
      (tester) async {
    await open(tester, const Size(400, 840));
    final canvas = find.byType(InteractiveViewer);
    expect(tester.getSize(canvas).width, 400);
    expect(tester.getSize(canvas).height, greaterThan(500));
    for (final label in [
      'النصوص', 'الخط', 'الصور', 'الأشكال', 'الزخارف', 'الألوان', 'الترتيب',
      'تعديل', 'العرض', 'الصفحات'
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
      await pressOn(tester, find.text(label));
      expect(find.byKey(const ValueKey('tools')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: label);
      await pressOn(tester, find.byTooltip('رجوع للأقسام'));
    }
    await tool(tester, 'العرض', 'ملء الشاشة');
    expect(find.text('الصفحات'), findsNothing);
    expect(tester.getSize(canvas).height, greaterThan(650));
    await tester.tap(find.byTooltip('ملء الشاشة'));
    await tester.pumpAndSettle();
    expect(find.text('الصفحات'), findsOneWidget);
    await tool(tester, 'الصفحات', 'عرض المصغرات');
    expect(find.text('صفحة 1'), findsOneWidget);
  });

  test('القوالب الجديدة: كل الأشكال موجودة والنصوص داخل التصميم', () {
    expect(newTemplates.length, 20);
    for (final t in newTemplates) {
      final project = t.create();
      expect(project.layers, isNotEmpty, reason: t.name);
      for (final layer in project.layers) {
        expect(layer.number('x'), inInclusiveRange(0, project.w),
            reason: t.name);
        expect(layer.number('y'), inInclusiveRange(0, project.h),
            reason: t.name);
        if (layer.type == 'shape') {
          expect(
              shapeGroups.values.any((g) => g.containsKey(layer.value)), isTrue,
              reason: '${t.name}: ${layer.value}');
        }
      }
    }
    for (final s in ['posts', 'social', 'logos']) {
      expect(templatesOf(buildTemplates(), s).length, 12, reason: s);
    }
    expect(templatesOf(buildTemplates(), 'books').length, 5);
  });

  testWidgets('محرر التصميم: الأدوات مقسمة وتعمل على هاتف طولي', (tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: EditorScreen(project: Project.blank('تجربة', square)),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('برواز'), findsOneWidget);
    expect(find.text('سمك'), findsNothing);
    await tester.tap(find.text('النص'));
    await tester.pumpAndSettle();
    expect(find.text('سمك'), findsOneWidget);
    await tester.tap(find.text('العنصر'));
    await tester.pumpAndSettle();
    expect(find.text('للأمام'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('البروفايل: يتحقق من البريد ويحفظ', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
          textDirection: TextDirection.rtl,
          child: ProfileScreen(profile: Profile())),
    ));
    await tester.enterText(find.byType(TextFormField).at(0), 'مصمم');
    await tester.enterText(find.byType(TextFormField).at(1), 'خطأ');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(find.text('البريد غير صحيح'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), 'a@b.com');
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    final saved = await Profile.load();
    expect([saved.name, saved.email], ['مصمم', 'a@b.com']);
  });

  testWidgets('سمك الخط: اختيار رفيع يحفظ في المشروع', (tester) async {
    final doc = NewsDoc()..addAll([textBox(40, 40, 300, 100, 'نص السمك')]);
    SharedPreferences.setMockInitialValues({'paper_draft': doc.encode()});
    await open(tester, const Size(900, 700));
    await tester.tap(find.text('طبقات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('نص السمك').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('نص').first);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('رفيع'), 80,
        scrollable: find
            .descendant(
                of: find.byKey(const ValueKey('props')),
                matching: find.byType(Scrollable))
            .first);
    await tester.tap(find.text('رفيع'));
    await tester.pumpAndSettle();
    expect(await draft(), contains('"weight":300'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('قص الصورة بشكل يجعل ما خارجه شفافاً', (tester) async {
    await tester.runAsync(() async {
      final source = img.Image(width: 100, height: 100);
      img.fill(source, color: img.ColorRgb8(200, 0, 0));
      for (final shape in ['circle', 'triangle', 'star', 'heart']) {
        final result = await cutPixels(
            await decodePixels(img.encodePng(source)),
            const Rect.fromLTWH(0, 0, 1, 1),
            shape);
        final out = img.decodePng(await pngOf(result))!;
        expect(out.getPixel(0, 0).a, 0, reason: shape);
        expect(out.getPixel(50, 55).a, 255, reason: shape);
      }
    });
  });

  test('قوالب الصحف: كل العناصر داخل الصفحة', () {
    expect(paperTemplates.length, 42);
    expect(paperTemplates.map((t) => t.name).toSet().length, 42);
    for (final t in paperTemplates) {
      final doc = NewsDoc()..load(t.create());
      expect(doc.items, isNotEmpty, reason: t.name);
      for (final item in doc.items) {
        final e = item as Json;
        expect(num_(e, 'x'), greaterThanOrEqualTo(0), reason: t.name);
        expect(num_(e, 'x') + num_(e, 'w'), lessThanOrEqualTo(doc.w + 1),
            reason: t.name);
        expect(num_(e, 'y') + num_(e, 'h'), lessThanOrEqualTo(doc.h + 1),
            reason: t.name);
      }
    }
  });

  testWidgets('قالب الصحيفة يفتح دون أن تضيع المسودة السابقة', (tester) async {
    final old = NewsDoc()..addAll([textBox(0, 0, 100, 50, 'عملي السابق')]);
    SharedPreferences.setMockInitialValues({'paper_draft': old.encode()});
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: NewspaperStudio(template: paperTemplates.first.create()),
      ),
    ));
    await tester.pumpAndSettle();
    expect(await draft(), contains('اسم الصحيفة'));
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getKeys().where((k) => k.startsWith('paper_doc_'));
    expect(prefs.getString(saved.single), contains('عملي السابق'));
    expect(tester.takeException(), isNull);
  });

  test('التاريخ الميلادي والهجري', () {
    final day = DateTime(2026, 12, 24);
    expect(gregorianDate(day), 'الخميس 24 ديسمبر 2026م');
    expect(hijriDate(day), '14 رجب 1448هـ');
    expect(hijriDate(DateTime(2000, 1, 1)), '24 رمضان 1420هـ');
  });

  test('تحديث الترويسة يستبدلها ولا يمس بقية العناصر', () {
    final doc = NewsDoc()..addAll([textBox(0, 500, 100, 50, 'خبري')]);
    applyMasthead(doc, {'name': 'الأولى', 'number': '5'});
    final count = doc.items.length;
    applyMasthead(doc, {'name': 'الثانية', 'number': '6'});
    expect(doc.items.length, count);
    expect(doc.encode(), contains('خبري'));
    expect(doc.encode(), contains('الثانية'));
    expect(doc.encode(), isNot(contains('الأولى')));
    for (final e in doc.items) {
      expect(num_(e as Json, 'x') + num_(e, 'w'),
          lessThanOrEqualTo(doc.w + 1));
    }
  });

  testWidgets('واجهة القسم: إنشاء صحيفة ببياناتها', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
          textDirection: TextDirection.rtl, child: NewspaperHub()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد مشاريع محفوظة بعد'), findsOneWidget);
    await tester.tap(find.text('صحيفة جديدة'));
    await tester.pumpAndSettle();
    Future<void> create() async {
      await tester.ensureVisible(find.text('إنشاء'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إنشاء'));
      await tester.pumpAndSettle();
    }

    await create();
    expect(find.text('اكتب الاسم أولاً'), findsOneWidget);
    await tester.enterText(
        find.byKey(const ValueKey('issue-name')), 'صحيفة الاختبار');
    await tester.ensureVisible(find.text('A3'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A3'));
    await create();
    expect(find.byType(NewspaperStudio), findsOneWidget);
    expect(await draft(), contains('صحيفة الاختبار'));
    expect(await draft(), contains('"size":"A3"'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('واجهة القسم: نسخ مشروع محفوظ', (tester) async {
    final doc = NewsDoc()..addAll([textBox(0, 0, 100, 50, 'محفوظ')]);
    SharedPreferences.setMockInitialValues({'paper_doc_عدد1': doc.encode()});
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
          textDirection: TextDirection.rtl, child: NewspaperHub()),
    ));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byIcon(Icons.more_vert), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ نسخة'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('paper_doc_نسخة من عدد1'), doc.encode());
  });

  testWidgets('معرض قوالب الصحف يرسم دون خطأ', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
          textDirection: TextDirection.rtl, child: PaperGallery()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('عرض شبكي'));
    await tester.pumpAndSettle();
    for (var i = 0;
        i < 40 && find.text('صفحة مجلة').evaluate().isEmpty;
        i++) {
      await tester.drag(find.byType(GridView), const Offset(0, -300));
      await tester.pumpAndSettle();
    }
    expect(find.text('صفحة مجلة'), findsOneWidget);
    // حتى آخر القوالب
    for (var i = 0; i < 24; i++) {
      await tester.drag(find.byType(GridView), const Offset(0, -500));
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
  });

  test('استوديو الصور: الضبط يغير المعاينة ولا يمس الأصل', () {
    final base = Pixels(
        4, 4, Uint8List.fromList(List.generate(64, (i) => i % 4 == 3 ? 255 : 100)));
    final out = render((
      base: base,
      recipe: Recipe(adjust: {'brightness': 50}),
      second: null,
    ));
    expect(out.data[0], greaterThan(100));
    expect(out.data[3], 255);
    expect(base.data[0], 100);
  });

  test('استوديو الصور: كل الفلاتر والمؤثرات والضبط تعمل', () {
    final data = Uint8List.fromList(
        List.generate(40 * 30 * 4, (i) => i % 4 == 3 ? 255 : (i * 7) % 256));
    final base = Pixels(40, 30, data);
    for (final f in filters) {
      final out = render(
          (base: base, recipe: Recipe(filter: f.id), second: null));
      expect(out.data, isNot(equals(data)), reason: f.id);
    }
    for (final id in effects.keys) {
      final out = render((
        base: base,
        recipe: Recipe(effects: [(id, 1.0)]),
        second: base,
      ));
      expect(out.data.length, data.length, reason: id);
      expect(out.data, isNot(equals(data)), reason: id);
    }
    for (final a in adjustments) {
      final out = render(
          (base: base, recipe: Recipe(adjust: {a.key: 60}), second: null));
      expect(out.data, isNot(equals(data)), reason: a.key);
    }
  });

  test('استوديو الصور: التصغير والمسح باللمس', () {
    final white = Pixels(20, 10, Uint8List(800)..fillRange(0, 800, 255));
    final small = shrink(white, 10);
    expect((small.w, small.h), (10, 5));
    final erased = eraseAt((white, 0.5, 0.5, 30.0));
    expect(erased.data[3], 0);
    expect(white.data[3], 255);
  });

  testWidgets('استوديو الصور: القص والتدوير والإطار تغير المقاس',
      (tester) async {
    await tester.runAsync(() async {
      final base = Pixels(40, 20, Uint8List(3200)..fillRange(0, 3200, 255));
      final cropped =
          await cropPixels(base, const Rect.fromLTWH(0, 0, 0.5, 1));
      expect((cropped.w, cropped.h), (20, 20));
      final turned = await turnPixels(base, degrees: 90);
      expect((turned.w, turned.h), (20, 40));
      final framed =
          await borderPixels(base, 'solid', 0.1, 0, 0xFF000000);
      expect((framed.w, framed.h), (44, 24));
      final masked = await maskPixels(base, MaskSpec()..size = 0.5);
      expect(masked.data[3], 0);
      expect(masked.data[(10 * 40 + 20) * 4 + 3], greaterThan(250));
      final png = await pngOf(base);
      final again = await decodePixels(png);
      expect((again.w, again.h), (40, 20));
    });
  });

  test('التصدير: قراءة أرقام الصفحات', () {
    expect(parsePages('1-3,5', 6), [0, 1, 2, 4]);
    expect(parsePages('٢، ١', 3), [0, 1]);
    expect(parsePages('4', 3), isNull);
    expect(parsePages('3-1', 3), isNull);
    expect(parsePages('abc', 3), isNull);
  });

  testWidgets('التصدير: اللوحة ترجع الخيارات المختارة', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ExportOptions? result;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                result = await showExportSheet(context, 4, 1),
            child: const Text('افتح'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('JPG'));
    await tester.tap(find.text('300'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('حفظ'));
    await tester.tap(find.text('حفظ'));
    await tester.pumpAndSettle();
    expect(result?.format, 'jpg');
    expect(result?.dpi, 300);
    expect(result?.pages, [0, 1, 2, 3]);
    expect(tester.takeException(), isNull);
  });

  test('التوزيع والمحاذاة والتجميع', () {
    final list = [
      textBox(0, 0, 10, 10, 'أ'),
      textBox(15, 40, 10, 10, 'ب'),
      textBox(90, 80, 10, 10, 'ج'),
    ];
    distributeElements(list, horizontal: true);
    expect(list[1]['x'], 45.0);
    alignElements(list, 'top');
    expect(list.map((e) => e['y']).toSet(), {0.0});
    groupElements(list);
    expect(withGroup(list, list.first).length, 3);
    ungroupElements(list);
    expect(withGroup(list, list.first).length, 1);
  });

  test('فحص ما قبل الطباعة يكشف المشاكل ويسكت عن السليم', () {
    final good = NewsDoc()..addAll([textBox(30, 30, 200, 100, 'خبر سليم')]);
    expect(preflight(good, overflows: (_, __) => false), isEmpty);
    final bad = NewsDoc()
      ..addAll([
        textBox(30, 30, 200, 100, 'الأول'),
        textBox(40, 40, 200, 100, 'الثاني'),
        textBox(500, 800, 200, 100, 'خارج'),
        box('image', 30, 300, 400, 200, {'path': 'ص'}),
      ]);
    bad.pages.add(<dynamic>[]);
    final messages = preflight(bad,
        overflows: (e, _) => e['text'] == 'الأول',
        pixelWidth: {'ص': 200}).map((w) => w.message).join('|');
    for (final word in ['متداخلان', 'خارج حدود', 'أطول', 'ضعيفة', 'فارغة']) {
      expect(messages, contains(word));
    }
  });

  testWidgets('التحديد المتعدد والتجميع وترقيم الصفحات', (tester) async {
    final doc = NewsDoc()
      ..addAll([
        textBox(40, 40, 200, 60, 'الأول'),
        textBox(40, 200, 200, 60, 'الثاني'),
      ]);
    SharedPreferences.setMockInitialValues({'paper_draft': doc.encode()});
    await open(tester, const Size(400, 840));
    await tool(tester, 'الترتيب', 'تحديد الكل');
    await tool(tester, 'الترتيب', 'تجميع');
    expect(await draft(), contains('"group"'));
    await tool(tester, 'تعديل', 'نسخ');
    final saved = NewsDoc()..load(await draft());
    expect(saved.items.length, 4);
    await tool(tester, 'الصفحات', 'ترقيم الصفحات');
    expect(find.text('صفحة 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('استوديو الألوان: قراءة وكتابة HEX', () {
    expect(parseHex('#FF0000'), 0xFFFF0000);
    expect(parseHex('80112233'), 0x80112233);
    expect(parseHex('12'), isNull);
    expect(parseHex('zzzzzz'), isNull);
    expect(hexOf(0xFF0F52D9), '#0F52D9');
    expect(hexOf(0x80112233), '#80112233');
  });

  testWidgets('استوديو الألوان: كتابة اللون وحفظه واستخدامه', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    int? picked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => picked = await pickColorStudio(context),
            child: const Text('افتح'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('افتح'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byType(TextField), 200,
        scrollable: find.byType(Scrollable).last);
    await tester.enterText(find.byType(TextField), '#00FF00');
    await tester.pumpAndSettle();
    await tester.tap(find.text('استخدم اللون'));
    await tester.pumpAndSettle();
    expect(picked, 0xFF00FF00);
  });

  testWidgets('قوالبي تظهر في المعرض والمفضلة تعمل', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final doc = NewsDoc()..addAll([textBox(40, 40, 200, 60, 'قالبي الخاص')]);
    SharedPreferences.setMockInitialValues({'paper_tpl_تجربتي': doc.encode()});
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
          textDirection: TextDirection.rtl, child: PaperGallery()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('المفضلة تجربتي'));
    await tester.tap(find.text('المفضلة'));
    await tester.pumpAndSettle();
    expect(find.text('تجربتي'), findsOneWidget);
    await tester.tap(find.text('تجربتي'));
    await tester.pumpAndSettle();
    expect(find.text('استخدام'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('ربط المربعات: النص يتدفق ولا يضيع عند الحذف', () {
    final doc = NewsDoc();
    final a = textBox(0, 0, 100, 50, 'واحد اثنان ثلاثة\nأربعة خمسة');
    final b = textBox(0, 100, 100, 50, '');
    final c = textBox(0, 200, 100, 50, '');
    doc.addAll([a, b]);
    doc.pages.add(<dynamic>[c]);
    linkBoxes(doc, a, b);
    linkBoxes(doc, b, c);
    var room = 2;
    int fits(Json e, List<dynamic> _) => room;
    reflowChains(doc, fits);
    expect(a['text'], 'واحد اثنان');
    expect(b['text'], 'ثلاثة\nأربعة');
    expect(c['text'], 'خمسة');
    // مساحة أكبر تسحب النص للخلف دون فقد الفقرات
    room = 4;
    reflowChains(doc, fits);
    expect(a['text'], 'واحد اثنان ثلاثة\nأربعة');
    expect(b['text'], 'خمسة');
    expect(c['text'], '');
    releaseBeforeDelete(doc, b);
    doc.items.remove(b);
    reflowChains(doc, (e, _) => 99);
    expect(a['text'], contains('خمسة'));
  });

  test('توزيع الأخبار: داخل الصفحة وبلا تداخل ولا تغيير للنص', () {
    for (var n = 1; n <= 9; n++) {
      final doc = NewsDoc();
      final elements = layoutNews(
          doc,
          [for (var i = 0; i < n; i++) Story(title: 'عنوان $i', body: 'متن $i')],
          const LayoutOptions());
      doc.items.addAll(elements);
      for (var i = 0; i < n; i++) {
        expect(elements.map((e) => e['text']), contains('عنوان $i'));
        expect(elements.map((e) => e['text']), contains('متن $i'));
      }
      expect(preflight(doc, overflows: (_, __) => false), isEmpty,
          reason: '$n أخبار');
    }
  });

  testWidgets('توزيع الأخبار ومساعد المانشيت من المحرر', (tester) async {
    await open(tester, const Size(400, 840));
    await tool(tester, 'النصوص', 'توزيع الأخبار');
    await tester.enterText(
        find.byType(TextFormField).first, 'خبر الاختبار');
    await tester.scrollUntilVisible(find.text('وزّع على الصفحة'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('وزّع على الصفحة'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('وزّع على الصفحة'));
    await tester.pumpAndSettle();
    expect(await draft(), contains('خبر الاختبار'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('تباعد الكلمات والفقرات والهامش يغير سعة المربع', (tester) async {
    // خط الاختبار: عرض الكلمة 40، فتتسع 5 كلمات بالتباعد العادي و4 بالمضاعف
    final e = textBox(0, 0, 216, 80, List.filled(40, 'كلمة').join(' '), size: 10);
    final base = fittedWords(e, []);
    expect(fittedWords({...e, 'wordSpace': 3.0}, []), lessThan(base));
    expect(fittedWords({...e, 'pad': 20.0}, []), lessThan(base));
    final two = {...e, 'text': List.filled(12, 'كلمة').join('\n')};
    expect(fittedWords({...two, 'paraGap': 30.0}, []),
        lessThan(fittedWords(two, [])));
  });

  testWidgets('كل أنواع التدرج ترسم دون أخطاء', (tester) async {
    for (final type in ['linear', 'radial', 'sweep']) {
      final e = textBox(0, 0, 200, 80, 'تدرج')
        ..['gradient'] = true
        ..['gradType'] = type
        ..['color3'] = 0xFFFF0000;
      await tester.pumpWidget(Directionality(
          textDirection: TextDirection.rtl,
          child: Center(
              child: SizedBox(
                  width: 200, height: 80, child: elementContent(e, [e])))));
      expect(tester.takeException(), isNull, reason: type);
    }
  });

  test('تصدير القالب واستيراده ينقل الصور معه ويرفض الملف الغريب', () {
    final folder = Directory.systemTemp.createTempSync('tpl');
    final photo = File('${folder.path}/a.jpg')..writeAsBytesSync([1, 2, 3]);
    final doc = NewsDoc();
    doc.addAll([
      box('image', 0, 0, 10, 10, {'path': photo.path, 'fit': 'cover'}),
      textBox(0, 20, 100, 40, 'نص القالب'),
    ]);
    final packed = packTemplate('قالبي', doc.encode());
    photo.deleteSync();
    final (name, restored) = unpackTemplate(packed, folder);
    final copy = NewsDoc()..load(restored);
    expect(name, 'قالبي');
    expect(File((copy.items.first as Json)['path'] as String).readAsBytesSync(),
        [1, 2, 3]);
    expect(restored, contains('نص القالب'));
    expect(() => unpackTemplate('{"a":1}', folder), throwsFormatException);
    expect(() => unpackTemplate('ليس ملفاً', folder), throwsFormatException);
    folder.deleteSync(recursive: true);
  });

  test('القطارة تقرأ لون النقطة الصحيحة', () {
    final rgba = Uint8List.fromList(
        [255, 0, 0, 255, 0, 255, 0, 255, 0, 0, 255, 255, 9, 9, 9, 255]);
    expect(colorAt(rgba, 2, 2, 0.9, 0.1), 0xFF00FF00);
    expect(colorAt(rgba, 2, 2, 0.1, 0.9), 0xFF0000FF);
    expect(colorAt(rgba, 2, 2, 1.5, 1.5), 0xFF090909);
  });

  testWidgets('مكتبة العناصر: فارغة برسالة واضحة', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const MaterialApp(home: ElementLibrary()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('عناصري'));
    await tester.pumpAndSettle();
    expect(find.textContaining('المكتبة فارغة'), findsOneWidget);
    expect(await elementList(), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('أوضاع التفاف النص تغير سعة المربع', (tester) async {
    final text = textBox(0, 0, 300, 120, List.filled(80, 'كلمة').join(' '),
        size: 10);
    Json image(String? mode) => box('image', 100, 20, 100, 60, {
          'path': 'x',
          'fit': 'cover',
          if (mode != null) 'wrapMode': mode,
        });
    int fit(List<Json> others) => fittedWords(text, [text, ...others]);
    final free = fit([]);
    final square = fit([image(null)]);
    final bands = fit([image('bands')]);
    expect(square, lessThan(free));
    expect(bands, lessThan(square));
    expect(fit([image('right')]), lessThan(square));
    expect(fit([image('left')]), lessThan(square));
    expect(fit([image(null)..['push'] = false]), free);
  });

  testWidgets('الألوان المتراكبة تطبق على خلفية الصفحة', (tester) async {
    await open(tester, const Size(400, 840));
    await tool(tester, 'الألوان', 'تدرج لوني');
    await tester.tap(find.text('خلفية الصفحات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('غروب'));
    await tester.pumpAndSettle();
    expect(await draft(), contains('bgGradient'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('الأعمدة ترجع للوضع الطبيعي', (tester) async {
    final doc = NewsDoc()
      ..addAll([textBox(20, 20, 300, 200, 'نص')..['columns'] = 3]);
    SharedPreferences.setMockInitialValues({'paper_draft': doc.encode()});
    await open(tester, const Size(400, 840));
    await tool(tester, 'النصوص', 'أعمدة');
    await tester.tap(find.text('الوضع الطبيعي (عمود واحد)'));
    await tester.pumpAndSettle();
    expect(await draft(), contains('"columns":1'));
    expect(tester.takeException(), isNull);
  });

  test('قناع الإزالة الذكية يشفّف الخلفية ويبقي العنصر', () {
    final rgba = Uint8List(12)..fillRange(0, 12, 255);
    applyMask(rgba, [0.0, 0.5, 1.0]);
    expect([rgba[3], rgba[7], rgba[11]], [0, 128, 255]);
    expect(() => applyMask(rgba, [0.0, 0.1, 0.2]), throwsException);
    expect(() => applyMask(rgba, [1.0]), throwsException);
  });

  test('الكشيدة تمد الحروف المتصلة فقط', () {
    expect(stretchWord('المدعي', 2), 'المدعـــي'.replaceFirst('ـــ', 'ــ'));
    expect(kashidaSpot('دار'), -1);
    expect(kashidaSpot('لا'), -1);
    expect(stretchWord('١٢٣', 3), '١٢٣');
  });

  testWidgets('الأسطر الضيقة تملأ بالكشيدة دون فراغات واسعة', (tester) async {
    final painter = FlowPainter(
      text: List.filled(20, 'بيت').join(' '),
      style: const TextStyle(fontSize: 10),
      align: 'justify',
      lineHeight: 15,
      obstacles: const [],
      showOverflow: false,
    );
    // كلمتان فقط في السطر مع فراغ كبير
    final flow = painter.layout(const Size(95, 300));
    final line = [
      for (final w in flow.words)
        if (w.$2.dy == 0) w
    ]..sort((a, b) => a.$2.dx.compareTo(b.$2.dx));
    expect(line.length, 2);
    expect(line.first.$1.text!.toPlainText(), contains('ـ'));
    final gap = line.last.$2.dx - (line.first.$2.dx + line.first.$1.width);
    expect(gap, lessThanOrEqualTo(10 * 0.27 * 3.5 + 0.1));
    expect(flow.placed, 20);
  });

  testWidgets('كل أنماط التلاشي والأيقونات ترسم', (tester) async {
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.rtl,
      child: Wrap(children: [
        for (final mode in fadeModes.keys) ...[
          FadeIcon(mode),
          SizedBox(
              width: 80,
              height: 40,
              child: elementContent(
                  textBox(0, 0, 80, 40, 'نص')
                    ..['fade'] = 1.0
                    ..['fadeSoft'] = 0.0
                    ..['fadeMode'] = mode
                    ..['fadeColor'] = mode == 'top' ? 0xFFFF0000 : null,
                  const [])),
        ],
        for (final mode in ['square', 'tight', 'bands', 'right', 'left', 'none'])
          WrapIcon(mode),
      ]),
    ));
    expect(tester.takeException(), isNull);
  });

  testWidgets('التلاشي من قسم الصور يحفظ الاختيار', (tester) async {
    final doc = NewsDoc()
      ..addAll([
        box('image', 100, 100, 200, 200, {'path': 'x', 'fit': 'cover'})
      ]);
    SharedPreferences.setMockInitialValues({'paper_draft': doc.encode()});
    await open(tester, const Size(400, 840));
    await tester.tap(find.byType(Image).first, warnIfMissed: false);
    await tester.pumpAndSettle();
    await tool(tester, 'الصور', 'تلاشي');
    await tester.tap(find.text('من أسفل'));
    await tester.pumpAndSettle();
    // يُحفظ التغيير عند إغلاق النافذة
    await tester.tapAt(const Offset(200, 60));
    await tester.pumpAndSettle();
    expect(await draft(), contains('"fadeMode":"bottom"'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('علامة «تم» تطبق القص حتى دون ضغط «قص الآن»', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final folder = Directory.systemTemp.createTempSync('crop');
    final file = File('${folder.path}/a.png')
      ..writeAsBytesSync(img.encodePng(img.Image(width: 200, height: 100)));
    ({String path, int w, int h})? result;
    // مجلد الحفظ في بيئة الاختبار
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (_) async => folder.path);
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => result = await Navigator.push(
            context,
            MaterialPageRoute<({String path, int w, int h})>(
              builder: (_) =>
                  PhotoStudio(path: file.path, original: file.path, tab: 'crop'),
            ),
          ),
          child: const Text('افتح'),
        ),
      ),
    ));
    // ترميز الصور يحتاج وقتاً حقيقياً
    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.tap(find.text('افتح'));
    await settle();
    await tester.tap(find.text('1:1'));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.check));
    await settle();
    final said = [
      for (final t in tester.widgetList<Text>(find.byType(Text)))
        if ((t.data ?? '').startsWith('تعذر')) t.data,
    ];
    expect(result, isNotNull, reason: '$said');
    expect((result!.w, result!.h), (100, 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('كل العناصر الجاهزة ترسم PNG بخلفية شفافة', (tester) async {
    await tester.runAsync(() async {
      var count = 0;
      for (final group in stockElements.values) {
        for (final item in group) {
          final png = img.decodePng(await renderStock(item))!;
          expect(png.getPixel(0, 0).a, lessThan(255 + 1), reason: item.name);
          expect(png.any((p) => p.a > 0), isTrue, reason: item.name);
          count++;
        }
      }
      expect(count, greaterThan(100));
    });
  });

  testWidgets('الظل يرسم ويختار اتجاهه من النافذة', (tester) async {
    expect(shadowOffset({'shadowAngle': 90, 'shadowDist': 10}).dy,
        closeTo(10, 0.001));
    expect(shadowOffset({'shadowDist': 10}), Offset.zero);
    await open(tester, const Size(400, 840));
    await addText(tester, 'خبر');
    await tool(tester, 'تعديل', 'ظل');
    await tester.tap(find.text('أسفل يمين'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byTooltip('رجوع للأقسام').last);
    await tester.pumpAndSettle();
    expect(await draft(), contains('"shadowAngle":45'));
  });

  testWidgets('المحاذاة مربع داخل القسم والرجوع يعيد الأقسام', (tester) async {
    await open(tester, const Size(360, 700));
    await addText(tester, 'خبر');
    await tool(tester, 'الترتيب', 'محاذاة');
    await pressOn(tester, find.text('أعلى'));
    await tester.pumpAndSettle();
    expect(await draft(), contains('"y":24'));
    await pressOn(tester, find.byTooltip('رجوع للأقسام'));
    expect(find.text('محاذاة'), findsOneWidget);
    await closeSection(tester);
    expect(find.text('الصفحات'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('كل الأقسام والخصائص تتسع في هاتف ضيق', (tester) async {
    await open(tester, const Size(360, 700));
    await addText(tester, 'خبر');
    for (final label in [
      'النصوص', 'الخط', 'الصور', 'الأشكال', 'الزخارف', 'الألوان', 'العرض'
    ]) {
      await pressOn(tester, find.text(label));
      expect(tester.takeException(), isNull, reason: label);
      await pressOn(tester, find.byTooltip('رجوع للأقسام'));
    }
    await tester.tap(find.byTooltip('الخصائص'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('إصبعان يكبران مساحة التصميم دون تحريك العنصر', (tester) async {
    await open(tester, const Size(400, 840));
    await addText(tester, 'خبر');
    final before = await draft();
    final viewer =
        tester.widget<InteractiveViewer>(find.byType(InteractiveViewer));
    final center = tester.getCenter(find.byType(InteractiveViewer));
    final one = await tester.startGesture(center - const Offset(30, 0));
    final two = await tester.startGesture(center + const Offset(30, 0));
    for (var i = 1; i <= 5; i++) {
      await one.moveBy(const Offset(-12, 0));
      await two.moveBy(const Offset(12, 0));
      await tester.pump();
    }
    await one.up();
    await two.up();
    await tester.pumpAndSettle();
    expect(viewer.transformationController!.value.getMaxScaleOnAxis(),
        closeTo(3, 0.2));
    expect(await draft(), before);
  });
}
