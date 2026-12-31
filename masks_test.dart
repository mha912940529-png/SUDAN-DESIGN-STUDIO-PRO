import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/newspaper_model.dart';
import 'package:sudan_design_studio/newspaper_painters.dart';
import 'package:sudan_design_studio/newspaper_studio.dart';
import 'package:sudan_design_studio/press/dock.dart';
import 'package:sudan_design_studio/press/masks.dart';
import 'package:sudan_design_studio/settings/store.dart';

import 'studio_helpers.dart';

Future<Map<String, dynamic>> first() async {
  final draft =
      (await SharedPreferences.getInstance()).getString('paper_draft')!;
  final pages = (jsonDecode(draft) as Map)['pages'] as List;
  return (pages.first as List).first as Map<String, dynamic>;
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> key(WidgetTester tester, String k) async {
  final item = find.byKey(ValueKey(k));
  if (k.startsWith('tool-')) await revealElementTool(tester, item);
  // اللوحة صغيرة وثابتة: ما لم يظهر يُمرر إليه
  final built = find.byKey(ValueKey(k), skipOffstage: false);
  if (item.evaluate().isEmpty && built.evaluate().isNotEmpty) {
    await tester.ensureVisible(built);
    await tester.pumpAndSettle();
  }
  if (item.evaluate().isEmpty) {
    await tester.scrollUntilVisible(item, 40,
        scrollable: find
            .descendant(
                of: find.byType(DockPanel),
                matching: find.byWidgetPredicate((w) =>
                    w is Scrollable && w.axisDirection == AxisDirection.down))
            .first);
  }
  await tap(tester, item);
}

Future<void> open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(400, 860);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final doc = NewsDoc()
    ..addAll([
      shapeBox('rect', 150, 300, 240, 240, 0xFF2D7FF9)..['name'] = 'مربع'
    ]);
  SharedPreferences.setMockInitialValues({'paper_draft': doc.encode()});
  await AppSettings.instance.load();
  await tester.pumpWidget(const MaterialApp(
      home: Directionality(
          textDirection: TextDirection.rtl, child: NewspaperStudio())));
  await tester.pumpAndSettle();
  await tester.tapAt(tester.getCenter(find.byWidgetPredicate((w) =>
      w is Positioned &&
      w.key is ObjectKey &&
      ((w.key! as ObjectKey).value as Map)['name'] == 'مربع')));
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
  await key(tester, 'tool-mask');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('كل الأقنعة الجاهزة لها شكل حقيقي، وورقة معاينة', (tester) async {
    await tester.runAsync(() async {
      final all = [
        for (final g in allMasks.values) ...g.entries
      ];
      expect(all.length, greaterThanOrEqualTo(70));
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const cell = 110.0, cols = 7;
      final rows = (all.length / cols).ceil();
      canvas.drawColor(Colors.white, BlendMode.src);
      for (final (i, m) in all.indexed) {
        final path = contourPath(m.value(), const Size(100, 100));
        var inside = 0;
        for (var x = 2; x < 100; x += 4) {
          for (var y = 2; y < 100; y += 4) {
            if (path.contains(Offset(x.toDouble(), y.toDouble()))) inside++;
          }
        }
        expect(inside, inExclusiveRange(40, 620), reason: m.key);
        canvas.drawPath(
            path.shift(Offset(i % cols * cell + 5, i ~/ cols * cell + 5)),
            Paint()..color = const Color(0xFF0F52D9));
      }
      final image = await recorder
          .endRecording()
          .toImage((cell * cols).round(), (cell * rows).round());
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/previews').createSync(recursive: true);
      File('build/previews/masks.png')
          .writeAsBytesSync(data!.buffer.asUint8List());
    });
  });

  test('إضافة نقطة لا تغير الشكل، والزاوية تصير ناعمة والعكس', () {
    final paths = maskCatalog['دوائر']!['دائرة']!();
    final before = contourPath(paths, const Size(100, 100));
    splitNode(paths[0], 0);
    expect(paths[0].length, 5);
    final after = contourPath(paths, const Size(100, 100));
    for (var x = 5; x < 100; x += 10) {
      for (var y = 5; y < 100; y += 10) {
        final p = Offset(x.toDouble(), y.toDouble());
        expect(after.contains(p), before.contains(p), reason: '$p');
      }
    }
    final square = [polygon([0, 0, 1, 0, 1, 1, 0, 1])];
    toggleSmooth(square[0], 1);
    expect(square[0][1][2], isNot(square[0][1][0]));
    toggleSmooth(square[0], 1);
    expect(square[0][1][2], square[0][1][0]);
  });

  testWidgets('قناع جاهز وتنعيم وعكس ثم تراجع وإعادة', (tester) async {
    await open(tester);
    await key(tester, 'dock-group-دوائر');
    await key(tester, 'dock-mask-0');
    expect((await first())['mask']['name'], 'دائرة');
    await key(tester, 'dock-mask-invert');
    expect((await first())['mask']['invert'], isTrue);
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect((await first())['mask']['invert'], isNot(true));
    await tester.tap(find.text('إعادة'));
    await tester.pumpAndSettle();
    expect((await first())['mask']['invert'], isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('تعديل النقاط: سحب وإضافة وحذف، ويبقى بعد الحفظ', (tester) async {
    await open(tester);
    await key(tester, 'dock-mask-nodes');
    var paths = contoursOf((await first())['mask'] as Map);
    expect(paths[0].length, 4);
    await tester.drag(
        find.byKey(const ValueKey('node-0-0-0')), const Offset(30, 25));
    await tester.pumpAndSettle();
    paths = contoursOf((await first())['mask'] as Map);
    expect(paths[0][0][0], greaterThan(0.05));
    expect(paths[0][0][1], greaterThan(0.05));
    await key(tester, 'dock-node-smooth');
    paths = contoursOf((await first())['mask'] as Map);
    expect(paths[0][0][4], isNot(paths[0][0][0]));
    await key(tester, 'dock-node-add');
    expect(contoursOf((await first())['mask'] as Map)[0].length, 5);
    await key(tester, 'dock-node-delete');
    expect(contoursOf((await first())['mask'] as Map)[0].length, 4);
    // المشروع المحفوظ يعاد فتحه بالقناع نفسه
    final saved =
        (await SharedPreferences.getInstance()).getString('paper_draft')!;
    final again = NewsDoc()..load(saved);
    expect(contoursOf((again.items.first as Map)['mask'] as Map)[0].length, 4);
    expect(tester.takeException(), isNull);
  });

  testWidgets('رسم القناع بالإصبع', (tester) async {
    await open(tester);
    await key(tester, 'dock-mask-draw');
    final box = tester.getRect(find.byKey(const ValueKey('mask-sketch')));
    final gesture = await tester.startGesture(
        Offset(box.center.dx, box.top + 8));
    for (final p in [
      Offset(box.right - 8, box.center.dy),
      Offset(box.center.dx, box.bottom - 8),
      Offset(box.left + 8, box.center.dy),
      Offset(box.center.dx - 4, box.top + 10),
    ]) {
      await gesture.moveTo(p);
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    final mask = (await first())['mask'] as Map;
    expect(mask['name'], 'رسم حر');
    expect(contoursOf(mask)[0].length, greaterThanOrEqualTo(3));
    expect(tester.takeException(), isNull);
  });

  final long = List.generate(
          25, (i) => 'سؤال عن العمل؟ أجاب الضيف بأن المرحلة الأولى اكتملت.')
      .join(' ');

  test('حوار طويل في ٣ أعمدة يظهر كله مهما تغير الخط أو المربع', () {
    final e = textBox(20, 40, 550, 200, long, size: 11)
      ..['columns'] = 3
      ..['auto'] = 'height';
    final items = <dynamic>[e];
    expect(textFits(e, items), isFalse);
    expect(fitTexts(items, 842), isTrue);
    expect(textFits(e, items), isTrue);
    final tall = num_(e, 'h');
    // لا حاجة لإعادة الحساب دون تغيير
    expect(fitTexts(items, 842), isFalse);
    // خط أصغر: المربع يقصر
    e['size'] = 8.0;
    fitTexts(items, 842);
    expect(num_(e, 'h'), lessThan(tall));
    expect(textFits(e, items), isTrue);
    // خط أكبر من أن تسعه الصفحة: يصغر حتى يظهر كله
    e['size'] = 40.0;
    fitTexts(items, 842);
    expect(num_(e, 'size'), lessThan(40));
    expect(textFits(e, items), isTrue);
    // سحب المربع: الخط يتكيف معه
    e['h'] = 300.0;
    fitTexts(items, 842);
    expect(e['auto'], 'size');
    expect(num_(e, 'h'), 300);
    expect(textFits(e, items), isTrue);
    expect(textFits(e, items, size: num_(e, 'size') + 1), isFalse);
  });

  testWidgets('النص كتلة داخل دائرة يملؤها', (tester) async {
    final e = textBox(100, 200, 400, 400, long, size: 12)
      ..['mask'] = namedMask('دائرة')
      ..['align'] = 'justify'
      ..['auto'] = 'size';
    final items = <dynamic>[e];
    fitTexts(items, 842);
    expect(textFits(e, items), isTrue);
    final square = Map<String, dynamic>.from(e)..remove('mask');
    // الدائرة أصغر من المربع فخطها أصغر
    final other = <dynamic>[square..remove('fitBox')..remove('fitKey')];
    fitTexts(other, 842);
    expect(num_(e, 'size'), lessThan(num_(square, 'size')));
    await tester.pumpWidget(MaterialApp(
        home: Center(
            child: SizedBox(
                width: 400,
                height: 400,
                child: RepaintBoundary(
                    key: const ValueKey('shot'),
                    child: ColoredBox(
                        color: Colors.white,
                        child: elementContent(e, items)))))));
    final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const ValueKey('shot')));
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory('build/previews').createSync(recursive: true);
      File('build/previews/circle-text.png')
          .writeAsBytesSync(data!.buffer.asUint8List());
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('من الأدوات: حوار ٣ أعمدة ثم نص في دائرة', (tester) async {
    await open(tester);
    await key(tester, 'dock-back');
    await tap(tester, find.text('تم'));
    await pressOn(tester, find.text('النصوص'));
    await revealTool(tester, find.text('حوار ٣ أعمدة'));
    await tap(tester, find.text('حوار ٣ أعمدة'));
    await tester.enterText(find.byType(TextField).last, long);
    await tap(tester, find.text('موافق'));
    final draft =
        (await SharedPreferences.getInstance()).getString('paper_draft')!;
    final doc = NewsDoc()..load(draft);
    final text = doc.items.cast<Json>().firstWhere((i) => i['type'] == 'text');
    expect(text['columns'], 3);
    expect(textFits(text, doc.items), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('لوحة أعمدة وأشكال للنص المحدد في الصحيفة', (tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final words = List.filled(20, 'خبر للتجربة في الصحيفة').join(' ');
    final doc = NewsDoc()
      ..addAll([textBox(100, 200, 300, 200, words)..['name'] = 'خبر']);
    SharedPreferences.setMockInitialValues({'paper_draft': doc.encode()});
    await AppSettings.instance.load();
    await tester.pumpWidget(const MaterialApp(
        home: Directionality(
            textDirection: TextDirection.rtl, child: NewspaperStudio())));
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.byWidgetPredicate((w) =>
        w is Positioned &&
        w.key is ObjectKey &&
        ((w.key! as ObjectKey).value as Map)['name'] == 'خبر')));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await key(tester, 'tool-shapes');
    await key(tester, 'box-col-3');
    expect((await first())['columns'], 3);
    await key(tester, 'box-shape-0');
    final shaped = await first();
    expect((shaped['mask'] as Map)['name'], 'دائرة');
    expect(shaped['columns'], 1);
    await key(tester, 'box-free');
    expect((await first())['mask'], isNull);
    expect(tester.takeException(), isNull);
  });
}
