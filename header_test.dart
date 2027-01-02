import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/newspaper_model.dart';
import 'package:sudan_design_studio/newspaper_studio.dart';
import 'package:sudan_design_studio/press/page_header.dart';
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
            .byWidgetPredicate((w) =>
                w is Scrollable && w.axisDirection == AxisDirection.down)
            .last);
  }
  await tap(tester, item);
}

Future<List<dynamic>> savedPages() async => (jsonDecode(
        (await SharedPreferences.getInstance()).getString('paper_draft')!)
    as Map)['pages'] as List<dynamic>;

void main() {
  testWidgets('ورقة معاينة: كل رؤوس الصفحات بالعنوان', (tester) async {
    expect(headerStyles.length, greaterThanOrEqualTo(50));
    // خط عربي حقيقي حتى تظهر العناوين في المعاينة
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
    const columns = 2;
    final rows = (headerStyles.length / columns).ceil();
    tester.view.physicalSize = Size(columns * 520.0, rows * 66.0);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shot = GlobalKey();
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
            key: shot,
            child: ColoredBox(
                color: Colors.white,
                child: Wrap(children: [
                  for (var i = 0; i < headerStyles.length; i++)
                    SizedBox(
                      width: 520,
                      height: 66,
                      child: Center(
                        child: CustomPaint(
                          size: const Size(480, 52),
                          painter: HeaderPainter(newHeader(i)
                            ..['title'] = i.isOdd ? 'الرياضة' : 'أخبار محلية'
                            ..['showNumber'] = i % 5 == 0
                            ..['showSide'] = i % 7 == 0
                            ..['side'] = '2 يناير'),
                        ),
                      ),
                    ),
                ])))));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final boundary =
          shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/headers.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });
  }, timeout: const Timeout(Duration(minutes: 2)));

  testWidgets('من الصحيفة: رأس لكل الصفحات الداخلية بأرقامها', (tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final doc = NewsDoc();
    doc.pages
      ..add(<dynamic>[])
      ..add(<dynamic>[]);
    SharedPreferences.setMockInitialValues({'paper_draft': doc.encode()});
    await AppSettings.instance.load();
    await tester.pumpWidget(const MaterialApp(
        home: Directionality(
            textDirection: TextDirection.rtl, child: NewspaperStudio())));
    await tester.pumpAndSettle();
    await tap(tester, find.text('الزخارف'));
    await tap(tester, find.text('رؤوس الصفحات'));

    await key(tester, 'header-style-5');
    await key(tester, 'header-tab-text');
    await tester.enterText(
        find.byWidgetPredicate((w) =>
            w is TextFormField && '${w.key}'.contains('header-field-title')),
        'اقتصاد');
    await key(tester, 'header-showNumber');
    await key(tester, 'header-tab-colors');
    await key(tester, 'header-palette-2');
    await key(tester, 'header-tab-shape');
    await key(tester, 'header-flipV');
    await key(tester, 'header-undo');
    await key(tester, 'header-all');

    var pages = await savedPages();
    expect(pages[0], isEmpty);
    for (final i in [1, 2]) {
      final header = (pages[i] as List).single as Map;
      expect(header['type'], 'header');
      expect(header['header']['title'], 'اقتصاد');
      expect(header['header']['style'], 5);
      expect(header['header']['number'], '${i + 1}');
      expect(header['header']['c1'], headerPalettes.values.elementAt(2)[0]);
      expect(header['header']['flipV'], false);
    }

    // الإضافة مرة ثانية تستبدل ولا تكرر
    await tap(tester, find.text('رؤوس الصفحات'));
    await key(tester, 'header-all');
    pages = await savedPages();
    expect(pages[1], hasLength(1));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  }, timeout: const Timeout(Duration(minutes: 2)));
}
