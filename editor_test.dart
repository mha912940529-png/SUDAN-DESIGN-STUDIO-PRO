import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/project_storage.dart';
import 'package:sudan_design_studio/editor_engine.dart';
import 'package:sudan_design_studio/tools_data.dart';
import 'package:sudan_design_studio/card_sheet.dart';
import 'package:sudan_design_studio/templates.dart';

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> key(WidgetTester tester, String k) =>
    tap(tester, find.byKey(ValueKey(k)));

Future<Project> open(WidgetTester tester, List<Layer> layers) async {
  tester.view.physicalSize = const Size(400, 860);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final project = Project.blank('تجربة', square)..layers.addAll(layers);
  await tester.pumpWidget(MaterialApp(
      home: Directionality(
          textDirection: TextDirection.rtl,
          child: EditorScreen(project: project))));
  await tester.pumpAndSettle();
  return project;
}

// يختار العنصر من قائمة الطبقات ثم يغلقها
Future<void> choose(WidgetTester tester, int row) async {
  await key(tester, 'editor-layers');
  await key(tester, 'layer-$row');
  await key(tester, 'layers-close');
}

Layer shape(int id) =>
    Layer.create('shape', 'rect', 540, 540, w: 400, h: 400)..data['id'] = id;

void main() {
  test('ورقة الكروت: عشرة أفقية وتسعة طولية وصفحة لكل وجه', () async {
    final flat = cardGrid(false), tall = cardGrid(true);
    expect(flat.cols * flat.rows, 10);
    expect(tall.cols * tall.rows, 9);
    // صورة بكسل واحد للوش والضهر
    final dot = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhWpPSQAAAABJRU5ErkJggg==');
    final doc = cardSheet([dot, dot], portrait: false);
    expect(doc.document.pdfPageList.pages.length, 2);
    expect((await doc.save()).length, greaterThan(500));
  });

  testWidgets('خيار ورقة A4 يظهر للكرت فقط', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final (size, shown) in [(businessCard, true), (square, false)]) {
      await tester.pumpWidget(MaterialApp(
          key: ValueKey(shown),
          home: Directionality(
              textDirection: TextDirection.rtl,
              child: EditorScreen(project: Project.blank('كرت', size)))));
      await tester.pumpAndSettle();
      await tap(tester, find.text('تصدير'));
      expect(find.text('صورة JPG (حجم أصغر)'), findsOneWidget);
      expect(find.text('ورقة A4 للطباعة (10 كروت)'),
          shown ? findsOneWidget : findsNothing);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('صورة معاينة القوالب الإضافية', (tester) async {
    for (final family in [
      'Cairo', 'Lalezar', 'Rakkas', 'Changa', 'Aref Ruqaa', 'Reem Kufi',
      'Amiri'
    ]) {
      final file = File('assets/fonts/${family.replaceAll(' ', '')}0.ttf');
      if (!file.existsSync()) continue;
      final loader = FontLoader(family)
        ..addFont(
            Future.value(ByteData.sublistView(file.readAsBytesSync())));
      await tester.runAsync(loader.load);
    }
    tester.view.physicalSize = const Size(1500, 1650);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(MaterialApp(
        home: Directionality(
            textDirection: TextDirection.rtl,
            child: RepaintBoundary(
                key: key,
                child: ColoredBox(
                    color: const Color(0xFF888888),
                    child: Wrap(spacing: 10, runSpacing: 10, children: [
                      for (final t in extraTemplates)
                        SizedBox(
                            width: 240,
                            height: 320,
                            child: Center(child: TemplatePreview(t.create()))),
                    ]))))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final image = await (key.currentContext!.findRenderObject()!
              as RenderRepaintBoundary)
          .toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/templates_extra.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });
  });

  testWidgets('التعديل يُحفظ تلقائياً دون ضغط حفظ', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final p = await open(tester, [shape(1)]);
    await tester.pump(const Duration(seconds: 4));
    final prefs = await SharedPreferences.getInstance();
    // تصميم لم يعدل لا يضاف إلى المشاريع
    expect(prefs.getString('project_${p.id}'), isNull);
    await key(tester, 'editor-layers');
    await key(tester, 'layer-eye-0');
    await tester.pump(const Duration(seconds: 4));
    expect(prefs.getString('project_${p.id}'), contains('"hidden":true'));
  });

  test('الصفحات: إضافة ونسخ وترتيب وحذف وحفظ، والمشاريع القديمة صفحة واحدة', () {
    final p = Project.blank('كتاب', a4)..layers.add(shape(1));
    expect(p.toJson().containsKey('pages'), isFalse);
    p.addPage();
    expect([p.pageCount, p.page, p.layers.length], [2, 1, 0]);
    p.layers.add(shape(2));
    p.color = 0xFF112233;
    p.addPage(copy: true);
    expect([p.pageCount, p.layers.single.data['id']], [3, 2]);
    p.movePage(-1);
    p.movePage(-1);
    expect(p.page, 0);
    // يعود كما هو بعد الحفظ والفتح
    final back = Project.fromJson(
        jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>);
    expect([back.pageCount, back.page], [3, 0]);
    back.goToPage(1);
    expect(back.layers.single.data['id'], 1);
    expect(back.color, 0xFFFFFFFF);
    back.goToPage(2);
    expect(back.color, 0xFF112233);
    back.removePage();
    back.removePage();
    expect([back.pageCount, back.pages.length], [1, 0]);
  });

  testWidgets('شريط الصفحات: صفحة جديدة ثم رجوع وتراجع', (tester) async {
    final p = await open(tester, [shape(1)]);
    await key(tester, 'page-add');
    expect(find.text('2 / 2'), findsOneWidget);
    expect(p.layers, isEmpty);
    await key(tester, 'page-prev');
    expect(find.text('1 / 2'), findsOneWidget);
    expect(p.layers.single.data['id'], 1);
    await tap(tester, find.text('تراجع'));
    expect(find.text('1 / 1'), findsOneWidget);
    expect(p.layers.single.data['id'], 1);
    expect(tester.takeException(), isNull);
  });

  test('إعادة تسمية المشروع ونسخه', () async {
    SharedPreferences.setMockInitialValues({});
    final project = Project.blank('تجربة', square)..layers.add(shape(1));
    await ProjectStorage.saveData(project);
    await ProjectStorage.rename(project, 'اسم جديد');
    var all = await ProjectStorage.all();
    expect(all.single.name, 'اسم جديد');
    await ProjectStorage.duplicate(all.single);
    all = await ProjectStorage.all();
    expect(all.map((p) => p.name), containsAll(['اسم جديد', 'اسم جديد (نسخة)']));
    expect(all.map((p) => p.id).toSet().length, 2);
  });

  testWidgets('الطبقات: إخفاء ونسخ بمعرف مستقل وتراجع', (tester) async {
    final p = await open(tester, [shape(1)]);
    await key(tester, 'editor-layers');
    await key(tester, 'layer-eye-0');
    expect(p.layers.single.flag('hidden'), isTrue);
    await key(tester, 'layer-mark-0');
    await key(tester, 'layers-copy');
    expect(p.layers.length, 2);
    expect(p.layers.map((l) => l.id).toSet().length, 2);
    await tap(tester, find.text('تراجع'));
    expect(p.layers.length, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('القناع: يطبق على الشكل ويزال', (tester) async {
    final p = await open(tester, [shape(1)]);
    await choose(tester, 0);
    await tap(tester, find.text('العنصر'));
    await tap(tester, find.text('القناع'));
    await key(tester, 'mask-group-1');
    await key(tester, 'mask-0');
    expect(p.layers.single.data['mask'], isNotNull);
    expect(tester.takeException(), isNull);
    await key(tester, 'mask-none');
    expect(p.layers.single.data['mask'], isNull);
  });

  testWidgets('النص: أعمدة وداخل دائرة ثم نص حر', (tester) async {
    final long = List.filled(25, 'هذا نص للتجربة في المحرر').join(' ');
    final text = Layer.create('text', long, 540, 540, w: 700)..data['id'] = 1;
    final p = await open(tester, [text]);
    await choose(tester, 0);
    await tap(tester, find.text('النص'));
    await tap(tester, find.text('أعمدة وأشكال'));
    await key(tester, 'box-col-3');
    expect(p.layers.single.data['columns'], 3);
    expect(p.layers.single.flag('box'), isTrue);
    await key(tester, 'box-shape-0');
    expect((p.layers.single.data['mask'] as Map)['name'], 'دائرة');
    expect(p.layers.single.number('w'), p.layers.single.number('h'));
    expect(tester.takeException(), isNull);
    await key(tester, 'box-free');
    expect(p.layers.single.flag('box'), isFalse);
    expect(p.layers.single.data['mask'], isNull);
  });
}
