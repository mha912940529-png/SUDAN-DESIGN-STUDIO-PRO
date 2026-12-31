import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/clippings/painter.dart';
import 'package:sudan_design_studio/clippings/catalog.dart';
import 'package:sudan_design_studio/export_sheet.dart';
import 'package:sudan_design_studio/newspaper_model.dart';
import 'package:sudan_design_studio/newspaper_studio.dart';
import 'package:sudan_design_studio/press/dock.dart';
import 'package:sudan_design_studio/press/encoders.dart';
import 'package:sudan_design_studio/press/layers.dart';
import 'package:sudan_design_studio/press/output.dart';
import 'package:sudan_design_studio/press/perspective.dart';
import 'package:sudan_design_studio/settings/store.dart';

import 'studio_helpers.dart';

// صورة اختبار: نصف أحمر ونصف أزرق
Uint8List half(int w, int h) {
  final out = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * 4;
      out[i] = x < w / 2 ? 230 : 20;
      out[i + 1] = 30;
      out[i + 2] = x < w / 2 ? 20 : 220;
      out[i + 3] = 255;
    }
  }
  return out;
}

bool has(Uint8List bytes, String text) {
  final needle = utf8.encode(text);
  outer:
  for (var i = 0; i <= bytes.length - needle.length; i++) {
    for (var j = 0; j < needle.length; j++) {
      if (bytes[i + j] != needle[j]) continue outer;
    }
    return true;
  }
  return false;
}

Uint8List profile() {
  final bytes = Uint8List(200);
  bytes.setAll(16, ascii.encode('RGB '));
  bytes.setAll(36, ascii.encode('acsp'));
  return bytes;
}

