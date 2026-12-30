import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/newspaper_model.dart';
import 'package:sudan_design_studio/newspaper_painters.dart';
import 'package:sudan_design_studio/newspaper_studio.dart';

const sides = [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, -1), (-1, 1), (1, 1)];

Json element() => shapeBox('rect', 150, 250, 200, 120, 0xFF000000);

Future<Json> saved() async {
  final prefs = await SharedPreferences.getInstance();
  final data = jsonDecode(prefs.getString('paper_draft')!) as Json;
  return (data['pages'] as List).first.first as Json;
}

// العنصر الوحيد على الصفحة
final onPage = find
    .byWidgetPredicate((w) => w is Positioned && w.key is ObjectKey)
    .first;

Future<void> openWith(WidgetTester tester, Json e) async {
  final doc = NewsDoc()..addAll([e]);
  SharedPreferences.setMockInitialValues({'paper_draft': doc.encode()});
  tester.view.physicalSize = const Size(400, 840);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(
    home: Directionality(
        textDirection: TextDirection.rtl, child: NewspaperStudio()),
  ));
  await tester.pumpAndSettle();
  // تحديد العنصر بالضغط على وسطه
  await tester.tapAt(tester.getCenter(onPage));
  // النقرة المفردة تنتظر انتهاء مهلة النقرتين
  await tester.pump(const Duration(milliseconds: 400));
  await tester.pumpAndSettle();
}

