import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/newspaper_model.dart';
import 'package:sudan_design_studio/newspaper_studio.dart';
import 'package:sudan_design_studio/press/masks.dart';
import 'package:sudan_design_studio/settings/store.dart';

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

Future<void> key(WidgetTester tester, String k) =>
    tap(tester, find.byKey(ValueKey(k)));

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
        for (final g in maskCatalog.values) ...g.entries
      ];
      expect(all.length, greaterThanOrEqualTo(35));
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
        expect(inside, inExclusiveRange(40, 600), reason: m.key);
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
    splitAfter(paths[0], 0);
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
}
