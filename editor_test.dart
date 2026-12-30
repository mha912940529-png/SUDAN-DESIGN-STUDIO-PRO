import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sudan_design_studio/editor_engine.dart';
import 'package:sudan_design_studio/story/sizes.dart';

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
  await tap(tester, find.text('الطبقات'));
  await key(tester, 'layer-$row');
  await key(tester, 'layers-close');
}

Layer shape(int id) =>
    Layer.create('shape', 'rect', 540, 540, w: 400, h: 400)..data['id'] = id;

void main() {
  testWidgets('الطبقات: إخفاء ونسخ بمعرف مستقل وتراجع', (tester) async {
    final p = await open(tester, [shape(1)]);
    await tap(tester, find.text('الطبقات'));
    await key(tester, 'layer-eye-0');
    expect(p.layers.single.flag('hidden'), isTrue);
    await key(tester, 'layer-mark-0');
    await key(tester, 'layers-copy');
    expect(p.layers.length, 2);
    expect(p.layers.map((l) => l.id).toSet().length, 2);
    await tap(tester, find.byTooltip('تراجع'));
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