void main() {
  test('الجانب يغير بعداً واحداً والزاوية بعدين والمقابل ثابت', () {
    for (final (sx, sy) in sides) {
      final start = element();
      final e = element();
      transformElement(e, start, sx, sy, Offset(30.0 * sx, 20.0 * sy));
      expect(num_(e, 'w'), sx == 0 ? 200 : 230, reason: '$sx,$sy');
      expect(num_(e, 'h'), sy == 0 ? 120 : 140, reason: '$sx,$sy');
      // الطرف المقابل لم يتحرك
      if (sx == 1) expect(num_(e, 'x'), 150);
      if (sx == -1) expect(num_(e, 'x') + num_(e, 'w'), 350);
      if (sy == 1) expect(num_(e, 'y'), 250);
      if (sy == -1) expect(num_(e, 'y') + num_(e, 'h'), 370);
    }
  });

  test('قفل التناسب يبقي النسبة من أي مقبض، ويكبر خط النص', () {
    for (final (sx, sy) in sides) {
      final start = element()..['lockRatio'] = true;
      final e = {...start};
      transformElement(e, start, sx, sy, Offset(50.0 * sx, 30.0 * sy));
      expect(num_(e, 'w') / num_(e, 'h'), closeTo(200 / 120, 0.001));
      expect(num_(e, 'w'), greaterThan(200));
    }
    final start = textBox(0, 0, 100, 50, 'نص', size: 20)..['lockRatio'] = true;
    final e = {...start};
    transformElement(e, start, 1, 1, const Offset(50, 0));
    expect([num_(e, 'size'), num_(e, 'w'), num_(e, 'h')], [30, 150, 75]);
    // الحر يغير المربع ولا يمس الخط
    final free = textBox(0, 0, 100, 50, 'نص', size: 20);
    transformElement(free, {...free}, 1, 1, const Offset(50, 0));
    expect([num_(free, 'size'), num_(free, 'w'), num_(free, 'h')], [20, 150, 50]);
  });

  test('الإدخال الرقمي والحجم الأصلي', () {
    final e = element();
    setSide(e, width: 300);
    expect([num_(e, 'w'), num_(e, 'h')], [300, 120]);
    e['lockRatio'] = true;
    setSide(e, height: 60);
    expect([num_(e, 'w'), num_(e, 'h')], [150, 60]);
    expect(resetSize(e), isTrue);
    expect([num_(e, 'w'), num_(e, 'h')], [200, 120]);
    expect(resetSize(e), isFalse);
  });

  testWidgets('الصورة تمتد مع المربع ولا يُقص منها شيء', (tester) async {
    // نصف أحمر ونصف أزرق في صورة مربعة
    final source = img.Image(width: 100, height: 100, numChannels: 4);
    img.fill(source, color: img.ColorRgba8(255, 0, 0, 255));
    img.fillRect(source,
        x1: 50, y1: 0, x2: 99, y2: 99, color: img.ColorRgba8(0, 0, 255, 255));
    final file = File('${Directory.systemTemp.path}/half.png')
      ..writeAsBytesSync(img.encodePng(source));
    final e = box('image', 0, 0, 200, 200, {'path': file.path, 'fit': 'cover'});
    beginTransform(e);
    transformElement(e, {...e}, 0, 1, const Offset(0, -150));
    expect([num_(e, 'w'), num_(e, 'h')], [200, 50]);
    expect(e['base'], [200, 200]);
    final key = GlobalKey();
    await tester.runAsync(() => precacheImage(
        FileImage(file), tester.binding.rootElement!));
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: RepaintBoundary(
          key: key,
          child: SizedBox(
              width: 200, height: 50, child: elementContent(e, [e])),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final image = await (key.currentContext!.findRenderObject()!
              as RenderRepaintBoundary)
          .toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      List<int> pixel(int x, int y) {
        final i = (y * image.width + x) * 4;
        return [data!.getUint8(i), data.getUint8(i + 2)];
      }

      // الأطراف الأربعة ما زالت ظاهرة
      expect(pixel(2, 2), [255, 0]);
      expect(pixel(197, 47), [0, 255]);
      expect(pixel(50, 25), [255, 0]);
      expect(pixel(150, 25), [0, 255]);
    });
  });

  testWidgets('سحب المقابض بالإصبع على الشاشة', (tester) async {
    await openWith(tester, element());
    for (final (sx, sy) in sides) {
      expect(find.byKey(ValueKey('handle-$sx-$sy')), findsOneWidget);
    }
    Future<(double, double, double, double)> drag(
        String key, Offset by) async {
      final g = await tester.startGesture(
          tester.getCenter(find.byKey(ValueKey(key))));
      for (var i = 0; i < 8; i++) {
        await g.moveBy(by / 8);
        await tester.pump();
      }
      expect(find.byKey(const ValueKey('size-badge')), findsOneWidget);
      await g.up();
      await tester.pumpAndSettle();
      final e = await saved();
      return (num_(e, 'x'), num_(e, 'y'), num_(e, 'w'), num_(e, 'h'));
    }

    var (x, y, w, h) = await drag('handle-1-0', const Offset(30, 25));
    expect(w, greaterThan(220));
    expect(x, closeTo(150, 0.001));
    expect([y, h], [250, 120]);

    // سحبة صغيرة جداً تكفي للضبط الدقيق
    final before = w;
    (x, y, w, h) = await drag('handle-1-0', const Offset(10, 0));
    expect(w, greaterThan(before));

    final wide = w;
    (x, y, w, h) = await drag('handle-0-1', const Offset(25, 30));
    expect(h, greaterThan(140));
    expect(x, closeTo(150, 0.001));
    expect(y, closeTo(250, 0.001));
    expect(w, closeTo(wide, 0.001));

    final tall = h;
    (x, y, w, h) = await drag('handle-1-1', const Offset(-25, -25));
    expect(w, lessThan(wide));
    expect(h, lessThan(tall));

    // التحريك لا يغير الأبعاد
    final size = (w, h);
    final grip = await tester.startGesture(tester.getCenter(onPage));
    for (var i = 0; i < 8; i++) {
      await grip.moveBy(const Offset(10, 10));
      await tester.pump();
    }
    await grip.up();
    await tester.pumpAndSettle();
    final moved = await saved();
    expect((num_(moved, 'w'), num_(moved, 'h')), size);
    expect(num_(moved, 'x'), greaterThan(155));

    // قفل التناسب من زر العنصر
    await tester.tap(find.byKey(const ValueKey('el-ratio')));
    await tester.pumpAndSettle();
    expect((await saved())['lockRatio'], isTrue);
    final ratio = size.$1 / size.$2;
    (x, y, w, h) = await drag('handle-1-0', const Offset(30, 0));
    expect(w / h, closeTo(ratio, 0.001));
    expect(w, greaterThan(size.$1));
    expect(tester.takeException(), isNull);
  });
}
