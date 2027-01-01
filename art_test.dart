import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sudan_design_studio/art/art_engine.dart';
import 'package:sudan_design_studio/art/art_layers.dart';
import 'package:sudan_design_studio/art/art_render.dart';
import 'package:sudan_design_studio/art/art_studio.dart';
import 'package:sudan_design_studio/photo_ops.dart';
import 'package:sudan_design_studio/photo_render.dart';
import 'package:sudan_design_studio/smart_cutout.dart';

const photoPath = 'test_assets/portrait.jpg';
const cutoutPath = 'test_assets/cutout.png';

Future<ui.Image> load(String path) async => toImage(
    await decodePixels(File(path).readAsBytesSync(), maxSide: 2000));

Future<Uint8List> png(ui.Image image) async =>
    (await image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();

double difference(Pixels a, Pixels b) {
  var sum = 0;
  for (var i = 0; i < a.data.length; i++) {
    sum += (a.data[i] - b.data[i]).abs();
  }
  return sum / a.data.length;
}

void main() {
  test('إذا تعذر النموذج المنزّل يُستخدم المدمج', () async {
    Future<List<double>> fails() async => throw Exception('لم ينزل');
    expect(await bestMask(fails, () async => [1.0, 0.0]), [1.0, 0.0]);
    // نموذج لم يجد شيئاً ينتقل أيضاً للمدمج
    expect(await bestMask(() async => [0.0], () async => [0.9]), [0.9]);
    expect(await bestMask(() async => [0.8], fails), [0.8]);
    await expectLater(
        bestMask(fails, () async => [0.1]),
        throwsA(predicate((e) => '$e'.contains('شخص'))));
  });

  test('قناع أصغر من الصورة يمط إلى مقاسها', () {
    final out = resizeMask([0, 1, 0, 1], 2, 2, 4, 4);
    expect(out.length, 16);
    expect(out[0], 0);
    expect(out[3], 1);
    expect(out[1], closeTo(0.25, 0.001));
  });

  test('المرشح الزيتي يبقي الحواف ويمهد المساحات', () {
    // نصف أسود ونصف أبيض مع تشويش خفيف
    final rnd = Random(3);
    final data = Uint8List(40 * 20 * 4);
    for (var y = 0; y < 20; y++) {
      for (var x = 0; x < 40; x++) {
        final v = (x < 20 ? 30 : 220) + rnd.nextInt(20);
        data.setAll((y * 40 + x) * 4, [v, v, v, 255]);
      }
    }
    final out = kuwahara(Pixels(40, 20, data), 4);
    expect(out.data[(10 * 40 + 19) * 4], lessThan(60));
    expect(out.data[(10 * 40 + 20) * 4], greaterThan(200));
  });

  test('ضربات الفرشاة تتكرر بنفس البذرة وتتخطى الشفاف', () {
    final data = Uint8List(60 * 60 * 4);
    for (var y = 0; y < 60; y++) {
      for (var x = 0; x < 30; x++) {
        data.setAll((y * 60 + x) * 4, [200, 40, 40, 255]);
      }
    }
    final job = StrokeJob(Pixels(60, 60, data), seed: 5);
    final a = brushStrokes(job), b = brushStrokes(job);
    expect(a, isNotEmpty);
    expect(a.length, b.length);
    expect(a.first.x, b.first.x);
    expect(a.every((s) => s.x < 30), isTrue);
  });

  testWidgets('كل نمط يرسم عملاً مختلفاً عن الأصل', (tester) async {
    await tester.runAsync(() async {
      final source =
          await ArtSource.create(await load(photoPath), await load(cutoutPath));
      expect(source.bounds.width, inExclusiveRange(0.3, 1.01));
      final other = await load(photoPath);
      final original = await readPixels(await load(photoPath));
      Directory('build/previews').createSync(recursive: true);
      for (final style in artStyles) {
        final image = await renderArt(source, style, const ArtParams(),
            maxSide: 512, extras: [if (style.id == 'dx_photo') other]);
        File('build/previews/art_${style.id}.png')
            .writeAsBytesSync(await png(image));
        final pixels = await readPixels(image);
        expect([pixels.w, pixels.h], [original.w, original.h],
            reason: style.id);
        expect(difference(pixels, original), greaterThan(4), reason: style.id);
      }
    });
  });

  testWidgets('الخلفية الشفافة والملونة وأدوات التحكم تغير الناتج',
      (tester) async {
    await tester.runAsync(() async {
      final source =
          await ArtSource.create(await load(photoPath), await load(cutoutPath));
      final splash = artStyles.first;
      Future<Pixels> render(ArtParams p) async =>
          readPixels(await renderArt(source, splash, p, maxSide: 256));
      const base = ArtParams(density: 0.1, spread: 0.1, background: 'transparent');
      final clear = await render(base);
      expect(clear.data[3], 0);
      final colored = await render(
          base.copyWith(background: 'color', backgroundColor: 0xFF112233));
      expect(colored.data.sublist(0, 4), [0x11, 0x22, 0x33, 255]);
      final normal = await render(const ArtParams());
      for (final p in [
        const ArtParams(density: 1),
        const ArtParams(brush: 1),
        const ArtParams(spread: 1),
        const ArtParams(seed: 99),
        const ArtParams(color: 0),
        const ArtParams(palette: 'باردة'),
        const ArtParams(strength: 0.2),
      ]) {
        expect(difference(await render(p), normal), greaterThan(0.5));
      }
    });
  });

  testWidgets('الطبقات تضاف خلف الشخص وداخله وقدامه', (tester) async {
    await tester.runAsync(() async {
      final source =
          await ArtSource.create(await load(photoPath), await load(cutoutPath));
      final plain = artStyles.firstWhere((s) => s.id == 'plain');
      const params =
          ArtParams(background: 'desert', personSize: 0.88, personX: 0.56);
      Future<Pixels> render(List<ArtLayer> layers, [int side = 256]) async =>
          readPixels(await renderArt(source, plain, params,
              maxSide: side, layers: layers));
      final base = await render(const []);
      for (final place in artPlaces.keys) {
        final layer = ArtLayer(
            id: 1,
            shape: 'africa',
            fill: 'color',
            color: 0xFF00FF00,
            place: place,
            y: 0.6,
            size: 0.9);
        expect(difference(await render([layer]), base), greaterThan(1),
            reason: place);
      }
      // كل شكل وتعبئة وطريقة دمج ترسم دون خطأ
      for (final shape in [...artStickers.keys, 'star', 'full']) {
        for (final fill in artFills.keys) {
          await render([
            ArtLayer(id: 2, shape: shape, fill: fill, place: 'front')
          ], 64);
        }
      }
      for (final blend in artBlends.keys) {
        await render([
          ArtLayer(
              id: 3, shape: 'full', fill: 'city', place: 'inside', blend: blend)
        ], 64);
      }
      final poster = await renderArt(source, plain, params,
          maxSide: 900, layers: africanLayers(1));
      File('build/previews/art_african_poster.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(await png(poster));
    });
  });

  test('الأنماط التي تحتاج الشخص ترفض العمل بدونه برسالة', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final source = await ArtSource.create(await load(photoPath), null);
    expect(() => renderArt(source, artStyles.first, const ArtParams()),
        throwsStateError);
  });

  testWidgets('الشاشة: تفتح الصورة وتبدل الأنماط', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> settle(Finder wanted) async {
      for (var i = 0; i < 200 && wanted.evaluate().isEmpty; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)));
        await tester.pump(const Duration(milliseconds: 300));
      }
      expect(wanted, findsWidgets);
    }

    await tester.pumpWidget(MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: ArtStudio(
          path: photoPath,
          previewSide: 200,
          cutout: (_) async => File(cutoutPath).readAsBytesSync(),
        ),
      ),
    ));
    await settle(find.byKey(const ValueKey('art-preview')));
    expect(find.byKey(const ValueKey('style-splash')), findsOneWidget);
    expect(find.byKey(const ValueKey('slider-density')), findsOneWidget);
    await tester.tap(find.text('رسم فني'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('style-oil')));
    await tester.pump();
    await settle(find.byKey(const ValueKey('art-preview')));
    // أدوات لا تؤثر في النمط لا تظهر
    expect(find.byKey(const ValueKey('knob-density')), findsNothing);
    expect(find.byKey(const ValueKey('knob-brush')), findsOneWidget);
    // التراجع يعيد النمط السابق، والإعادة ترجعه
    await tester.tap(find.text('تراجع'));
    await tester.pump();
    expect(find.byKey(const ValueKey('knob-density')), findsOneWidget);
    await tester.tap(find.text('إعادة'));
    await tester.pump();
    expect(find.byKey(const ValueKey('knob-density')), findsNothing);
    expect(find.text('رجوع'), findsOneWidget);
    // اللوحة الجاهزة تضيف طبقاتها، والحذف يتراجع
    await tester.tap(find.byKey(const ValueKey('layers-tab')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('layer-add')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('لوحة أفريقية جاهزة'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byKey(const ValueKey('layer-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('layer-delete')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('layer-delete')));
    await tester.pump();
    expect(find.byKey(const ValueKey('layer-1')), findsNothing);
    await tester.tap(find.text('تراجع'));
    await tester.pump();
    expect(find.byKey(const ValueKey('layer-1')), findsOneWidget);
    // الرجوع مع طبقات غير محفوظة يسأل أولاً
    await tester.tap(find.text('رجوع'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('تطلع بدون حفظ؟'), findsOneWidget);
    await tester.tap(find.text('أكمل الشغل'));
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('الشاشة: فشل القص يُعلن ويبقي أنماط الرسم', (tester) async {
    tester.view.physicalSize = const Size(400, 840);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: ArtStudio(
        path: photoPath,
        previewSide: 120,
        cutout: (_) async => throw Exception('لا يوجد'),
      ),
    ));
    for (var i = 0;
        i < 200 &&
            find.byKey(const ValueKey('art-preview')).evaluate().isEmpty;
        i++) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(find.textContaining('لم ينجح فصل الشخص'), findsOneWidget);
    expect(find.byKey(const ValueKey('style-oil')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
