import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/editor_engine.dart';
import 'package:sudan_design_studio/emoji_keyboard.dart';
import 'package:sudan_design_studio/photo_ops.dart';
import 'package:sudan_design_studio/shapes.dart';
import 'package:sudan_design_studio/story/cutout.dart';
import 'package:sudan_design_studio/story/sizes.dart';
import 'package:sudan_design_studio/tool_bar.dart';
import 'package:sudan_design_studio/tools_data.dart';

Future<void> loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  final icons = File(
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons')
      ..addFont(Future.value(icons.readAsBytesSync().buffer.asByteData()));
    await loader.load();
  }
  for (final family in ['Cairo', 'Roboto']) {
    final loader = FontLoader(family);
    var found = false;
    for (var i = 0; i < 8; i++) {
      final file = File('assets/fonts/Cairo$i.ttf');
      if (file.existsSync()) {
        found = true;
        loader.addFont(
            Future.value(file.readAsBytesSync().buffer.asByteData()));
      }
    }
    if (found) await loader.load();
  }
}

final shot = GlobalKey();

Future<Project> open(WidgetTester tester, [Project? project]) async {
  tester.view.physicalSize = const Size(393, 851);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final p = project ?? Project.blank('قصة', story);
  await tester.pumpWidget(RepaintBoundary(
    key: shot,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Cairo'),
      builder: (_, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: EditorScreen(project: p),
    ),
  ));
  await tester.pumpAndSettle();
  return p;
}

Layer layer(String type, String value, {double w = 200, double h = 160}) =>
    Layer.create(type, value, 225, 400, w: w, h: h);

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

// يحدد العنصر باللمس في موضعه على الصفحة
Future<void> select(WidgetTester tester, Layer l) async {
  final page = tester.getRect(find.byKey(const ValueKey('page')));
  final k = page.width / 450;
  await tester.tapAt(
      page.topLeft + Offset(l.number('x'), l.number('y')) * k);
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pumpAndSettle();
}

// أداة في شريط الأدوات الأفقي، بعد تمرير الشريط إليها
Future<void> tool(WidgetTester tester, String label) async {
  final row = find.descendant(
      of: find.byType(ToolRow), matching: find.byType(Scrollable));
  await tester.scrollUntilVisible(find.text(label), 80, scrollable: row);
  await tap(tester, find.text(label));
}

