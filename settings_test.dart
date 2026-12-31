import 'dart:io';
import 'dart:math';

import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/library.dart';
import 'package:sudan_design_studio/main.dart';
import 'package:sudan_design_studio/newspaper_hub.dart';
import 'package:sudan_design_studio/newspaper_studio.dart';
import 'package:sudan_design_studio/settings/about.dart';
import 'package:sudan_design_studio/settings/advanced.dart';
import 'package:sudan_design_studio/settings/appearance.dart';
import 'package:sudan_design_studio/settings/general.dart';
import 'package:sudan_design_studio/settings/language.dart';
import 'package:sudan_design_studio/settings/services.dart';
import 'package:sudan_design_studio/settings/store.dart';
import 'package:sudan_design_studio/showcase/banner.dart';
import 'package:sudan_design_studio/settings/strings.dart';
import 'package:sudan_design_studio/settings/support.dart';
import 'package:sudan_design_studio/settings/theme.dart';
import 'package:sudan_design_studio/settings/widgets.dart';
import 'package:sudan_design_studio/settings_screen.dart';

import 'studio_helpers.dart';

final settings = AppSettings.instance;

// مجلد حقيقي بدلاً من مجلدات الهاتف
Directory useFolder() {
  final folder = Directory.systemTemp.createTempSync('settings_test');
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(channel, (call) async {
    final sub = call.method == 'getTemporaryDirectory' ? 'tmp' : 'docs';
    return (Directory('${folder.path}/$sub')..createSync()).path;
  });
  addTearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    folder.deleteSync(recursive: true);
  });
  return folder;
}

void phone(WidgetTester tester, [Size size = const Size(360, 740)]) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> show(WidgetTester tester, Widget page) async {
  phone(tester);
  await tester.pumpWidget(MaterialApp(
    home: Directionality(textDirection: TextDirection.rtl, child: page),
  ));
  await tester.pumpAndSettle();
}

