import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/clippings/catalog.dart';
import 'package:sudan_design_studio/clippings/library.dart';
import 'package:sudan_design_studio/clippings/painter.dart';
import 'package:sudan_design_studio/home_card.dart';
import 'package:sudan_design_studio/library.dart';
import 'package:sudan_design_studio/main.dart';
import 'package:sudan_design_studio/newspaper_hub.dart';
import 'package:sudan_design_studio/newspaper_model.dart';
import 'package:sudan_design_studio/newspaper_studio.dart';
import 'package:sudan_design_studio/settings/store.dart';
import 'package:sudan_design_studio/showcase/banner.dart';

import 'studio_helpers.dart';

const categories = [
  'قصاصات الأخبار',
  'قصاصات المقالات',
  'العناوين الرئيسية',
  'ترويسات الصحف',
  'أعمدة الصحف',
  'قصاصات المجلات',
  'قصاصات الصور الصحفية',
  'قصاصات الورق الممزق',
  'قصاصات الورق المطوي',
  'قصاصات الجرائد القديمة',
  'قصاصات الإعلانات الصحفية',
  'قصاصات الاقتباسات والتصريحات',
  'قصاصات الصفحات والأرقام والتواريخ',
  'قصاصات متعددة الطبقات',
  'القصاصات الرياضية',
  'ترويسات الصفحات',
  'ورق ممزق يكشف النص',
  'إطارات وخلفيات هندسية',
  'إطارات وخلفيات فاخرة',
  'إنفوجرافيك دوائر',
];

