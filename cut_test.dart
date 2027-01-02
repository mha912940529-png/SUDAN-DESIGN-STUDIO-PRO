import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:sudan_design_studio/photo_ops.dart';
import 'package:sudan_design_studio/press/cut_editor.dart';
import 'package:sudan_design_studio/press/cut_mask.dart';
import 'package:sudan_design_studio/press/effects.dart';

Pixels solid(int w, int h) =>
    Pixels(w, h, Uint8List(w * h * 4)..fillRange(0, w * h * 4, 255));

void main() {
  test('الممحاة تمسح والاسترجاع يعيد', () {
    final m = CutMask.full(100, 100);
    m.stroke(const [Offset(10, 50), Offset(90, 50)], 10, restore: false);
    expect(m.a[50 * 100 + 50], 0);
    expect(m.a[10 * 100 + 50], 255);
    m.stroke(const [Offset(50, 50)], 10, restore: true);
    expect(m.a[50 * 100 + 50], 255);
    expect(m.a[50 * 100 + 20], 0);
  });

  test('التحديد بالإصبع يبقي الداخل فقط، ثم قص الفراغ', () {
    final m = CutMask.full(100, 80)
      ..lasso(const [
        Offset(20, 10), Offset(60, 10), Offset(60, 50), Offset(20, 50)
      ]);
    expect(m.a[30 * 100 + 40], 255);
    expect(m.a[30 * 100 + 80], 0);
    final out = trimPixels(m.apply(solid(100, 80)), 0)!;
    expect((out.w, out.h), (40, 40));
    final empty = CutMask.full(10, 10)..a.fillRange(0, 100, 0);
    expect(trimPixels(empty.apply(solid(10, 10))), isNull);
  });

  test('تقليص الحواف وتنعيمها، والقناع يُحفظ ويعود', () {
    final m = CutMask.full(60, 60)
      ..lasso(const [
        Offset(10, 10), Offset(50, 10), Offset(50, 50), Offset(10, 50)
      ]);
    expect(m.shrunk(3).a[30 * 60 + 11], 0);
    expect(m.shrunk(3).a[30 * 60 + 14], 255);
    final soft = m.softened(3).a[30 * 60 + 10];
    expect(soft, greaterThan(0));
    expect(soft, lessThan(255));
    expect(CutMask.fromGray(m.toGray(), 60, 60).a, m.a);
  });

  testWidgets('المحرر: تحديد بالإصبع وممحاة وتراجع وحفظ', (tester) async {
    tester.view.physicalSize = const Size(400, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final file = File('build/previews/cut_source.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(img.encodePng(
          img.fill(img.Image(width: 200, height: 200),
              color: img.ColorRgb8(200, 60, 60))));

    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 120)));
        await tester.pump();
      }
    }

    await tester.pumpWidget(MaterialApp(
        home: Directionality(
            textDirection: TextDirection.rtl,
            child: CutEditor(source: file.absolute.path))));
    await settle();
    final canvas = find.byKey(const ValueKey('cut-canvas'));
    expect(canvas, findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('cut-lasso')));
    await tester.pump();
    final box = tester.getRect(canvas);
    final c = box.center, r = box.shortestSide / 4;
    final gesture = await tester.startGesture(c + Offset(-r, -r));
    var at = c + Offset(-r, -r);
    for (final to in [
      c + Offset(r, -r),
      c + Offset(r, r),
      c + Offset(-r, r)
    ]) {
      for (var i = 1; i <= 5; i++) {
        await gesture.moveTo(Offset.lerp(at, to, i / 5)!);
      }
      at = to;
    }
    await gesture.up();
    await settle();
    await tester.tap(find.byKey(const ValueKey('cut-erase')));
    await tester.pump();
    await tester.drag(canvas, const Offset(60, 0));
    await settle();
    await tester.tap(find.byKey(const ValueKey('cut-undo')));
    await settle();
    await tester.tap(find.byKey(const ValueKey('cut-redo')));
    await settle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('الحد الملون والظل يتبعان شكل العنصر', (tester) async {
    // دائرة على خلفية شفافة تمثل عنصراً مقصوصاً
    final source = img.Image(width: 200, height: 200, numChannels: 4);
    img.fillCircle(source,
        x: 100, y: 100, radius: 70, color: img.ColorRgba8(30, 100, 220, 255));
    final file = File('build/previews/cut_circle.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(img.encodePng(source));
    final image = FileImage(file.absolute);
    final shot = GlobalKey();
    await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
            child: RepaintBoundary(
                key: shot,
                child: Container(
                    color: const Color(0xFF777777),
                    padding: const EdgeInsets.all(40),
                    child: SizedBox(
                        width: 200,
                        height: 200,
                        child: sticker(const {
                          'outline': 8,
                          'outlineColor': 0xFFFFFFFF,
                          'cutShadow': 0.6,
                        }, Image(image: image))))))));
    await tester.runAsync(
        () => precacheImage(image, shot.currentContext!));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final boundary =
          shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final shown = await boundary.toImage();
      final raw = (await shown.toByteData())!;
      // خارج الدائرة بقليل: أبيض (الحد)
      final at = (140 * shown.width + (140 + 74)) * 4;
      expect(raw.getUint8(at), greaterThan(235));
      expect(raw.getUint8(at + 2), greaterThan(235));
      final png = await shown.toByteData(format: ui.ImageByteFormat.png);
      File('build/previews/cut_sticker.png')
          .writeAsBytesSync(png!.buffer.asUint8List());
    });
    expect(tester.takeException(), isNull);
  });
}
