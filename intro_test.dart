import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/intro/art.dart';
import 'package:sudan_design_studio/intro/intro_screen.dart';
import 'package:sudan_design_studio/intro/sound.dart';
import 'package:sudan_design_studio/library.dart';
import 'package:sudan_design_studio/main.dart';
import 'package:sudan_design_studio/settings/store.dart';
import 'package:sudan_design_studio/showcase/banner.dart';

final settings = AppSettings.instance;

// صوت وهمي للاختبار يسجل ما طُلب منه
class FakeSound extends IntroSound {
  final calls = <String>[];
  @override
  Future<void> play(Duration from) async => calls.add('play');
  @override
  Future<void> stop() async => calls.add('stop');
  @override
  Future<void> dispose() async => calls.add('dispose');
}

void phone(WidgetTester tester, [Size size = const Size(360, 780)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<FakeSound> start(WidgetTester tester,
    {bool reduceMotion = false}) async {
  final sound = FakeSound();
  await tester.pumpWidget(MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: child!,
    ),
    home: IntroScreen(
        sound: sound, next: () => const Scaffold(body: Text('الرئيسية هنا'))),
  ));
  await tester.pump();
  return sound;
}

Future<void> run(WidgetTester tester, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  // البنر المتحرك يُختبر في banner_test، ويُوقف هنا حتى تستقر الشاشة
  HomeShowcase.autoPlay = false;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await settings.load();
  });

  testWidgets('المشاهد الأربعة بعباراتها ثم الانتقال تلقائياً', (tester) async {
    phone(tester);
    final sound = await start(tester);
    var at = 0;
    for (final (ms, caption) in [
      (900, 'اصنع الخبر بصورة مختلفة'),
      (2400, 'هويتك تبدأ من تصميمك'),
      (4200, 'قصّ، ابتكر، وأطلق إبداعك'),
      (6400, 'استوديو الإبداع\nمساحتك لصناعة أفكارك'),
    ]) {
      await run(tester, ms - at);
      at = ms;
      expect(find.text(caption), findsOneWidget, reason: caption);
      expect(tester.takeException(), isNull, reason: caption);
      expect(find.text('الرئيسية هنا'), findsNothing);
    }
    await run(tester, 1200);
    await tester.pumpAndSettle();
    expect(find.text('الرئيسية هنا'), findsOneWidget);
    expect(find.byType(IntroScreen), findsNothing);
    expect(sound.calls, containsAllInOrder(['play', 'stop', 'dispose']));
  });

  testWidgets('الجهاز المتوقف لحظة لا يتخطى المشاهد', (tester) async {
    phone(tester);
    await start(tester);
    await run(tester, 400);
    // تأخر ثلاث ثوانٍ في إطار واحد
    await tester.pump(const Duration(seconds: 3));
    await run(tester, 400);
    expect(find.text('اصنع الخبر بصورة مختلفة'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('intro-skip')));
    await tester.pumpAndSettle();
  });

  test('الكروت تبدأ فوق الشاشة وتتساقط', () {
    final cards = fallingCards(16, 11);
    for (final c in cards) {
      expect(c.y(0, 640), lessThan(0));
      expect(c.y(500, 640), greaterThan(c.y(0, 640)));
      expect(c.y(6000, 640), inInclusiveRange(-140, 780));
    }
  });

  testWidgets('لمسة واحدة تتخطى الافتتاحية', (tester) async {
    phone(tester);
    final sound = await start(tester);
    await run(tester, 600);
    await tester.tap(find.byKey(const ValueKey('intro-skip')));
    await tester.pumpAndSettle();
    expect(find.text('الرئيسية هنا'), findsOneWidget);
    expect(sound.calls, contains('dispose'));
    await tester.pump(const Duration(seconds: 12));
    expect(tester.takeException(), isNull);
  });

  testWidgets('كتم الصوت لا يتخطى ويُحفظ', (tester) async {
    phone(tester);
    final sound = await start(tester);
    await run(tester, 300);
    await tester.tap(find.byKey(const ValueKey('intro-mute')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(settings.introSound, isFalse);
    expect(sound.calls.last, 'stop');
    expect(find.byType(IntroScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('intro-skip')));
    await tester.pumpAndSettle();
    await settings.load();
    expect(settings.introSound, isFalse);
    await tester.pumpWidget(const SizedBox());
    final again = await start(tester);
    expect(again.calls, isEmpty);
    await tester.tap(find.byKey(const ValueKey('intro-skip')));
    await tester.pumpAndSettle();
  });

  testWidgets('تقليل الحركة: صورة ثابتة قصيرة بلا صوت', (tester) async {
    phone(tester);
    final sound = await start(tester, reduceMotion: true);
    expect(find.text('استوديو الإبداع\nمساحتك لصناعة أفكارك'), findsOneWidget);
    await run(tester, 1400);
    await tester.pumpAndSettle();
    expect(find.text('الرئيسية هنا'), findsOneWidget);
    expect(sound.calls, isNot(contains('play')));
  });

  testWidgets('تعمل على أحجام شاشات مختلفة', (tester) async {
    for (final size in const [
      Size(320, 568),
      Size(412, 915),
      Size(800, 1280),
      Size(780, 360),
    ]) {
      phone(tester, size);
      await start(tester);
      for (var i = 0; i < 12; i++) {
        await run(tester, 500);
        expect(tester.takeException(), isNull, reason: '$size');
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('في التطبيق: لا تتكرر، ويمكن إيقافها', (tester) async {
    phone(tester);
    await LibraryStore.instance.load();
    await settings.set('introSound', false);
    await tester.pumpWidget(const StudioApp(intro: true));
    await tester.pump();
    expect(find.byType(IntroScreen), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('intro-skip')));
    await tester.pumpAndSettle();
    expect(find.byType(HomeScreen), findsOneWidget);
    for (final tab in ['المكتبة', 'مشاريعي', 'المزيد', 'الرئيسية']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(find.byType(IntroScreen), findsNothing, reason: tab);
    }
    await settings.set('themeMode', 'dark');
    await tester.pumpAndSettle();
    expect(find.byType(IntroScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());

    await settings.set('intro', false);
    await tester.pumpWidget(const StudioApp(intro: true));
    await tester.pumpAndSettle();
    expect(find.byType(IntroScreen), findsNothing);
    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('إطارات المعاينة', (tester) async {
    TestWidgetsFlutterBinding.ensureInitialized();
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
        ..addFont(
            Future.value(ByteData.sublistView(file.readAsBytesSync())));
      await loader.load();
    }
    phone(tester, stageSize);
    final key = GlobalKey();
    Directory('build/previews/intro').createSync(recursive: true);
    for (var frame = 0; frame <= 6800 * 30 ~/ 1000; frame++) {
      await tester.pumpWidget(Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: key,
          child: ColoredBox(
              color: const Color(0xFF0A0620), child: IntroStage(frame * 1000 / 30)),
        ),
      ));
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('build/previews/intro/${'$frame'.padLeft(3, '0')}.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
      });
    }
    expect(tester.takeException(), isNull);
  });
}