void phone(WidgetTester tester, [Size size = const Size(400, 840)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> show(WidgetTester tester, Widget home) async {
  await tester.pumpWidget(MaterialApp(
    home: Directionality(textDirection: TextDirection.rtl, child: home),
  ));
  await tester.pumpAndSettle();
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

// يختار تصنيف «قصاصات الأخبار» من شريط التصنيفات
Future<void> chooseCategory(WidgetTester tester, String name) async {
  final chip = find.widgetWithText(ChoiceChip, name);
  await tester.scrollUntilVisible(chip, 120,
      scrollable: find
          .descendant(
              of: find.byKey(const ValueKey('clip-categories')),
              matching: find.byType(Scrollable))
          .first);
  await tap(tester, chip);
}

Future<void> section(WidgetTester tester, String key) =>
    tap(tester, find.byKey(ValueKey('clip-sec-$key')));

// ينتظر قراءة الصورة من الملف
Future<String> solidImage(Color color, String name) async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
      .drawRect(const Rect.fromLTWH(0, 0, 40, 40), Paint()..color = color);
  final image = await recorder.endRecording().toImage(40, 40);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File('${Directory.systemTemp.path}/$name.png')
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
  return file.path;
}

// عدد البكسلات المطابقة للشرط
Future<int> count(Json e, bool Function(int r, int g, int b, int a) match) async {
  final png = await renderClipping(e, 300);
  final codec = await ui.instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  final data = (await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba))!;
  var n = 0;
  for (var i = 0; i < data.lengthInBytes; i += 4) {
    if (match(data.getUint8(i), data.getUint8(i + 1), data.getUint8(i + 2),
        data.getUint8(i + 3))) {
      n++;
    }
  }
  return n;
}

Future<int> alphaAt(Uint8List png, double fx, double fy) async {
  final codec = await ui.instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  final data = (await image.toByteData())!;
  final x = (fx * (image.width - 1)).round();
  final y = (fy * (image.height - 1)).round();
  return data.getUint8((y * image.width + x) * 4 + 3);
}

Future<void> loadFonts() async {
  final families = {
    for (final d in clipDesigns) d.look.font,
    'Cairo',
  };
  for (final family in families) {
    final loader = FontLoader(family);
    var found = false;
    for (var i = 0; i < 6; i++) {
      final file = File('assets/fonts/${family.replaceAll(' ', '')}$i.ttf');
      if (!file.existsSync()) continue;
      found = true;
      loader
          .addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    }
    if (found) await loader.load();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  HomeShowcase.autoPlay = false;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.instance.load();
  });

  test('20 تصنيفاً × 40 = 800 قالب دون تكرار', () {
    expect(clipCategories.map((c) => c.name), categories);
    expect(clipDesigns.length, 800);
    final seen = <String>{};
    for (final d in clipDesigns) {
      final look = d.look;
      seen.add([
        for (final b in d.blocks)
          '${b.kind} ${b.x} ${b.y} ${b.w} ${b.h} ${b.columns}',
        for (var i = 0; i < d.blocks.length; i++) d.sample(i),
        look.edge, look.paper, look.accent, look.font, look.fold,
        look.layers, look.age, look.tape, d.aspect,
      ].join('|'));
      for (final b in d.blocks) {
        expect(b.x >= 0 && b.y >= 0, isTrue, reason: d.name);
        expect(b.x + b.w, lessThanOrEqualTo(1.001), reason: d.name);
        expect(b.y + b.h, lessThanOrEqualTo(1.001), reason: d.name);
      }
    }
    expect(seen.length, 800);
  });

  test('كل القوالب ترسم دون خطأ', () {
    for (final d in clipDesigns) {
      final recorder = ui.PictureRecorder();
      ClippingPainter(clippingElement(d.id, 0, 0, 300))
          .paint(Canvas(recorder), Size(300, 300 * d.aspect));
      recorder.endRecording().dispose();
    }
  });

  test('PNG شفاف: الأطراف فارغة والورقة معتمة، والصورة تظهر', () async {
    final plain = await renderClipping(clippingElement(0, 0, 0, 300), 400);
    expect(await alphaAt(plain, 0, 0), 0);
    expect(await alphaAt(plain, 0.5, 0.5), 255);

    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 20, 20),
        Paint()..color = const Color(0xFF00FF00));
    final image = await recorder.endRecording().toImage(20, 20);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('${Directory.systemTemp.path}/clip_photo.png')
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
    final d = clipDesigns.firstWhere((d) => d.hasPhoto && !d.look.age);
    final e = clippingElement(d.id, 0, 0, 300)..['photo'] = file.path;
    final png = await renderClipping(e, 600);
    final codec = await ui.instantiateImageCodec(png);
    final out = (await codec.getNextFrame()).image;
    final pixels = (await out.toByteData())!;
    var green = 0;
    for (var i = 0; i < pixels.lengthInBytes; i += 4) {
      if (pixels.getUint8(i) < 40 &&
          pixels.getUint8(i + 1) > 200 &&
          pixels.getUint8(i + 2) < 40) {
        green++;
      }
    }
    expect(green, greaterThan(out.width * out.height ~/ 25));
  });

  test('التمييز: ألوان مركبة وصورة وشفافية، والورق: تدرج ودرجة وفلتر', () async {
    // قالب له ترويسة ملونة بلون التمييز
    final d = clipDesigns.firstWhere((d) => d.blocks.any((b) => b.kind == 'R'),
        orElse: () => clipDesigns[0]);
    Json base() => clippingElement(d.id, 0, 0, 300)
      ..['color'] = 0xFFFF0000
      ..['paper'] = 0xFFFFFFFF;
    bool red(int r, int g, int b, int a) => r > 200 && g < 60 && b < 60;
    bool green(int r, int g, int b, int a) => g > 200 && r < 60 && b < 60;
    bool blue(int r, int g, int b, int a) => b > 200 && r < 90 && g < 90;
    final reds = await count(base(), red);
    expect(reds, greaterThan(50));

    final faded = base()..['accentOpacity'] = 0.2;
    expect(await count(faded, red), lessThan(reds ~/ 2));

    final blended = base()
      ..['accentBlend'] = {
        'colors': [0xFF00FF00, 0xFF0000FF],
        'type': 'linear',
        'angle': 0,
        'mid': 0.5,
      };
    expect(await count(blended, green) + await count(blended, blue),
        greaterThan(50));
    expect(await count(blended, red), lessThan(reds ~/ 4));

    final filled = base()
      ..['accentImage'] = await solidImage(const Color(0xFF00FF00), 'acc');
    expect(await count(filled, green), greaterThan(50));

    for (final type in ['linear', 'radial', 'sweep']) {
      final e = base()
        ..['paperBlend'] = {
          'colors': [0xFF00FF00, 0xFF0000FF],
          'type': type,
          'angle': 90,
          'mid': 0.3,
        };
      expect(await count(e, green) + await count(e, blue), greaterThan(1000),
          reason: type);
      // تقليل درجة اللون يقرب الورق من الأبيض
      e['paperStrength'] = 0.1;
      expect(await count(e, green) + await count(e, blue), lessThan(100),
          reason: type);
    }

    final clear = base()..['paperOpacity'] = 0.0;
    expect(await count(clear, (r, g, b, a) => a == 0),
        greaterThan(await count(base(), (r, g, b, a) => a == 0)));

    final gray = base()..['filter'] = 'gray';
    expect(await count(gray, red), 0);
    for (final name in paperFilters.keys) {
      expect(await count(base()..['filter'] = name, (r, g, b, a) => a > 0),
          greaterThan(0),
          reason: name);
    }

    final half = base()..['opacity'] = 0.5;
    expect(await count(half, (r, g, b, a) => a > 200), 0);
  });

  test('صورة العنصر: الشكل والعرض والتكبير والشفافية', () async {
    final path = await solidImage(const Color(0xFF00FF00), 'pic');
    final d = clipDesigns.firstWhere((d) => d.hasPhoto && !d.look.age);
    Json base() => clippingElement(d.id, 0, 0, 300)
      ..['photo'] = path
      ..['gray'] = false;
    bool green(int r, int g, int b, int a) => g > 200 && r < 60 && b < 60;
    final full = await count(base(), green);
    expect(full, greaterThan(100));
    expect(await count(base()..['photoShape'] = 'star', green), lessThan(full));
    expect(await count(base()..['photoW'] = 0.5, green), lessThan(full));
    expect(await count(base()..['photoH'] = 0.5, green), lessThan(full));
    expect(await count(base()..['photoZoom'] = 0.4, green), lessThan(full));
    expect(await count(base()..['photoX'] = 1.0, green), lessThan(full));
    expect(await count(base()..['photoOpacity'] = 0.3, green), 0);
  });

  testWidgets('المحرر: الأقسام والفروع وسهم الرجوع', (tester) async {
    phone(tester, const Size(360, 740));
    final d = clipDesigns.firstWhere((d) => d.hasPhoto);
    late String path;
    await tester.runAsync(
        () async => path = await solidImage(const Color(0xFF00FF00), 'ui'));
    Json? saved;
    await show(
        tester,
        Builder(
            builder: (context) => TextButton(
                onPressed: () async => saved = await Navigator.push<Json>(
                    context,
                    MaterialPageRoute(
                        builder: (_) => ClippingEditor(
                            clippingElement(d.id, 0, 0, 300),
                            pickPhoto: () async => path))),
                child: const Text('افتح'))));
    await tap(tester, find.text('افتح'));
    Future<void> back() => tap(tester, find.byKey(const ValueKey('panel-back')));
    Future<void> key(String k) => tap(tester, find.byKey(ValueKey(k)));
    Future<void> gallery(String k) async {
      await tester.runAsync(() async {
        await tester.tap(find.byKey(ValueKey(k)));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pumpAndSettle();
    }

    await section(tester, 'font');
    await key('clip-font-Cairo');
    await back();

    await section(tester, 'accent');
    await section(tester, 'accent-colors');
    await tap(tester, find.text('مركبة'));
    await key('blend-0');
    await back();
    await section(tester, 'accent-mix');
    await key('clip-mode-radial');
    await back();
    await section(tester, 'accent-image');
    await gallery('clip-sec-accent-pick');
    await back();
    await section(tester, 'accent-alpha');
    expect(find.byKey(const ValueKey('clip-bar-accentOpacity')), findsOneWidget);
    await back();
    await back();

    await section(tester, 'paper');
    await section(tester, 'paper-filter');
    await key('clip-filter-sepia');
    await back();
    await section(tester, 'paper-tint');
    expect(find.byKey(const ValueKey('clip-bar-paperStrength')), findsOneWidget);
    await back();
    await back();

    await section(tester, 'photo');
    await gallery('clip-sec-photo-pick');
    await section(tester, 'photo-shape');
    await key('clip-shape-heart');
    await back();
    await section(tester, 'photo-size');
    await back();
    await section(tester, 'photo-alpha');
    // زر الرجوع في الهاتف يغلق الفرع ثم القسم ولا يغادر المحرر
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(ClippingEditor), findsOneWidget);

    await section(tester, 'fade');
    await key('clip-fade-70');
    await back();
    await key('clip-save');
    expect(saved!['font'], 'Cairo');
    expect((saved!['accentBlend'] as Map)['type'], 'radial');
    expect(saved!['accentImage'], path);
    expect(saved!['filter'], 'sepia');
    expect(saved!['photo'], path);
    expect(saved!['photoShape'], 'heart');
    expect(saved!['opacity'], 0.7);
    expect(tester.takeException(), isNull);
  });

  testWidgets('المكتبة: التصنيفات كلها تفتح بأربعين قالباً', (tester) async {
    phone(tester);
    await show(tester, const ClippingsLibrary());
    for (final i in [
      for (var i = 15; i < 20; i++) i,
      for (var i = 0; i < 15; i++) i,
    ]) {
      await chooseCategory(tester, categories[i]);
      expect(find.text('40 قالباً'), findsOneWidget);
      expect(find.byKey(ValueKey('clip-${i * 40}')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: categories[i]);
    }
  });

  testWidgets('المحرر: إضافة قصاصة وتعديلها وحفظها في الصفحة',
      (tester) async {
    phone(tester);
    await show(tester, const NewspaperStudio());
    await pressOn(tester, find.text('النصوص'));
    await revealTool(tester, find.text('قصاصات صحفية'));
    await tap(tester, find.text('قصاصات صحفية'));
    await chooseCategory(tester, categories[0]);
    await tap(tester, find.byKey(const ValueKey('clip-0')));
    var items = await onPage();
    expect(items.single['type'], 'clipping');
    expect(items.single['design'], 0);

    await tap(tester, find.text('تعديل القصاصة'));
    final title = clipDesigns[0].blocks.indexWhere((b) => b.kind == 'H');
    await section(tester, 'texts');
    await tester.enterText(
        find.byKey(ValueKey('clip-text-$title')), 'عنوان من اختياري');
    // نغلق لوحة الكتابة حتى لا تعيد الشاشة إلى حقل النص
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tap(tester, find.byKey(const ValueKey('panel-back')));
    await section(tester, 'accent');
    await section(tester, 'accent-colors');
    await tap(tester, find.byKey(const ValueKey('swatch-4278221373')).first);
    await tap(tester, find.byKey(const ValueKey('clip-save')));
    items = await onPage();
    expect((items.single['texts'] as Map)['$title'], 'عنوان من اختياري');
    expect(items.single['color'], 4278221373);

    // التراجع يعيد النص الأصلي
    await tap(tester, find.text('تراجع'));
    items = await onPage();
    expect(items.single['texts'], isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('القصاصة تتحرك وتدور مثل بقية العناصر', (tester) async {
    phone(tester);
    final doc = NewsDoc()..addAll([clippingElement(5, 120, 200, 300)]);
    SharedPreferences.setMockInitialValues({'paper_draft': doc.encode()});
    await show(tester, const NewspaperStudio());
    final clip = find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is ClippingPainter);
    Future<void> swipe(Finder on, Offset by) async {
      final finger = await tester.startGesture(tester.getCenter(on));
      for (var i = 0; i < 10; i++) {
        await finger.moveBy(by / 10);
        await tester.pump();
      }
      await finger.up();
      await tester.pumpAndSettle();
    }

    await swipe(clip, const Offset(100, 80));
    var items = await onPage();
    expect(num_(items.single, 'x'), greaterThan(120));
    final handle = find.byIcon(Icons.rotate_right);
    expect(handle, findsOneWidget);
    await swipe(handle, const Offset(80, 60));
    items = await onPage();
    expect(num_(items.single, 'angle'), isNot(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('الخلفية تملأ الصفحة تحت العناصر، والترويسة تأخذ العرض',
      (tester) async {
    phone(tester);
    final doc = NewsDoc()..addAll([textBox(100, 300, 300, 100, 'نص سابق')]);
    SharedPreferences.setMockInitialValues({'paper_draft': doc.encode()});
    await show(tester, NewspaperStudio(clipping: 17 * 40));
    var items = await onPage();
    expect(items.first['type'], 'clipping');
    expect(items.first['locked'], isTrue);
    expect(num_(items.first, 'w'), doc.w);
    expect(num_(items.first, 'h'), doc.h);
    expect(items.last['type'], 'text');

    await tester.pumpWidget(const SizedBox());
    await show(tester, NewspaperStudio(clipping: 15 * 40));
    items = await onPage();
    final header = items.last;
    expect(header['design'], 600);
    expect(num_(header, 'w'), doc.contentWidth);
    expect(num_(header, 'y'), pageMargin);
    expect(tester.takeException(), isNull);
  });

  testWidgets('قسم الصحف: البطاقة تفتح المكتبة وتضيف في المحرر',
      (tester) async {
    phone(tester);
    await show(tester, const NewspaperHub());
    await tap(tester, find.text('قصاصات صحفية جاهزة'));
    expect(find.byType(ClippingsLibrary), findsOneWidget);
    await chooseCategory(tester, categories[0]);
    await tap(tester, find.byKey(const ValueKey('clip-1')));
    await tap(tester, find.text('في صفحة جديدة فارغة'));
    expect(find.byType(NewspaperStudio), findsOneWidget);
    final items = await onPage();
    expect(items.single['design'], 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('الرئيسية: لا بطاقات مكررة ولا قسم قصاصات مستقل',
      (tester) async {
    phone(tester);
    await LibraryStore.instance.load();
    await tester.pumpWidget(const StudioApp());
    await tester.pumpAndSettle();
    for (final gone in ['صحف\nومجلات', 'تعديل\nالصور', 'بوسترات']) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
    for (final kept in [
      'تصميم\nستوري',
      'مشروع جديد\nابدأ من الصفر',
      'السوشيال ميديا',
      'الكروت',
      'الشعارات',
      'الكتب\nوالمطبوعات',
      'الصحف والمجلات',
      'البوسترات',
      'المنشورات',
      'تعديل الصور',
    ]) {
      expect(find.widgetWithText(HomeCard, kept), findsOneWidget,
          reason: kept);
    }
    expect(find.textContaining('قصاصات'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('صور معاينة القصاصات', (tester) async {
    Directory('build/previews/clips').createSync(recursive: true);
    await tester.runAsync(() async {
      await loadFonts();
      for (var c = 0; c < clipCategories.length; c++) {
        // التصنيفات الزخرفية تعرض بحجم أكبر للمراجعة
        if (c >= 15) {
          const cell = 420.0;
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);
          final tall = clipCategories[c].strip ? 0.36 : 1.75;
          final sheet = Size(cell * 5, cell * tall * 3);
          canvas.drawRect(
              Offset.zero & sheet, Paint()..color = const Color(0xFF777F94));
          // مجموعة لونية مختلفة في كل صف
          for (var n = 0; n < 15; n++) {
            final d = clipDesigns[c * 40 + (n ~/ 5) * 3 * 5 + n % 5];
            var w = cell - 14;
            if (w * d.aspect > cell * tall - 14) w = (cell * tall - 14) / d.aspect;
            canvas.save();
            canvas.translate((n % 5) * cell + (cell - w) / 2,
                (n ~/ 5) * cell * tall + 7);
            ClippingPainter(clippingElement(d.id, 0, 0, w))
                .paint(canvas, Size(w, w * d.aspect));
            canvas.restore();
          }
          final image = await recorder
              .endRecording()
              .toImage(sheet.width.round(), sheet.height.round());
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          File('build/previews/clips/${'$c'.padLeft(2, '0')}.png')
              .writeAsBytesSync(data!.buffer.asUint8List());
          image.dispose();
          continue;
        }
        const cell = 240.0;
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        const sheet = Size(cell * 8, cell * 1.25 * 5);
        canvas.drawRect(
            Offset.zero & sheet, Paint()..color = const Color(0xFF777F94));
        for (var n = 0; n < 40; n++) {
          final d = clipDesigns[c * 40 + n];
          var w = cell - 12;
          if (w * d.aspect > cell * 1.25 - 12) w = (cell * 1.25 - 12) / d.aspect;
          canvas.save();
          canvas.translate(
              (n % 8) * cell + (cell - w) / 2, (n ~/ 8) * cell * 1.25 + 6);
          ClippingPainter(clippingElement(d.id, 0, 0, w))
              .paint(canvas, Size(w, w * d.aspect));
          canvas.restore();
        }
        final image = await recorder
            .endRecording()
            .toImage(sheet.width.round(), sheet.height.round());
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/previews/clips/${'$c'.padLeft(2, '0')}.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
      }
    });
    expect(tester.takeException(), isNull);
  });
}
