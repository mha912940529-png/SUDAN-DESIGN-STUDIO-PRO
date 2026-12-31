import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/newspaper_hub.dart';
import 'package:sudan_design_studio/newspaper_model.dart';
import 'package:sudan_design_studio/newspaper_painters.dart';
import 'package:sudan_design_studio/newspaper_studio.dart';
import 'package:sudan_design_studio/paper_templates.dart';
import 'package:sudan_design_studio/press_content.dart';
import 'package:sudan_design_studio/press_templates.dart';
import 'package:sudan_design_studio/quote_marks.dart';

import 'studio_helpers.dart';

Future<void> loadFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final textFont = FontLoader('Roboto');
  textFont.addFont(Future.value(ByteData.sublistView(
      File('assets/fonts/Cairo0.ttf').readAsBytesSync())));
  await textFont.load();
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(
          Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }
  for (final family in [
    'Amiri',
    'Cairo',
    'Rubik',
    'Aref Ruqaa',
    'Lalezar'
  ]) {
    final loader = FontLoader(family);
    final file = family.replaceAll(' ', '');
    for (var i = 0; File('assets/fonts/$file$i.ttf').existsSync(); i++) {
      final bytes = File('assets/fonts/$file$i.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }
}

void save(String name, List<int> bytes) {
  File('build/previews/$name.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes);
}

void main() {
  setUpAll(loadFonts);

  test('صحف سودانية وعربية وأجنبية بكل الأقسام المطلوبة', () {
    Set<String> categories(String region) => {
          for (final p in pressPages)
            if (p.region == region) p.category
        };
    expect(categories('سودانية'),
        containsAll(['سياسة', 'رياضة', 'ثقافة', 'مجتمع', 'احتفالات مدرسية']));
    expect(categories('عربية'),
        containsAll(['سياسة', 'رياضة', 'ثقافة', 'مجتمع', 'حوارات ولقاءات']));
    expect(categories('أجنبية'),
        containsAll(['سياسة', 'رياضة', 'ثقافة', 'مجتمع', 'احتفالات مدرسية']));
  });

  test('كل عنوان وتعليق يظهر كاملاً والعناصر داخل الصفحة', () {
    final cut = <String>[];
    for (final p in pressPages) {
      final doc = buildPressPage(p);
      for (final e in doc.items.cast<Json>()) {
        expect(num_(e, 'x'), greaterThanOrEqualTo(0), reason: p.name);
        expect(num_(e, 'x') + num_(e, 'w'), lessThanOrEqualTo(doc.w + 1),
            reason: p.name);
        expect(num_(e, 'y') + num_(e, 'h'), lessThanOrEqualTo(doc.h + 1),
            reason: p.name);
        if (e['type'] != 'text') continue;
        final text = e['text'] as String;
        // نص الأعمدة الطويل يملأ المساحة وينقطع عند آخرها
        if (text.length > 600) continue;
        if (fittedWords(e, doc.items) < countWords(text)) {
          cut.add('${p.name}: $text');
        }
      }
    }
    expect(cut, isEmpty);
  });

  test('120 علامة اقتباس، عشرون في كل قسم، بخلفية شفافة وألوان تتغير',
      () async {
    expect(quoteDesigns.length, 120);
    expect(quoteDesigns.map((d) => d.name).toSet().length, 120);
    for (final kind in QuoteKind.values) {
      expect(quoteDesigns.where((d) => d.kind == kind).length, 20);
    }
    final seen = <String, String>{};
    final same = <String>[];
    for (final d in quoteDesigns) {
      final e = quoteElement(d, 0xFF0000FF, 0, 0, 120);
      if (d.kind == QuoteKind.frame) e['quoteMode'] = 'pair';
      final png = img.decodePng(await renderQuote(e, 120))!;
      var painted = 0, clear = 0;
      for (final px in png) {
        px.a > 200 ? painted++ : (px.a == 0 ? clear++ : null);
      }
      expect(painted, greaterThan(20), reason: d.name);
      expect(clear, greaterThan(png.width * png.height ~/ 10), reason: d.name);
      final pixels = png.getBytes().join(',');
      if (seen.containsKey(pixels)) same.add('${seen[pixels]} = ${d.name}');
      seen[pixels] = d.name;
      // لون آخر يغير الصورة
      final red = await renderQuote({...e, 'color': 0xFFFF0000}, 120);
      expect(img.decodePng(red)!.getBytes(), isNot(png.getBytes()),
          reason: d.name);
    }
    // لا يتكرر تصميمان
    expect(same, isEmpty);
  });

  test('معاينة علامات الاقتباس', () async {
    const cell = 130.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(const Rect.fromLTWH(0, 0, cell * 10, cell * 12),
        Paint()..color = Colors.white);
    for (final d in quoteDesigns) {
      final w = d.aspect >= 1 ? cell - 24 : (cell - 24) * d.aspect;
      canvas.save();
      canvas.translate((d.id % 10) * cell + (cell - w) / 2,
          (d.id ~/ 10) * cell + (cell - w / d.aspect) / 2);
      paintQuote(canvas, Size(w, w / d.aspect), d, Color(d.color),
          mode: d.kind == QuoteKind.frame ? 'pair' : 'open');
      canvas.restore();
    }
    final image = await recorder
        .endRecording()
        .toImage((cell * 10).round(), (cell * 12).round());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    save('quotes', data!.buffer.asUint8List());
  });

  testWidgets('معاينات قوالب الصحف', (tester) async {
    tester.view.physicalSize = const Size(595, 842);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var i = 0;
    for (final t in paperTemplates.skip(20)) {
      final key = GlobalKey();
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.rtl,
        child: RepaintBoundary(key: key, child: PaperPreview(t.preview)),
      ));
      expect(tester.takeException(), isNull, reason: t.name);
      await tester.runAsync(() async {
        final image = await (key.currentContext!.findRenderObject()!
                as RenderRepaintBoundary)
            .toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        save('page${(i++).toString().padLeft(2, '0')}',
            data!.buffer.asUint8List());
      });
    }
    expect(i, 22);
  });

  testWidgets('مكتبة الاقتباس تضيف العلامة وتغير لونها من خياراتها',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
          textDirection: TextDirection.rtl, child: NewspaperStudio()),
    ));
    await tester.pumpAndSettle();
    Future<String> draft() async =>
        (await SharedPreferences.getInstance()).getString('paper_draft') ?? '';

    await pressOn(tester, find.text('النصوص'));
    await tester.pumpAndSettle();
    await revealTool(tester, find.text('علامات الاقتباس'));
    await tester.ensureVisible(find.text('علامات الاقتباس'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('علامات الاقتباس'));
    await tester.pumpAndSettle();
    expect(find.text('مكتبة علامات الاقتباس (120)'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quote-color-4279468090')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('كلاسيكية ممتلئة'));
    await tester.pumpAndSettle();
    expect(await draft(), contains('"type":"quote"'));
    expect(await draft(), contains('"color":4279468090'));

    await tester.ensureVisible(find.text('خيارات الاقتباس'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('خيارات الاقتباس'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('mark-color-4278190080')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('الاثنتان'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('رجوع للأقسام').last);
    await tester.pumpAndSettle();
    expect(await draft(), contains('"color":4278190080'));
    expect(await draft(), contains('"quoteMode":"pair"'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('الغلاف والرفوف والمعاينة بملء الشاشة', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Directionality(
            textDirection: TextDirection.rtl, child: PaperGallery()),
      ),
    ));
    await tester.pumpAndSettle();
    Future<void> shot(String name) => tester.runAsync(() async {
          final image = await (key.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary)
              .toImage();
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          save(name, data!.buffer.asUint8List());
        });
    await shot('gallery_home');
    expect(find.text('شاهد القالب'), findsOneWidget);

    await tester.drag(find.text('شاهد القالب'), const Offset(0, -330));
    await tester.pumpAndSettle();
    expect(find.text('صحف سودانية'), findsOneWidget);
    await shot('gallery_shelves');
    await tester.drag(find.text('صحف سودانية'), const Offset(0, 330));
    await tester.pumpAndSettle();

    await tester.tap(find.text('شاهد القالب'));
    await tester.pumpAndSettle();
    expect(find.text('استخدام'), findsOneWidget);
    await shot('gallery_viewer');
    await tester.tap(find.byTooltip('تفضيل'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('paper_favorites'), hasLength(1));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('عرض شبكي'));
    await tester.pumpAndSettle();
    await shot('gallery_grid');
    expect(tester.takeException(), isNull);
  });

  testWidgets('معرض القوالب يصفي حسب الدول', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: Directionality(
          textDirection: TextDirection.rtl, child: PaperGallery()),
    ));
    await tester.pumpAndSettle();
    expect(find.text('قوالب الصحف والمجلات (42)'), findsOneWidget);
    await tester.tap(find.text('سودانية'));
    await tester.pumpAndSettle();
    expect(find.text('سودانية سياسية - ضفاف النيلين'), findsOneWidget);
    expect(find.text('الصفحة الأولى'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
