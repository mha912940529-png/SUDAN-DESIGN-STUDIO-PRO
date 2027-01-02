import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/collage/colors.dart';
import 'package:sudan_design_studio/collage/layouts.dart';
import 'package:sudan_design_studio/collage/studio.dart';
import 'package:sudan_design_studio/collage/view.dart';
import 'package:sudan_design_studio/editor_engine.dart';
import 'package:sudan_design_studio/newspaper_model.dart';
import 'package:sudan_design_studio/newspaper_studio.dart';
import 'package:sudan_design_studio/settings/store.dart';
import 'package:sudan_design_studio/tools_data.dart';

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> key(WidgetTester tester, String k) async {
  final item = find.byKey(ValueKey(k));
  if (item.evaluate().isEmpty) {
    await tester.scrollUntilVisible(item, 60,
        scrollable: find
            .byWidgetPredicate((w) =>
                w is Scrollable && w.axisDirection == AxisDirection.down)
            .last);
  }
  await tap(tester, item);
}

Future<Map<String, dynamic>> draft() async => (jsonDecode(
        (await SharedPreferences.getInstance()).getString(collageDraftKey)!)
    as Map)
    .cast<String, dynamic>();

void phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(400, 860);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> open(WidgetTester tester) async {
  phone(tester);
  await tester.pumpWidget(const MaterialApp(
      home: Directionality(
          textDirection: TextDirection.rtl, child: CollageStudio())));
  await tester.pumpAndSettle();
}