Future<List<Map<String, dynamic>>> onPage() async {
  final draft =
      (await SharedPreferences.getInstance()).getString('paper_draft')!;
  final pages = (jsonDecode(draft) as Map)['pages'] as List;
  return (pages.first as List).cast<Map<String, dynamic>>();
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> key(WidgetTester tester, String k) async {
  final item = find.byKey(ValueKey(k));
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

// يمرر شريط الأدوات حتى يظهر الزر
Future<void> dock(WidgetTester tester, String tool) async {
  final item = find.byKey(ValueKey('tool-$tool'));
  if (item.evaluate().isEmpty) {
    final up = find.byTooltip('رجوع لأدوات العنصر');
    if (up.evaluate().isNotEmpty) await pressOn(tester, up);
    for (final g in ['shape', 'look', 'place']) {
      await pressOn(tester, find.byKey(ValueKey('dgroup-$g')));
      if (item.evaluate().isNotEmpty) break;
      await pressOn(tester, up);
    }
  }
  await tap(tester, item);
}

Future<void> open(WidgetTester tester, List<Json> items) async {
  tester.view.physicalSize = const Size(400, 860);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final doc = NewsDoc()..addAll(items);
  SharedPreferences.setMockInitialValues({'paper_draft': doc.encode()});
  await AppSettings.instance.load();
  await tester.pumpWidget(const MaterialApp(
      home: Directionality(
          textDirection: TextDirection.rtl, child: NewspaperStudio())));
  await tester.pumpAndSettle();
}

// يحدد العنصر بلمسه في الصفحة
Future<void> select(WidgetTester tester, String layer) async {
  await tester.tapAt(tester.getCenter(find.byWidgetPredicate((w) =>
      w is Positioned &&
      w.key is ObjectKey &&
      ((w.key! as ObjectKey).value as Map)['name'] == layer)));
  // العنصر يقبل النقرتين فتتأخر النقرة المفردة
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

Json shape(String name, double y) =>
    shapeBox('rect', 150, y, 200, 120, 0xFF2D7FF9)..['name'] = name;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('JPEG يقرأ صحيحاً بكل أنواع الاختزال', () async {
    Directory('build/previews').createSync(recursive: true);
    final rgba = half(37, 29);
    final sizes = <String, int>{};
    for (final sampling in chromaSamplings.keys) {
      final bytes = encodeJpeg(rgba, 37, 29,
          quality: 95,
          sampling: sampling,
          dpi: 300,
          icc: profile(),
          comment: 'عنوان');
      sizes[sampling] = bytes.length;
      File('build/previews/jpeg-${sampling.replaceAll(':', '')}.jpg')
          .writeAsBytesSync(bytes);
      // فك الترميز بمكتبة libjpeg داخل المحرك
      final out = await decodeRaw(bytes);
      expect((out.width, out.height), (37, 29), reason: sampling);
      final left = (14 * 37 + 5) * 4, right = (14 * 37 + 31) * 4;
      expect(out.rgba[left], greaterThan(190), reason: sampling);
      expect(out.rgba[left + 2], lessThan(70), reason: sampling);
      expect(out.rgba[right + 2], greaterThan(180), reason: sampling);
      expect(out.rgba[right], lessThan(70), reason: sampling);
      expect(bytes.sublist(13, 18), [1, 1, 44, 1, 44], reason: 'DPI');
      expect(has(bytes, 'ICC_PROFILE'), isTrue);
      expect(has(bytes, 'عنوان'), isTrue);
    }
    final big = half(400, 300);
    expect(encodeJpeg(big, 400, 300, sampling: '4:2:0').length,
        lessThan(encodeJpeg(big, 400, 300, sampling: '4:4:4').length));
    expect(encodeJpeg(big, 400, 300, quality: 30).length,
        lessThan(encodeJpeg(big, 400, 300, quality: 95).length));
  });

  test('TIFF وPNG يحفظان البكسلات والبيانات', () {
    final rgba = half(20, 10);
    final tiff = encodeTiff(rgba, 20, 10,
        dpi: 300, icc: profile(), title: 'العنوان', author: 'كاتب');
    final back = img.decodeTiff(tiff)!;
    expect((back.width, back.height), (20, 10));
    expect(back.getPixel(2, 5).r, 230);
    expect(back.getPixel(18, 5).b, 220);
    expect(has(tiff, 'العنوان'), isTrue);

    final plain = img.encodePng(img.Image.fromBytes(
        width: 20, height: 10, bytes: rgba.buffer, numChannels: 4));
    final png = pngWithInfo(plain,
        dpi: 300, icc: profile(), title: 'العنوان', author: 'كاتب');
    expect(img.decodePng(png)!.getPixel(2, 5).r, 230);
    for (final word in ['pHYs', 'iCCP', 'iTXt', 'العنوان', 'كاتب']) {
      expect(has(png, word), isTrue, reason: word);
    }
  });

  test('الصفحات المتقابلة: الأولى وحدها ثم زوجان والأولى على اليمين', () {
    expect(spreadGroups([0, 1, 2, 3, 4]), [
      [0],
      [1, 2],
      [3, 4],
    ]);
    Raw solid(int v) => (
          rgba: Uint8List.fromList(List.filled(4 * 4 * 4, v)),
          width: 4,
          height: 4
        );
    final joined = joinSpread([solid(10), solid(200)]);
    expect((joined.width, joined.height), (8, 4));
    expect(joined.rgba[0], 200);
    expect(joined.rgba[7 * 4], 10);
    expect(isRgbProfile(profile()), isTrue);
    expect(isRgbProfile(Uint8List(200)), isFalse);
  });

  test('المنظور: الزوايا تنتقل لمواضعها وتصحيح الميل يفرد الشكل', () {
    final quad = quadOf([0.1, 0.1, -0.2, 0, 0, 0, 0, -0.1], 100, 80);
    final m = homography(100, 80, quad);
    for (final (from, to) in [
      (Offset.zero, quad[0]),
      (const Offset(100, 0), quad[1]),
      (const Offset(100, 80), quad[2]),
      (const Offset(0, 80), quad[3]),
    ]) {
      expect((project(m, from) - to).distance, lessThan(0.001));
    }
    // النصف الأيمن من الصورة يصبح صورة زرقاء كاملة
    final flat = rectify(half(40, 20), 40, 20, const [
      Offset(0.6, 0),
      Offset(1, 0),
      Offset(1, 1),
      Offset(0.6, 1),
    ]);
    expect((flat.width, flat.height), (16, 20));
    expect(flat.rgba[2], 220);
    expect(flat.rgba[0], 20);
  });

  testWidgets('الشريط: الشفافية والحدود والقص والألوان وإعادة الأصل',
      (tester) async {
    await open(tester, [shape('مربع', 200)]);
    expect(find.byKey(const ValueKey('dock')), findsNothing);
    await select(tester, 'مربع');
    expect(find.byKey(const ValueKey('dock')), findsOneWidget);

    await dock(tester, 'opacity');
    await key(tester, 'dock-opacity-40');
    expect((await onPage()).single['opacity'], 0.4);

    await dock(tester, 'stroke');
    await key(tester, 'dock-line-dashed');
    var e = (await onPage()).single;
    expect(e['borderStyle'], 'dashed');
    expect(e['border'], 3.0);

    await dock(tester, 'cut');
    await key(tester, 'dock-shape-star');
    expect((await onPage()).single['clipShape'], 'star');

    await dock(tester, 'color');
    await tap(tester, find.byKey(const ValueKey('swatch-4278221373')).first);
    expect((await onPage()).single['color'], 4278221373);
    await key(tester, 'dock-keep');
    expect(find.byKey(const ValueKey('dock-fav-4278221373')), findsOneWidget);

    await key(tester, 'dock-reset-all');
    e = (await onPage()).single;
    for (final k in ['opacity', 'border', 'borderStyle', 'clipShape']) {
      expect(e.containsKey(k), isFalse, reason: k);
    }
    // سهم الرجوع يغلق اللوحة ويعيد الأقسام
    await key(tester, 'dock-back');
    await dock(tester, 'done');
    expect(find.byKey(const ValueKey('dock')), findsNothing);
    expect(find.text('الصفحات'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('الشريط: المنظور بالمقابض والأشكال الجاهزة وRESET',
      (tester) async {
    await open(tester, [shape('مربع', 250)]);
    await select(tester, 'مربع');
    await dock(tester, 'persp');
    await key(tester, 'dock-persp-0');
    expect((await onPage()).single['persp'], perspectivePresets.values.first);
    await key(tester, 'dock-persp-reset');
    expect((await onPage()).single.containsKey('persp'), isFalse);
    final finger = await tester
        .startGesture(tester.getCenter(find.byKey(const ValueKey('persp-0'))));
    for (var i = 0; i < 6; i++) {
      await finger.moveBy(const Offset(5, 4));
      await tester.pump();
    }
    await finger.up();
    await tester.pumpAndSettle();
    final p = (await onPage()).single['persp'] as List;
    expect(p[0], greaterThan(0));
    expect(p[1], greaterThan(0));
    expect(p[2], 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('الشريط: الموضع والمحاذاة والتدوير والنسخ', (tester) async {
    await open(tester, [shape('مربع', 250)]);
    await select(tester, 'مربع');
    await dock(tester, 'position');
    await key(tester, 'dock-move-right');
    var e = (await onPage()).single;
    expect(num_(e, 'x'), closeTo(150 + ptPerMm, 0.001));
    await key(tester, 'dock-align-left');
    expect((await onPage()).single['x'], pageMargin);
    await key(tester, 'dock-tab-rotate');
    await key(tester, 'dock-turn-15');
    expect((await onPage()).single['angle'], 15.0);
    await key(tester, 'dock-tab-zoom');
    await key(tester, 'dock-bigger');
    expect(num_((await onPage()).single, 'w'), closeTo(210, 0.001));
    await key(tester, 'dock-tab-order');
    await key(tester, 'dock-duplicate');
    expect((await onPage()).length, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('زر رجوع الهاتف يغلق اللوحة ولا يغادر المحرر', (tester) async {
    await open(tester, [shape('مربع', 250)]);
    await select(tester, 'مربع');
    await dock(tester, 'opacity');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(NewspaperStudio), findsOneWidget);
    expect(find.byKey(const ValueKey('dock-back')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('مدير الطبقات: إخفاء وقفل وتسمية وتجميع ونسخ وحذف',
      (tester) async {
    await open(tester, [shape('أ', 100), shape('ب', 300), shape('ج', 500)]);
    await select(tester, 'أ');
    await dock(tester, 'layers');
    expect(find.byType(LayersManager), findsOneWidget);
    // القائمة من الأمام للخلف: ج ثم ب ثم أ
    await key(tester, 'layer-eye-0');
    expect((await onPage())[2]['hidden'], isTrue);
    await key(tester, 'layer-lock-1');
    expect((await onPage())[1]['locked'], isTrue);
    await key(tester, 'layer-rename-2');
    await tester.enterText(
        find.byKey(const ValueKey('layer-name')), 'الأساس');
    await tap(tester, find.text('موافق'));
    expect((await onPage())[0]['name'], 'الأساس');
    await key(tester, 'layer-mark-0');
    await key(tester, 'layer-mark-1');
    await key(tester, 'layers-group');
    var items = await onPage();
    expect(items[1]['group'], isNotNull);
    expect(items[1]['group'], items[2]['group']);
    await key(tester, 'layers-ungroup');
    expect((await onPage())[1]['group'], isNull);
    await key(tester, 'layers-copy');
    expect((await onPage()).length, 5);
    await key(tester, 'layers-delete');
    expect((await onPage()).length, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('المنظور: اتجاه الظل والمجسم ثلاثي الأبعاد', (tester) async {
    await open(tester, [shape('مربع', 250)]);
    await select(tester, 'مربع');
    await dock(tester, 'persp');
    await key(tester, 'dock-view-shadow');
    await key(tester, 'dock-shadow-dir-8');
    var e = (await onPage()).first;
    expect(e['shadowOn'], isTrue);
    expect(e['shadowAngle'], 45);
    await key(tester, 'dock-shadow-off');
    expect((await onPage()).first['shadowOn'], isNull);
    await key(tester, 'dock-view-3d');
    await key(tester, 'dock-solid-4');
    e = (await onPage()).first;
    expect(e['tiltX'], 22);
    expect(e['depth'], 6);
    expect((e['persp'] as List).length, 8);
    await key(tester, 'dock-solid-0');
    e = (await onPage()).first;
    expect(e['persp'], isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('الصورة تأخذ شكل العنصر وورق القصاصة', (tester) async {
    await tester.runAsync(() async {
      final dir = await Directory.systemTemp.createTemp('fill');
      final file = File('${dir.path}/half.png')
        ..writeAsBytesSync(img.encodePng(img.Image.fromBytes(
            width: 200,
            height: 200,
            bytes: half(200, 200).buffer,
            numChannels: 4)));
      Directory('build/previews').createSync(recursive: true);
      final design = clipDesigns.indexWhere((d) => d.name == 'كشف جديد');
      final e = clippingElement(design < 0 ? 0 : design, 0, 0, 300);
      final plain = await renderClipping(e, 600);
      e['paperImage'] = file.path;
      final filled = await renderClipping(e, 600);
      File('build/previews/fill-plain.png').writeAsBytesSync(plain);
      File('build/previews/fill-paper.png').writeAsBytesSync(filled);
      final a = img.decodePng(plain)!, b = img.decodePng(filled)!;
      var changed = 0;
      for (var y = 0; y < a.height; y += 4) {
        for (var x = 0; x < a.width; x += 4) {
          if ((a.getPixel(x, y).g - b.getPixel(x, y).g).abs() > 60) changed++;
        }
      }
      expect(changed, greaterThan(200));
    });
  });

  testWidgets('الطبقات شريط جانبي والصفحة ظاهرة', (tester) async {
    await open(tester, [shape('مربع', 250)]);
    await select(tester, 'مربع');
    await dock(tester, 'layers');
    expect(find.byType(LayersManager), findsOneWidget);
    expect(tester.getSize(find.byType(LayersManager)).width, lessThan(200));
    await key(tester, 'layers-close');
    expect(find.byType(LayersManager), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('شاشة التصدير: الصيغ وخياراتها', (tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ExportOptions? result;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                    onPressed: () async => result = await showExportSheet(
                        context, 4, 0,
                        width: 595, height: 842, estimate: (o) async => 2048),
                    child: const Text('افتح'))))));
    await tap(tester, find.text('افتح'));
    // الضبطة الجاهزة تغير الصيغة والدقة، وأزرار الحفظ ظاهرة دون تمرير
    await key(tester, 'preset-print');
    expect(find.text('حفظ').hitTestable(), findsOneWidget);
    await tap(tester, find.text('JPG'));
    await key(tester, 'export-more');
    await tap(tester, find.text('4:1:1'));
    await tap(tester, find.text('600'));
    expect(find.textContaining('أقصى ما يتحمله'), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('export-spreads')));
    await tester.enterText(
        find.byKey(const ValueKey('export-title')), 'العدد الأول');
    await key(tester, 'export-size');
    expect(find.textContaining('2 ك.ب'), findsOneWidget);
    await tap(tester, find.text('حفظ'));
    expect(result!.format, 'jpg');
    expect(result!.sampling, '4:1:1');
    expect(result!.dpi, 600);
    expect(result!.spreads, isTrue);
    expect(result!.title, 'العدد الأول');

    await tap(tester, find.text('افتح'));
    await tap(tester, find.text('WEBP'));
    await key(tester, 'export-more');
    expect(find.byKey(const ValueKey('export-title')), findsNothing);
    expect(find.textContaining('ICC'), findsNothing);
    await tap(tester, find.text('TIFF'));
    expect(find.byKey(const ValueKey('export-quality')), findsNothing);
    expect(find.textContaining('ICC'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