Future<void> press(WidgetTester tester, String text) async {
  if (find.text(text).evaluate().isEmpty) {
    await tester.scrollUntilVisible(find.text(text), 200,
        scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(find.text(text).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

Future<void> loadFonts() async {
  Future<void> font(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final path in files) {
      final file = File(path);
      if (file.existsSync()) {
        loader.addFont(Future.value(
            ByteData.sublistView(file.readAsBytesSync())));
      }
    }
    await loader.load();
  }

  await font('Cairo', ['assets/fonts/Cairo0.ttf']);
  await font('Roboto', ['assets/fonts/Cairo0.ttf']);
  await font('MaterialIcons', [
    '${Platform.environment['FLUTTER_ROOT']}'
        '/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'
  ]);
}

// صورة معاينة للصفحة كما تظهر في التطبيق
Future<void> preview(WidgetTester tester, String name, Widget page) async {
  final key = GlobalKey();
  await tester.pumpWidget(RepaintBoundary(
    key: key,
    child: MaterialApp(
      key: ValueKey(name),
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: appTheme(settings.isDark() ? Brightness.dark : Brightness.light),
      home: page,
    ),
  ));
  await tester.pumpAndSettle();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('build/previews/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

void main() {
  // البنر المتحرك يُختبر في banner_test، ويُوقف هنا حتى تستقر الشاشة
  HomeShowcase.autoPlay = false;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await settings.load();
    PackageInfo.setMockInitialValues(
        appName: 'studio',
        packageName: 'com.sudandesign',
        version: '1.0.7',
        buildNumber: '7',
        buildSignature: '');
  });

  test('الإعدادات تُحفظ وتعود بعد إعادة التشغيل', () async {
    await settings.set('themeMode', 'dark');
    await settings.set('textScale', 1.15);
    await settings.set('language', 'en');
    await settings.load();
    expect([settings.themeMode, settings.textScale, settings.language],
        ['dark', 1.15, 'en']);
  });

  test('القيم غير الصحيحة لا تُقبل', () async {
    await settings.set('themeMode', 'purple');
    await settings.set('textScale', 9.0);
    await settings.set('language', 'fr');
    expect(settings.themeMode, 'system');
    expect(settings.textScale, 1.25);
    expect(settings.language, 'ar');
  });

  test('الوضع حسب الوقت يعبر منتصف الليل', () async {
    expect(AppSettings.inDarkHours(23 * 60, 18 * 60, 6 * 60), isTrue);
    expect(AppSettings.inDarkHours(3 * 60, 18 * 60, 6 * 60), isTrue);
    expect(AppSettings.inDarkHours(12 * 60, 18 * 60, 6 * 60), isFalse);
    await settings.set('themeMode', 'time');
    expect(settings.isDark(null, DateTime(2026, 1, 1, 20)), isTrue);
    expect(settings.isDark(null, DateTime(2026, 1, 1, 9)), isFalse);
  });

  test('تصدير الإعدادات واستيرادها', () async {
    await settings.set('font', 'Amiri');
    final file = settings.export();
    await settings.reset();
    expect(settings.font, 'Cairo');
    expect(await settings.import(file), greaterThan(5));
    expect(settings.font, 'Amiri');
    await expectLater(settings.import('{"app":"x"}'), throwsFormatException);
  });

  test('كل نصوص مركز الإعدادات لها ترجمة إنجليزية', () {
    final files = [
      ...Directory('lib/settings').listSync().whereType<File>(),
      File('lib/settings_screen.dart'),
      File('lib/profile_screen.dart'),
    ].where((f) => !f.path.endsWith('strings.dart'));
    final arabic = RegExp(r"'([^'\n$]*[\u0600-\u06ff][^'\n$]*)'");
    final missing = <String>{
      for (final f in files)
        for (final m in arabic.allMatches(f.readAsStringSync()))
          if (!englishStrings.containsKey(m.group(1))) m.group(1)!,
    };
    expect(missing, isEmpty);
    expect(languages.where((l) => l.supported).map((l) => l.code),
        ['ar', 'en']);
  });

  test('رقم أحدث نسخة يُقرأ من الإصدار المنشور', () {
    const body = '{"assets":['
        '{"name":"SudanDesignStudio.apk","browser_download_url":"a"},'
        '{"name":"SudanDesignStudio-v9.apk","browser_download_url":"b"},'
        '{"name":"SudanDesignStudio-v12.apk","browser_download_url":"c"}]}';
    expect(Updates.newest(body), (12, 'c'));
    expect(Updates.newest('{"assets":[]}'), isNull);
  });

  test('رسالة الشكوى تذهب إلى بريد الدعم', () {
    final link = mailLink('SDS-1', 'عنوان & شرح');
    expect(link.scheme, 'mailto');
    expect(link.path, 'bal964203706@gmail.com');
    expect(link.queryParameters, {'subject': 'SDS-1', 'body': 'عنوان & شرح'});
  });

  test('الإنترنت المعطل يمنع التحقق من التحديثات', () async {
    await settings.set('network', false);
    await expectLater(Updates.check(), throwsA(isA<SocketException>()));
  });

  test('الطلبات تُحفظ برقم مرجعي وتُحذف', () async {
    final number = Ticket.newNumber(DateTime(2026, 3, 5), Random(1));
    expect(number, matches(r'^SDS-20260305-\d{4}$'));
    final ticket = Ticket(
        number: number,
        type: 'bug',
        title: 'خطأ',
        body: 'شرح',
        created: DateTime(2026, 3, 5));
    await ticket.save();
    expect((await Ticket.all()).single.title, 'خطأ');
    await ticket.delete();
    expect(await Ticket.all(), isEmpty);
  });

  test('مسح المؤقت لا يلمس المشاريع، والنسخة الاحتياطية تعيدها', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final folder = useFolder();
    final image = File('${folder.path}/docs/images/a.img');
    image.createSync(recursive: true);
    image.writeAsBytesSync([1, 2, 3]);
    final temp = File('${folder.path}/tmp/t.bin');
    temp.createSync(recursive: true);
    temp.writeAsBytesSync(List.filled(500, 0));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('project_1', '{"image":"${image.path}"}');

    expect(await Storage.clearCache(), 500);
    expect(image.existsSync(), isTrue);

    final backup = await Backup.create();
    image.deleteSync();
    await prefs.remove('project_1');
    expect(await Backup.restore(backup), 1);
    expect(image.readAsBytesSync(), [1, 2, 3]);
    expect(prefs.getString('project_1'), contains('a.img'));
    await expectLater(
        Backup.restore(Uint8List.fromList([1, 2, 3])), throwsA(anything));

    await Storage.wipe();
    expect(image.existsSync(), isFalse);
    expect(prefs.getString('project_1'), isNull);
  });

  testWidgets('الرئيسية: كل مجموعة تفتح صفحتها', (tester) async {
    useFolder();
    await show(tester, SettingsScreen(onBanner: () async {}));
    for (final (title, type) in [
      ('المظهر والتخصيص', AppearancePage),
      ('اللغة والمنطقة', LanguagePage),
      ('إعدادات التطبيق العامة', GeneralPage),
      ('الشكاوى والاقتراحات', ComplaintsPage),
      ('المساعدة والدعم', HelpPage),
      ('الأدوات المتقدمة', AdvancedPage),
      ('معلومات التطبيق', AboutPage),
    ]) {
      await press(tester, title);
      expect(find.byType(type), findsOneWidget, reason: title);
      expect(tester.takeException(), isNull, reason: title);
      await tester.tap(find.byType(BackButton).last);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('البحث يجد الإعداد ويفتح صفحته', (tester) async {
    await show(tester, SettingsScreen(onBanner: () async {}));
    await tester.enterText(
        find.byKey(const ValueKey('settings-search')), 'حجم الخط');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'حجم الخط'));
    await tester.pumpAndSettle();
    expect(find.byType(AppearancePage), findsOneWidget);
  });

  testWidgets('المظهر: الوضع والخلفية والاستعادة', (tester) async {
    await show(tester, const AppearancePage());
    await press(tester, 'داكن');
    expect(settings.themeMode, 'dark');
    await press(tester, 'حسب الوقت');
    expect(find.text('18:00'), findsOneWidget);
    await press(tester, 'نقاط');
    expect(settings.background, 'dots');
    await press(tester, 'واسعة');
    expect(settings.density, 'wide');
    await press(tester, 'استعادة المظهر الافتراضي');
    await tester.tap(find.text('استعادة'));
    await tester.pumpAndSettle();
    expect([settings.themeMode, settings.background, settings.density],
        ['system', 'default', 'comfortable']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('اللغة: معاينة ثم تطبيق يقلب الاتجاه', (tester) async {
    await show(tester, const LanguagePage());
    await press(tester, 'English');
    expect(find.text('Appearance'), findsOneWidget);
    expect(settings.language, 'ar');
    await tester.tap(find.text('تطبيق'));
    await tester.pumpAndSettle();
    expect(settings.language, 'en');
    expect(find.text('Language and region'), findsOneWidget);
    expect(
        Directionality.of(tester.element(find.text('Language and region'))),
        TextDirection.ltr);
    await tester.enterText(find.byType(TextField), 'fren');
    await tester.pumpAndSettle();
    expect(find.text('Français'), findsOneWidget);
    expect(find.text('No translation yet'), findsOneWidget);
  });

  testWidgets('الإعدادات العامة: المفاتيح والصفحات الفرعية', (tester) async {
    useFolder();
    await show(tester, const GeneralPage());
    await press(tester, 'اهتزاز اللمس');
    expect(settings.haptics, isFalse);
    await press(tester, 'البيانات والاستخدام');
    await press(tester, 'السماح باستخدام الإنترنت');
    expect(settings.network, isFalse);
    await tester.tap(find.byType(BackButton).last);
    await tester.pumpAndSettle();
    for (final title in ['الخصوصية', 'الأمان']) {
      await press(tester, title);
      expect(tester.takeException(), isNull, reason: title);
      await tester.tap(find.byType(BackButton).last);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('الشكوى: تُحفظ برقم وتظهر في السجل', (tester) async {
    await show(tester, const ComplaintsPage());
    await press(tester, 'تقييم تجربة الاستخدام');
    await press(tester, 'حفظ وإرسال');
    expect(find.text('اكتب العنوان والشرح أولاً'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('star-4')));
    await tester.enterText(
        find.byKey(const ValueKey('ticket-title')), 'ممتاز');
    await tester.enterText(
        find.byKey(const ValueKey('ticket-body')), 'تجربة جيدة');
    ScaffoldMessenger.of(tester.element(find.byType(TicketForm)))
        .removeCurrentSnackBar();
    await tester.pumpAndSettle();
    await press(tester, 'حفظ وإرسال');
    expect(find.text('تم حفظ طلبك'), findsOneWidget);
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    final ticket = (await Ticket.all()).single;
    expect([ticket.type, ticket.rating, ticket.shared], ['rating', 4, false]);
    await press(tester, 'ممتاز');
    expect(find.textContaining(ticket.number), findsOneWidget);
    await press(tester, 'حذف الطلب');
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();
    expect(await Ticket.all(), isEmpty);
  });

  testWidgets('المساعدة: الأسئلة والقوانين تفتح', (tester) async {
    await show(tester, const HelpPage());
    for (final title in [
      'الأسئلة الشائعة',
      'دليل الاستخدام',
      'سياسة الخصوصية',
      'شروط الاستخدام',
    ]) {
      await press(tester, title);
      expect(tester.takeException(), isNull, reason: title);
      await tester.tap(find.byType(BackButton).last);
      await tester.pumpAndSettle();
    }
  });

  testWidgets('المعلومات: رقم الإصدار من التطبيق نفسه', (tester) async {
    await settings.set('network', false);
    await show(tester, const AboutPage());
    expect(find.text('1.0.7'), findsOneWidget);
    expect(find.text('Moatasim'), findsOneWidget);
    expect(find.text('bal964203706@gmail.com'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    await press(tester, 'التحقق من التحديثات');
    expect(find.text('الإنترنت معطل من إعدادات البيانات'), findsOneWidget);
    await press(tester, 'ما الجديد');
    expect(tester.takeException(), isNull);
  });

  testWidgets('الأدوات المتقدمة: إعادة الضبط والسجل', (tester) async {
    await settings.set('font', 'Amiri');
    await show(tester, const AdvancedPage());
    await press(tester, 'إعادة ضبط الإعدادات');
    await tester.tap(find.text('إعادة ضبط'));
    await tester.pumpAndSettle();
    expect(settings.font, 'Cairo');
    expect((await settings.logs()).single, contains('إعادة ضبط'));
    await press(tester, 'سجل العمليات');
    expect(find.textContaining('إعادة ضبط الإعدادات'), findsOneWidget);
    await press(tester, 'مسح السجل');
    expect(find.text('السجل فارغ'), findsOneWidget);
  });

  testWidgets('التطبيق كله يتبع الوضع وحجم الخط والخلفية', (tester) async {
    phone(tester);
    await LibraryStore.instance.load();
    await tester.pumpWidget(const StudioApp());
    await tester.pumpAndSettle();
    final context = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(context).brightness, Brightness.light);
    await settings.set('themeMode', 'dark');
    await settings.set('textScale', 1.25);
    await settings.set('iconScale', 1.3);
    await settings.set('background', 'grid');
    await tester.pumpAndSettle();
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(Theme.of(context).iconTheme.size, closeTo(31.2, 0.01));
    expect(MediaQuery.textScalerOf(context).scale(10), 12.5);
    for (var i = 0; i < 6; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('استوديو الصحف يعمل بأكبر خط وأيقونات', (tester) async {
    await settings.set('textScale', 1.25);
    await settings.set('iconScale', 1.3);
    await settings.set('themeMode', 'dark');
    phone(tester);
    await tester.pumpWidget(MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.25)),
        child: child!,
      ),
      home: const Directionality(
          textDirection: TextDirection.rtl, child: NewspaperStudio()),
    ));
    await tester.pumpAndSettle();
    for (final category in ['النصوص', 'الصور']) {
      if (find.text(category).evaluate().isEmpty) continue;
      await pressOn(tester, find.text(category).first);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: category);
      final back = find.byTooltip('رجوع للأقسام');
      if (back.evaluate().isNotEmpty) {
        await tester.tap(back.first);
        await tester.pumpAndSettle();
      }
    }
    await settings.reset();
  });

  test('ألوان مركز الإعدادات أبيض وأسود ورمادي فقط', () {
    for (final brightness in Brightness.values) {
      final theme = monoTheme(brightness);
      final c = theme.colorScheme;
      for (final color in [
        c.primary, c.secondaryContainer, c.surface, c.surfaceContainerLow,
        c.outline, c.error, theme.canvasColor, theme.cardColor,
      ]) {
        expect([color.r, color.g, color.b].reduce(max) -
            [color.r, color.g, color.b].reduce(min), lessThan(0.01),
            reason: '$brightness $color');
      }
    }
  });

  testWidgets('صور معاينة مركز الإعدادات', (tester) async {
    await loadFonts();
    phone(tester, const Size(360, 780));
    await LibraryStore.instance.load();
    Widget home() => SettingsScreen(onBanner: () async {});
    await preview(tester, 'settings-light', home());
    await preview(tester, 'appearance-light', const AppearancePage());
    await settings.set('themeMode', 'dark');
    await preview(tester, 'settings-dark', home());
    await preview(tester, 'home-dark', const HomeScreen());
    await preview(tester, 'hub-dark', const NewspaperHub());
    await settings.set('background', 'waves');
    await preview(tester, 'settings-dark-waves', home());
    await settings.set('background', 'default');
    await settings.set('themeMode', 'light');
    await preview(tester, 'home-light', const HomeScreen());
    await settings.set('language', 'en');
    await preview(tester, 'settings-english', home());
    expect(tester.takeException(), isNull);
  });
}
