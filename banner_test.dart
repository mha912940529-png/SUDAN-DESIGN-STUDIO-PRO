import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/library.dart';
import 'package:sudan_design_studio/main.dart';
import 'package:sudan_design_studio/settings/store.dart';
import 'package:sudan_design_studio/showcase/banner.dart';
import 'package:sudan_design_studio/showcase/scenes.dart';

void phone(WidgetTester tester, [Size size = const Size(360, 780)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> run(WidgetTester tester, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

HomeShowcaseState show(WidgetTester tester) =>
    tester.state<HomeShowcaseState>(find.byType(HomeShowcase));

Future<List<String>> start(WidgetTester tester,
    {bool reduceMotion = false}) async {
  final opened = <String>[];
  await tester.pumpWidget(MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: Directionality(textDirection: TextDirection.rtl, child: child!),
    ),
    home: Scaffold(
      body: Center(
        child: AspectRatio(
          aspectRatio: showSize.width / showSize.height,
          child: HomeShowcase(onOpen: opened.add),
        ),
      ),
    ),
  ));
  await tester.pump();
  return opened;
}

Future<void> close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  expect(tester.takeException(), isNull);
}

Future<void> fonts() async {
  for (final (family, path) in [
    ('Cairo', 'assets/fonts/Cairo0.ttf'),
    (
      'MaterialIcons',
      '${Platform.environment['FLUTTER_ROOT']}'
          '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'
    ),
  ]) {
    final file = File(path);
    if (!file.existsSync()) continue;
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(file.readAsBytesSync())));
    await loader.load();
  }
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppSettings.instance.load();
    HomeShowcase.autoPlay = true;
  });

  test('ثلاثة مشاهد بمواضيع وألوان مختلفة', () {
    expect(showScenes.map((s) => s.section), ['posters', 'logos', 'social']);
    expect(showScenes.map((s) => s.title).toSet().length, 3);
    expect(showScenes.map((s) => s.colors.last).toSet().length, 3);
    expect(showSceneTime.inSeconds, 4);
    expect(showSlideTime.inMilliseconds, inInclusiveRange(600, 900));
  });

  testWidgets('التنقل التلقائي بالترتيب ثم العودة للأول', (tester) async {
    phone(tester);
    await start(tester);
    var at = 0;
    for (final (ms, i) in [(2000, 0), (6500, 1), (11000, 2), (15500, 0)]) {
      await run(tester, ms - at);
      at = ms;
      final scene = showScenes[i];
      expect(show(tester).index, i, reason: '$ms');
      expect(find.text(scene.title), findsOneWidget, reason: '$ms');
      expect(find.text(scene.subtitle), findsOneWidget, reason: '$ms');
      expect(tester.takeException(), isNull, reason: '$ms');
    }
    await close(tester);
  });

  testWidgets('المؤشرات الثلاثة تنقل للمشهد المطلوب', (tester) async {
    phone(tester);
    await start(tester);
    for (final i in [2, 1, 0]) {
      await tester.tap(find.byKey(ValueKey('showcase-dot-$i')));
      await run(tester, 1000);
      expect(show(tester).index, i);
      expect(find.text(showScenes[i].title), findsOneWidget);
    }
    await close(tester);
  });

  testWidgets('السحب يميناً ويساراً', (tester) async {
    phone(tester);
    await start(tester);
    final pages = find.byKey(const ValueKey('showcase-pages'));
    // الواجهة عربية: السحب إلى اليمين يعرض التالي
    await tester.fling(pages, const Offset(250, 0), 1000);
    await run(tester, 1000);
    expect(show(tester).index, 1);
    await tester.fling(pages, const Offset(-250, 0), 1000);
    await run(tester, 1000);
    expect(show(tester).index, 0);
    await tester.fling(pages, const Offset(-250, 0), 1000);
    await run(tester, 1000);
    expect(show(tester).index, 2);
    await close(tester);
  });

  testWidgets('الضغط يفتح قسم المشهد نفسه', (tester) async {
    phone(tester);
    final opened = await start(tester);
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(ValueKey('showcase-dot-$i')));
      await run(tester, 1000);
      await tester.tap(find.byKey(ValueKey('showcase-${showScenes[i].id}')));
      await run(tester, 200);
    }
    expect(opened, ['posters', 'logos', 'social']);
    await close(tester);
  });

  testWidgets('الضغط أثناء الانتقال يفتح القسم، والضغط المطوّل لا يفتح',
      (tester) async {
    phone(tester);
    final opened = await start(tester);
    final pages = find.byKey(const ValueKey('showcase-pages'));
    // منتصف الانتقال من المشهد الأول إلى الثاني
    await run(tester, 4550);
    await tester.tapAt(tester.getCenter(pages));
    await run(tester, 1000);
    expect(opened.length, 1);
    expect(opened.single, showScenes[show(tester).index].section);
    final finger = await tester.startGesture(tester.getCenter(pages));
    await run(tester, 600);
    await finger.up(timeStamp: const Duration(seconds: 2));
    await run(tester, 100);
    expect(opened.length, 1);
    await close(tester);
  });

  testWidgets('اللمس المستمر يوقف العرض ثم يستأنف', (tester) async {
    phone(tester);
    await start(tester);
    await run(tester, 1000);
    final finger = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('showcase-pages'))));
    await run(tester, 8000);
    expect(show(tester).playing, isFalse);
    expect(show(tester).index, 0);
    await finger.cancel();
    await run(tester, 100);
    expect(show(tester).playing, isTrue);
    await run(tester, 4500);
    expect(show(tester).index, 1);
    await close(tester);
  });

  testWidgets('يتوقف في الخلفية ويعود', (tester) async {
    phone(tester);
    await start(tester);
    await run(tester, 500);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await run(tester, 9000);
    expect(show(tester).playing, isFalse);
    expect(show(tester).index, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await run(tester, 4500);
    expect(show(tester).index, 1);
    await close(tester);
  });

  testWidgets('تقليل الحركة: بلا تنقل تلقائي', (tester) async {
    phone(tester);
    await start(tester, reduceMotion: true);
    await run(tester, 9000);
    expect(show(tester).playing, isFalse);
    expect(show(tester).index, 0);
    await close(tester);
  });

  testWidgets('في الرئيسية: كل مشهد يفتح القسم الموجود', (tester) async {
    phone(tester);
    await LibraryStore.instance.load();
    HomeShowcase.autoPlay = false;
    await tester.pumpWidget(const StudioApp());
    await tester.pumpAndSettle();
    expect(find.byType(HomeShowcase), findsOneWidget);
    for (final (i, expected) in [
      (0, 'بوستر'),
      (1, 'شعار'),
      (2, 'السوشيال ميديا'),
    ]) {
      await tester.tap(find.byKey(ValueKey('showcase-dot-$i')));
      await tester.pumpAndSettle();
      final before = find.text(expected).evaluate().length;
      await tester.tap(find.byKey(ValueKey('showcase-${showScenes[i].id}')));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget, reason: expected);
      expect(find.text(expected).evaluate().length, greaterThan(before),
          reason: expected);
      Navigator.of(tester.element(find.byType(BottomSheet))).pop();
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('صورة المستخدم تحل محل البنر المتحرك ويمكن إرجاعه',
      (tester) async {
    phone(tester);
    await LibraryStore.instance.load();
    await LibraryStore.instance.setBanner('/no/such/image.jpg');
    HomeShowcase.autoPlay = false;
    await tester.pumpWidget(const StudioApp());
    await tester.pumpAndSettle();
    expect(find.byType(HomeShowcase), findsNothing);
    await LibraryStore.instance.setBanner(null);
    await tester.pumpAndSettle();
    expect(find.byType(HomeShowcase), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('مقاسات مختلفة دون تجاوز', (tester) async {
    await fonts();
    await LibraryStore.instance.load();
    for (final size in const [Size(320, 640), Size(412, 915), Size(800, 1280)]) {
      phone(tester, size);
      await tester.pumpWidget(const StudioApp());
      await run(tester, 10000);
      expect(tester.takeException(), isNull, reason: '$size');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('إطارات معاينة البنر', (tester) async {
    await fonts();
    await LibraryStore.instance.load();
    phone(tester);
    final key = GlobalKey();
    Directory('build/previews/banner').createSync(recursive: true);
    await tester.pumpWidget(
        RepaintBoundary(key: key, child: const StudioApp()));
    await tester.pump();
    for (var frame = 0; frame < 410; frame++) {
      await tester.pump(const Duration(microseconds: 33333));
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/previews/banner/${'$frame'.padLeft(3, '0')}.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
      });
    }
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