Future<void> drag(WidgetTester tester, Finder finder, Offset by) async {
  final gesture = await tester.startGesture(tester.getCenter(finder));
  for (var i = 0; i < 6; i++) {
    await gesture.moveBy(by / 6);
    await tester.pump(const Duration(milliseconds: 20));
  }
  await gesture.up();
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester, String name) async {
  await tester.runAsync(() async {
    final boundary =
        shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.5);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory('build/previews/story').createSync(recursive: true);
    File('build/previews/story/$name.png')
        .writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}

void main() {
  setUpAll(loadFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('إزالة الخلفية بلون الأطراف دون إنترنت، مع بقاء العنصر', () {
    // خلفية خضراء وفي الوسط مربع أحمر داخله نقطة بلون الخلفية
    const n = 20;
    final data = Uint8List(n * n * 4);
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final inside = x >= 5 && x < 15 && y >= 5 && y < 15;
        final dot = x == 10 && y == 10;
        final c = inside && !dot ? [200, 20, 20] : [30, 160, 60];
        data.setAll((y * n + x) * 4, [...c, 255]);
      }
    }
    final out = removeEdgeColor((Pixels(n, n, data), 30));
    int alpha(int x, int y) => out.data[(y * n + x) * 4 + 3];
    expect(alpha(0, 0), 0);
    expect(alpha(19, 10), 0);
    expect(alpha(7, 7), 255);
    expect(alpha(10, 10), 255, reason: 'اللون المحاط بالعنصر يبقى');
    expect(data[3], 255, reason: 'الأصل لا يتغير');
  });

  test('المقاسات تحفظ النسبة، والمشروع يحفظ دقة التصدير', () {
    for (final s in pageSizes) {
      expect(s.w / s.h, closeTo(s.pxW / s.pxH, 0.001), reason: s.name);
    }
    final p = Project.blank('قصة', story)
      ..px = 1920
      ..blur = 4
      ..dim = 0.3;
    final back = Project.fromJson(p.toJson());
    expect([back.px, back.blur, back.dim], [1920, 4, 0.3]);
  });

  test('الأشكال والبراويز: الأقسام كاملة وكلها ترسم', () {
    final shapesList = [for (final g in shapeGroups.values) ...g.keys];
    expect(shapesList.toSet().length, shapesList.length);
    expect(shapesList.length, greaterThan(140));
    for (final id in shapesList) {
      final bounds = shapePath(id, const Size(200, 160), 8).getBounds();
      expect(bounds.width, greaterThan(20), reason: id);
      expect(bounds.height, greaterThan(4), reason: id);
    }
    final framesList = [for (final g in frameGroups.values) ...g];
    expect(framesList.toSet().length, framesList.length);
    expect(framesList.length, greaterThanOrEqualTo(55));
    for (final id in framesList) {
      final recorder = ui.PictureRecorder();
      FramePainter(id, Colors.indigo, 12)
          .paint(Canvas(recorder), const Size(200, 260));
      recorder.endRecording().dispose();
    }
    expect(emojiCount, greaterThan(400));
  });

  testWidgets('مقابض العنصر: تحجيم وعرض وطول ونسخ وقفل وحذف', (tester) async {
    final p = Project.blank('قصة', story);
    final l = layer('shape', 'rect');
    p.layers.add(l);
    await open(tester, p);
    await select(tester, l);
    await save(tester, '1-handles');
    final w = l.number('w'), h = l.number('h');
    await drag(tester, find.byKey(const ValueKey('handle-width')),
        const Offset(50, 0));
    expect(l.number('w'), greaterThan(w + 20));
    await drag(tester, find.byKey(const ValueKey('handle-height')),
        const Offset(0, 50));
    expect(l.number('h'), greaterThan(h + 20));
    await drag(tester, find.byKey(const ValueKey('handle-scale')),
        const Offset(60, 60));
    expect(l.number('scale'), greaterThan(1.05));
    await drag(tester, find.byKey(const ValueKey('handle-rotate')),
        const Offset(0, -80));
    expect(l.number('rotation').abs(), greaterThan(0.1));

    await tap(tester, find.byKey(const ValueKey('handle-copy')));
    expect(p.layers.length, 2);
    final copy = p.layers.last;
    expect(copy.id, isNot(l.id));

    await tester.tap(find.text('العنصر'));
    await tester.pumpAndSettle();
    await tool(tester, 'قفل');
    expect(copy.flag('locked'), isTrue);
    expect(find.byKey(const ValueKey('handle-scale')), findsNothing);
    await tap(tester, find.byKey(const ValueKey('handle-unlock')));
    expect(copy.flag('locked'), isFalse);
    await tap(tester, find.byKey(const ValueKey('handle-delete')));
    expect(p.layers.length, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('لوحة التحكم: تحريك ومحاذاة وتدوير وشفافية وسهم رجوع',
      (tester) async {
    final p = Project.blank('قصة', story);
    final l = layer('shape', 'star');
    p.layers.add(l);
    await open(tester, p);
    await select(tester, l);
    await tester.tap(find.text('العنصر'));
    await tester.pumpAndSettle();
    await tool(tester, 'ضبط');
    await save(tester, '2-size');
    await tap(tester, find.byKey(const ValueKey('tab-التحريك')));
    await save(tester, '3-move');
    await tap(tester, find.text('يمين'));
    expect(l.number('x'), 235);
    await tap(tester, find.text('أعلى الصفحة'));
    expect(l.number('y'), 80);
    await tap(tester, find.text('توسيط'));
    expect([l.number('x'), l.number('y')], [225, 400]);
    await tap(tester, find.byKey(const ValueKey('tab-التدوير')));
    await tap(tester, find.text('90°'));
    expect(l.number('rotation'), closeTo(1.5708, 0.001));
    await tap(tester, find.text('قلب أفقي'));
    expect(l.flag('flipX'), isTrue);
    await tap(tester, find.byKey(const ValueKey('tab-السمك')));
    await tap(tester, find.text('مفرغ'));
    expect(l.flag('filled'), isFalse);
    await tap(tester, find.byKey(const ValueKey('panel-back')));
    expect(find.byType(ToolRow), findsOneWidget);
    expect(find.byKey(const ValueKey('tab-التدوير')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('الظل والتأثيرات والألوان المركبة', (tester) async {
    final p = Project.blank('قصة', story);
    final l = layer('text', 'استوديو التصميم', w: 320);
    p.layers.add(l);
    await open(tester, p);
    await select(tester, l);
    await tester.tap(find.text('النص'));
    await tester.pumpAndSettle();
    await tool(tester, 'تأثير');
    await tap(tester, find.byKey(const ValueKey('effect-stroke')));
    await tap(tester, find.byKey(const ValueKey('effect-threeD')));
    await tap(tester, find.byKey(const ValueKey('depthAngle-90')));
    expect(l.flag('stroke'), isTrue);
    expect(l.flag('threeD'), isTrue);
    expect(l.data['depthAngle'], 90);
    await save(tester, '4-effects');
    await tap(tester, find.byKey(const ValueKey('panel-back')));

    await tester.tap(find.text('العنصر'));
    await tester.pumpAndSettle();
    await tool(tester, 'الظل');
    await tap(tester, find.byKey(const ValueKey('shadow-أسفل يمين')));
    expect(l.flag('shadowOn'), isTrue);
    expect(l.data['shadowAngle'], 45);
    await save(tester, '5-shadow');
    await tap(tester, find.byKey(const ValueKey('panel-back')));

    await tool(tester, 'لون العنصر');
    await tap(tester, find.byKey(const ValueKey('swatch-${0xFFC0392B}')).first);
    expect(l.color, 0xFFC0392B);
    await tap(tester, find.text('مركبة'));
    await tap(tester, find.byKey(const ValueKey('blend-0')));
    expect(l.data['blend'], colorBlends.values.first);
    await save(tester, '6-blend');
    await tap(tester, find.text('درجات'));
    await save(tester, '7-mix');
    expect(tester.takeException(), isNull);
  });

  testWidgets('الخلفية: أقسام برجوع، تدرج ونمط، وإزالة دون صورة تنبه',
      (tester) async {
    final p = await open(tester);
    await tool(tester, 'خلفية');
    await save(tester, '8-background');
    await tap(tester, find.text('إزالة الصورة'));
    expect(find.textContaining('لا توجد صورة خلفية'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tap(tester, find.text('تدرج'));
    await tap(tester, find.byKey(const ValueKey('gradient-1')));
    expect(p.gradient, 1);
    await tap(tester, find.byKey(const ValueKey('panel-back')));
    await tap(tester, find.text('نمط'));
    await tap(tester, find.byKey(const ValueKey('pattern-grid')));
    expect(p.pattern, 'grid');
    await save(tester, '9-pattern');
    await tap(tester, find.byKey(const ValueKey('panel-back')));
    await tap(tester, find.byKey(const ValueKey('panel-back')));
    expect(find.text('برواز'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('تراكب الألوان والتعبئة بصورة والشفافية بأرقام', (tester) async {
    final p = Project.blank('قصة', story);
    final l = layer('shape', 'rect');
    p.layers.add(l);
    await open(tester, p);
    await select(tester, l);
    await tester.tap(find.text('العنصر'));
    await tester.pumpAndSettle();
    await tool(tester, 'لون العنصر');
    await tap(tester, find.text('مركبة'));
    await tap(tester, find.byKey(const ValueKey('blend-0')));
    await tap(tester, find.byKey(const ValueKey('color-mix')));
    await tap(tester, find.byKey(const ValueKey('mix-radial')));
    expect(l.data['blendType'], 'radial');
    await tap(tester, find.byKey(const ValueKey('mix-back')));
    expect(find.byKey(const ValueKey('color-fill')), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('panel-back')));
    // «ضبط» أول الشريط فنرجع إليه
    final row = find.descendant(
        of: find.byType(ToolRow), matching: find.byType(Scrollable));
    await tester.scrollUntilVisible(find.text('ضبط'), -80, scrollable: row);
    await tap(tester, find.text('ضبط'));
    await tap(tester, find.text('الشفافية'));
    await tap(tester, find.byKey(const ValueKey('opacity-60')));
    expect(l.number('opacity'), 0.6);
    // القيم الجديدة تحفظ مع المشروع
    final back = Project.fromJson(p.toJson());
    expect(back.layers.single.data['blendType'], 'radial');
    expect(tester.takeException(), isNull);
  });

  testWidgets('خلفية بألوان متراكبة ودرجة، والخطوط بسهم رجوع', (tester) async {
    final p = Project.blank('قصة', story);
    final l = layer('text', 'مرحبا');
    p.layers.add(l);
    await open(tester, p);
    await tool(tester, 'خلفية');
    await tap(tester, find.text('لون'));
    await tap(tester, find.text('مركبة'));
    await tap(tester, find.byKey(const ValueKey('blend-0')));
    expect(p.blend, colorBlends.values.first);
    await tap(tester, find.byKey(const ValueKey('bg-blend-sweep')));
    expect(p.blendType, 'sweep');
    expect(Project.fromJson(p.toJson()).blend, p.blend);
    await tap(tester, find.byKey(const ValueKey('panel-back')));
    await tap(tester, find.byKey(const ValueKey('panel-back')));

    await select(tester, l);
    await tester.tap(find.text('النص'));
    await tester.pumpAndSettle();
    await tool(tester, 'خط');
    expect(find.byKey(const ValueKey('font-back')), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('font-Amiri')));
    expect(l.font, 'Amiri');
    expect(tester.takeException(), isNull);
  });

  testWidgets('نوافذ المقاس والبراويز والأشكال والإيموجي بسهم رجوع',
      (tester) async {
    final p = Project.blank('قصة', story);
    p.layers.add(layer('emoji', '🔥', w: 120, h: 120));
    await open(tester, p);
    await tool(tester, 'المقاس');
    await save(tester, '10-sizes');
    await tap(tester, find.text('منشورات'));
    await tap(tester, find.text('منشور مربع'));
    expect([p.w, p.h, p.px], [800, 800, 1080]);
    expect(p.layers.first.number('y'), 400);

    await tool(tester, 'المقاس');
    await tap(tester, find.text('مقاس مخصص'));
    await save(tester, '11-custom');
    await tap(tester, find.text('استخدم 1080×1920'));
    expect([p.w, p.h], [450, 800]);

    final row = find.descendant(
        of: find.byType(ToolRow), matching: find.byType(Scrollable));
    await tester.scrollUntilVisible(find.text('برواز'), -80, scrollable: row);
    await tap(tester, find.text('برواز'));
    await save(tester, '12-frames');
    await tap(tester, find.text('زخرفية'));
    await tap(tester, find.text('محراب'));
    expect(p.layers.last.value, 'arch');

    await tap(tester, find.text('إيموجي'));
    await tap(tester, find.byKey(const ValueKey('emoji-tab-قلوب ورموز')));
    await save(tester, '13-emoji');
    await tap(tester, find.text('❤️').last);
    expect(p.layers.last.value, '❤️');
    expect(tester.takeException(), isNull);
  });
}
