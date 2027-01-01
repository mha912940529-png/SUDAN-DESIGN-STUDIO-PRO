import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/newspaper_model.dart';
import 'package:sudan_design_studio/newspaper_painters.dart';
import 'package:sudan_design_studio/newspaper_studio.dart';
import 'package:sudan_design_studio/press/dock.dart';
import 'package:sudan_design_studio/press/paths.dart';
import 'package:sudan_design_studio/settings/store.dart';

import 'studio_helpers.dart';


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

Future<List<Map<String, dynamic>>> saved() async {
  final draft =
      (await SharedPreferences.getInstance()).getString('paper_draft')!;
  final pages = (jsonDecode(draft) as Map)['pages'] as List;
  return (pages.first as List).cast<Map<String, dynamic>>();
}

Future<Map<String, dynamic>> savedPath() async =>
    (await saved()).firstWhere((e) => e['type'] == 'path');

Future<void> studio(WidgetTester tester, [List<Json> items = const []]) async {
  tester.view.physicalSize = const Size(400, 860);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(
      {'paper_draft': (NewsDoc()..addAll(items)).encode()});
  await AppSettings.instance.load();
  await tester.pumpWidget(const MaterialApp(
      home: Directionality(
          textDirection: TextDirection.rtl, child: NewspaperStudio())));
  await tester.pumpAndSettle();
}

Future<void> addPath(WidgetTester tester, String choice) async {
  await tap(tester, find.text('الأشكال'));
  await tap(tester, find.text('مسار منحني'));
  await tap(tester, find.byKey(ValueKey('path-$choice')));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('اللمس على خط القوس فقط، لا على ما بداخله', () {
    final e = pathElement(pathPresets.first, 0, 0, 300, 150);
    const size = Size(300, 150);
    expect(pathHit(e, size, const Offset(150, 3)), isTrue);
    expect(pathHit(e, size, const Offset(150, 100)), isFalse);
    e['flipY'] = true;
    expect(pathHit(e, size, const Offset(150, 147)), isTrue);
    e['flipY'] = false;
    e['fill'] = 0xFFFFFF00;
    expect(pathHit(e, size, const Offset(150, 100)), isTrue);
  });

  test('رسم الإصبع: مفتوح، ومغلق إذا رجع لبدايته', () {
    final open = freehandPath(const [
      Offset(10, 100), Offset(80, 30), Offset(150, 20), Offset(250, 90)
    ])!;
    expect(open.closed, isFalse);
    expect(open.bounds.width, 240);
    final loop = freehandPath(const [
      Offset(50, 10), Offset(100, 50), Offset(50, 100), Offset(10, 50),
      Offset(52, 14)
    ])!;
    expect(loop.closed, isTrue);
    expect(freehandPath(const [Offset(1, 1), Offset(2, 2)]), isNull);
  });

  testWidgets('قوس: إضافة وتنسيق ثم تعديل نقاطه، ويبقى بعد الحفظ', (tester) async {
    await studio(tester);
    await addPath(tester, '0');
    expect((await savedPath())['closed'], isFalse);
    await key(tester, 'dock-path-line-double');
    await key(tester, 'dock-path-end-arrow');
    var e = await savedPath();
    expect(e['line'], 'double');
    expect(e['endCap'], 'arrow');

    await key(tester, 'dock-path-mode-nodes');
    final before = (e['nodes'] as List).length;
    final node = find.byKey(const ValueKey('node-0-1-0'));
    final was = ((e['nodes'] as List)[1] as List)[1] as num;
    await tester.drag(node, const Offset(0, 40));
    await tester.pumpAndSettle();
    e = await savedPath();
    expect(((e['nodes'] as List)[1] as List)[1], greaterThan(was));
    await key(tester, 'dock-node-add');
    expect(((await savedPath())['nodes'] as List).length, before + 1);
    await key(tester, 'dock-node-delete');
    expect(((await savedPath())['nodes'] as List).length, before);
    expect(tester.takeException(), isNull);
  });

  testWidgets('رسم المسار بالإصبع يضيق المربع عليه', (tester) async {
    await studio(tester);
    await addPath(tester, 'draw');
    final box = tester.getRect(find.byKey(const ValueKey('mask-sketch')));
    final height = num_(await savedPath(), 'h');
    final gesture = await tester
        .startGesture(Offset(box.left + 20, box.center.dy));
    for (final p in [
      Offset(box.center.dx - 40, box.center.dy - 30),
      Offset(box.center.dx + 40, box.center.dy - 30),
      Offset(box.right - 20, box.center.dy),
    ]) {
      await gesture.moveTo(p);
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    final e = await savedPath();
    expect(e['closed'], isFalse);
    expect(num_(e, 'h'), lessThan(height / 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('قص الصورة التي تحت المسار بشكله', (tester) async {
    await studio(tester, [
      box('image', 120, 200, 300, 300, {'path': 'missing.png', 'fit': 'cover'})
    ]);
    await addPath(tester, '4');
    await key(tester, 'dock-path-mode-use');
    await key(tester, 'dock-path-clip');
    final items = await saved();
    final image = items.firstWhere((e) => e['type'] == 'image');
    final path = items.firstWhere((e) => e['type'] == 'path');
    expect((image['mask'] as Map)['name'], 'مسار');
    for (final k in ['x', 'y', 'w', 'h']) {
      expect(image[k], path[k], reason: k);
    }
    expect(items.indexOf(image), items.indexOf(path) - 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('صورة معاينة المسارات', (tester) async {
    tester.view.physicalSize = const Size(900, 660);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shown = GlobalKey();
    final styles = <Json>[
      {},
      {'line': 'double', 'stroke': 14.0},
      {'line': 'dashed'},
      {'line': 'dotted', 'stroke': 8.0},
      {'fill': 0xFFFFE8A3, 'color': 0xFF1F3A93},
      {'lineShadow': 12.0, 'stroke': 12.0},
      {'startCap': 'dot', 'endCap': 'arrow', 'color': 0xFF111111},
      {'endCap': 'arrow', 'stroke': 10.0},
      {'color': 0xFF0B6E4F},
    ];
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.rtl,
        child: RepaintBoundary(
            key: shown,
            child: ColoredBox(
                color: Colors.white,
                child: Wrap(spacing: 40, runSpacing: 40, children: [
                  for (final (i, p) in pathPresets.indexed)
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: SizedBox(
                          width: 240,
                          height: 160,
                          child: elementContent(
                              pathElement(p, 0, 0, 240, 160)
                                ..addAll(styles[i]),
                              const [])),
                    ),
                ])))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final image = await (shown.currentContext!.findRenderObject()!
              as RenderRepaintBoundary)
          .toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/paths.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });
  });
}