void main() {
  test('كل الأشكال خاناتها حقيقية وداخل المربع بأي فراغ', () {
    expect(collageLayouts.length, greaterThanOrEqualTo(40));
    expect(collageLayouts.map((l) => l.id).toSet().length,
        collageLayouts.length);
    for (final layout in collageLayouts) {
      for (final gap in const [0.0, 0.016, 0.045]) {
        final slots = layout.slots(gap);
        expect(slots.length, greaterThan(1), reason: layout.id);
        for (final (i, s) in slots.indexed) {
          final r = tightBounds(s);
          final reason = '${layout.id} #$i gap=$gap $r';
          expect(r.isEmpty, isFalse, reason: reason);
          expect(r.left, greaterThan(-0.06), reason: reason);
          expect(r.top, greaterThan(-0.06), reason: reason);
          expect(r.right, lessThan(1.06), reason: reason);
          expect(r.bottom, lessThan(1.06), reason: reason);
        }
      }
    }
  });

  test('نسخ التنسيق ينقل الألوان ولا ينقل الصور والشكل', () {
    final a = newCollage('heart')
      ..['line'] = 0xFF00FF00
      ..['sep'] = 0x80FF0000
      ..['pieces'] = {
        '1': {'c': 0xFF123456}
      };
    final b = newCollage('wheel6')
      ..['line_grad'] = {
        'colors': [1, 2],
        'type': 'linear'
      }
      ..['photos'] = <String, dynamic>{
        '0': {'path': 'x'}
      };
    applyStyle(b, styleOf(a));
    expect(b['layout'], 'wheel6');
    expect(collagePhotos(b), ['x']);
    expect(b['line'], 0xFF00FF00);
    expect(b['line_grad'], isNull);
    expect(b['sep'], 0x80FF0000);
    expect((b['pieces'] as Map)['1'], {'c': 0xFF123456});
  });

  testWidgets('الاستديو: شكل وألوان القطع والتدرج والطبقات والمفضلة', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await open(tester);
    await key(tester, 'layout-flower6');
    expect((await draft())['layout'], 'flower6');

    await key(tester, 'collage-tab-colors');
    await key(tester, 'collage-rainbow');
    var d = await draft();
    expect((d['pieces'] as Map).length, 7);
    await key(tester, 'collage-pieces-clear');

    // لمس قطعة يختارها للتلوين وحدها
    final canvas = tester.getRect(find.byKey(const ValueKey('collage-canvas')));
    await tester.tapAt(canvas.center);
    await tester.pumpAndSettle();
    await key(tester, 'swatch-${0xFFE53935}');
    d = await draft();
    // مركز الزهرة هو القطعة الأولى
    expect((d['pieces'] as Map).keys, ['0'], reason: '$d');

    await key(tester, 'collage-target-line');
    await key(tester, 'collage-stop-add');
    await key(tester, 'collage-stop-add');
    await key(tester, 'collage-grad-sweep');
    d = await draft();
    expect((d['line_grad']['colors'] as List).length, 3);
    expect(d['line_grad']['type'], 'sweep');

    await key(tester, 'collage-ring-add');
    expect((await draft())['rings'], hasLength(1));
    await key(tester, 'collage-target-sep');
    await key(tester, 'swatch-${0xFFE53935}');
    expect((await draft())['sep'], 0xFFE53935);

    await key(tester, 'collage-copy');
    // تنتظر رسالة النسخ حتى لا تغطي الأزرار
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await key(tester, 'collage-save-palette');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(collageStyleKey), isNotNull);
    expect(prefs.getStringList(collagePalettesKey), hasLength(1));

    await tap(tester, find.byKey(const ValueKey('collage-undo')));
    expect((await draft())['sep'], 0);
    await tap(tester, find.byKey(const ValueKey('collage-redo')));
    expect((await draft())['sep'], 0xFFE53935);
    await key(tester, 'collage-paste');
    await key(tester, 'collage-palette-0');
    expect(tester.takeException(), isNull);
  });

  testWidgets('المحرر: إضافة إطار من شريط الأدوات ويبقى في التصميم', (tester) async {
    SharedPreferences.setMockInitialValues({});
    phone(tester);
    final project = Project.blank('تجربة', square);
    await tester.pumpWidget(MaterialApp(
        home: Directionality(
            textDirection: TextDirection.rtl,
            child: EditorScreen(project: project))));
    await tester.pumpAndSettle();
    await tap(tester, find.text('إضافة'));
    await tap(tester, find.text('إطارات منحنية'));
    await key(tester, 'layout-heart');
    await tap(tester, find.byKey(const ValueKey('collage-done')));
    final layer = project.layers.single;
    expect(layer.type, 'collage');
    expect(layer.data['collage']['layout'], 'heart');
    expect(find.byType(CollageView), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('الصحيفة: إضافة إطار من قسم الصور ثم تراجع', (tester) async {
    SharedPreferences.setMockInitialValues(
        {'paper_draft': NewsDoc().encode()});
    await AppSettings.instance.load();
    phone(tester);
    await tester.pumpWidget(const MaterialApp(
        home: Directionality(
            textDirection: TextDirection.rtl, child: NewspaperStudio())));
    await tester.pumpAndSettle();
    await tap(tester, find.text('الصور'));
    await tap(tester, find.text('إطارات منحنية'));
    await key(tester, 'layout-swirl5');
    await tap(tester, find.byKey(const ValueKey('collage-done')));
    final draft =
        (await SharedPreferences.getInstance()).getString('paper_draft')!;
    final items = (((jsonDecode(draft) as Map)['pages'] as List).first as List)
        .cast<Map<String, dynamic>>();
    final frame = items.singleWhere((e) => e['type'] == 'collage');
    expect(frame['collage']['layout'], 'swirl5');
    expect(find.byType(CollageView), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('ورقة معاينة لكل الأشكال بالألوان', (tester) async {
    final shot = GlobalKey();
    const columns = 6;
    final rows = (collageLayouts.length / columns).ceil();
    tester.view.physicalSize = Size(columns * 200.0, rows * 200.0);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    CollageData sample(int i) {
      final d = newCollage(collageLayouts[i].id);
      if (i % 3 == 1) {
        d['sep'] = 0xFF111111;
        d['inner'] = 0.6;
        d['rings'] = [
          {'c': 0xFFD4AF37, 'w': 0.012}
        ];
      }
      if (i % 3 == 2) {
        d['line_grad'] = {
          'colors': [0xFFFF0080, 0xFF00C2FF, 0xFF7B2FF7],
          'type': 'sweep'
        };
        d['lineW'] = 0.018;
        d['pieces'] = {
          for (var n = 0; n < 24; n++)
            '$n': {'c': pieceColors[n % pieceColors.length]}
        };
      }
      return d;
    }

    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
            key: shot,
            child: ColoredBox(
                color: const Color(0xFFEFEFEF),
                child: Wrap(children: [
                  for (var i = 0; i < collageLayouts.length; i++)
                    SizedBox(
                        width: 200,
                        height: 200,
                        child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: CollageView(sample(i)))),
                ])))));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final boundary =
          shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/collage.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });
    expect(tester.takeException(), isNull);
  });

  testWidgets('صور حقيقية داخل الإطارات', (tester) async {
    const names = [
      'flower', 'chelsea', 'coffee', 'china', 'rocket', 'hubble_deep_field'
    ];
    final paths = [
      for (final n in names) File('sample_photos/$n.jpg').absolute.path
    ];
    const shown = [
      'wheel8', 'flower6', 'heart', 'swirl10', 'cring', 'honey',
      'arch5', 'frame12', 'swoosh'
    ];
    CollageData filled(int n) {
      final d = newCollage(shown[n]);
      final count = layoutById(shown[n]).slots(0.016).length;
      d['photos'] = <String, dynamic>{
        for (var i = 0; i < count; i++)
          '$i': <String, dynamic>{'path': paths[(i + n) % paths.length]}
      };
      if (n % 3 == 2) {
        d['pieces'] = <String, dynamic>{
          for (var i = 0; i < count; i++)
            '$i': <String, dynamic>{'c': pieceColors[i % pieceColors.length]}
        };
      } else if (n.isOdd) {
        d['rings'] = [
          {'c': 0xFFD4AF37, 'w': 0.012}
        ];
        d['line'] = 0xFF7A5A00;
      }
      return d;
    }

    final shot = GlobalKey();
    tester.view.physicalSize = const Size(1200, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // تُفك الصور أولاً في الزمن الحقيقي ثم تُرسم الإطارات
    await tester.pumpWidget(const SizedBox());
    await tester.runAsync(() async {
      for (final p in paths) {
        await precacheImage(
            FileImage(File(p)), tester.element(find.byType(SizedBox)));
      }
    });
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
            key: shot,
            child: ColoredBox(
                color: const Color(0xFFF4F4F4),
                child: Wrap(children: [
                  for (var n = 0; n < shown.length; n++)
                    SizedBox(
                        width: 400,
                        height: 400,
                        child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: CollageView(filled(n)))),
                ])))));
    await tester.pumpAndSettle();
    // لا علامة صورة مكسورة في أي خانة
    expect(find.byIcon(Icons.broken_image), findsNothing);
    await tester.runAsync(() async {
      final boundary =
          shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/collage_photos.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });
    expect(tester.takeException(), isNull);
  });

}
