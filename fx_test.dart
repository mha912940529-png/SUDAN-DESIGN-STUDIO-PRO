import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/newspaper_model.dart';
import 'package:sudan_design_studio/newspaper_painters.dart';
import 'package:sudan_design_studio/newspaper_studio.dart';
import 'package:sudan_design_studio/press/dock.dart';
import 'package:sudan_design_studio/press/fx.dart';
import 'package:sudan_design_studio/settings/store.dart';

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> key(WidgetTester tester, String k) async {
  final item = find.byKey(ValueKey(k));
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

Future<Map<String, dynamic>> savedImage() async {
  final draft =
      (await SharedPreferences.getInstance()).getString('paper_draft')!;
  final pages = (jsonDecode(draft) as Map)['pages'] as List;
  return (pages.first as List)
      .cast<Map<String, dynamic>>()
      .firstWhere((e) => e['type'] == 'image');
}

void main() {
  final photo = File('sample_photos/chelsea.jpg').absolute.path;
  final other = File('sample_photos/china.jpg').absolute.path;

  testWidgets('ورقة معاينة: كل تأثير على صورة حقيقية', (tester) async {
    final variants = <Map<String, dynamic>>[
      for (final type in fxKinds.keys)
        <String, dynamic>{
          'type': type,
          if (fxKinds[type]!.image) 'image': other,
        },
      {'type': 'slices', 'edge': 1, 'flat': 1},
      {'type': 'slices', 'edge': 2},
      {'type': 'geo', 'shape': 2, 'gap': 0.5},
      {'type': 'letters', 'text': 'السودان'},
    ];
    final names = [
      for (final v in variants) fxKinds[v['type']]!.name,
    ];
    const columns = 4;
    final rows = (variants.length / columns).ceil();
    // خط عربي حقيقي حتى تظهر الأسماء وتأثير الحروف في المعاينة
    await tester.runAsync(() async {
      final loader = FontLoader('Cairo');
      final fonts = Directory('assets')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.contains('Cairo') && f.path.endsWith('.ttf'));
      for (final f in fonts) {
        loader.addFont(
            Future.value(ByteData.sublistView(f.readAsBytesSync())));
      }
      await loader.load();
    });
    tester.view.physicalSize = Size(columns * 300.0, rows * 280.0);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      for (final p in [photo, other]) {
        await precacheImage(
            FileImage(File(p)), tester.element(find.byType(SizedBox)));
      }
    });
    final shot = GlobalKey();
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
            key: shot,
            child: ColoredBox(
                color: const Color(0xFFD9D9D9),
                child: Wrap(children: [
                  for (final (i, v) in variants.indexed)
                    SizedBox(
                      width: 300,
                      height: 280,
                      child: Column(children: [
                        const SizedBox(height: 8),
                        SizedBox(
                          width: 270,
                          height: 220,
                          child: applyFx({
                            'fx': v
                          },
                              Image.file(File(photo),
                                  fit: BoxFit.cover)),
                        ),
                        Text(names[i],
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: 18, color: Colors.black)),
                      ]),
                    ),
                ])))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final boundary =
          shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/fx.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });
  }, timeout: const Timeout(Duration(minutes: 2)));

  testWidgets('من الصحيفة: تأثير على صورة وتعديله ثم إزالته', (tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({
      'paper_draft': (NewsDoc()
            ..addAll([
              box('image', 150, 150, 600, 500, {'path': photo, 'name': 'صورة'})
            ]))
          .encode()
    });
    await AppSettings.instance.load();
    await tester.pumpWidget(const MaterialApp(
        home: Directionality(
            textDirection: TextDirection.rtl, child: NewspaperStudio())));
    await tester.pumpAndSettle();
    await tester.tap(
        find.byWidgetPredicate((w) =>
            w is Positioned &&
            w.key is ObjectKey &&
            ((w.key! as ObjectKey).value as Map)['name'] == 'صورة'),
        warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();

    await key(tester, 'tool-fx');
    await key(tester, 'dock-fx-slices');
    expect((await savedImage())['fx']['type'], 'slices');
    await key(tester, 'dock-fx-edge-1');
    expect((await savedImage())['fx']['edge'], 1);
    await key(tester, 'dock-fx-frames');
    await key(tester, 'dock-fx-color-${0xFFE53935}');
    expect((await savedImage())['fx']['color'], 0xFFE53935);
    await key(tester, 'dock-fx-torn');
    await key(tester, 'dock-fx-seed');
    expect((await savedImage())['fx']['seed'], 20);
    await key(tester, 'dock-fx-none');
    expect((await savedImage())['fx'], isNull);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  }, timeout: const Timeout(Duration(minutes: 2)));
}
