import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sudan_design_studio/newspaper_model.dart';
import 'package:sudan_design_studio/newspaper_studio.dart';

Future<String> draft() async =>
    (await SharedPreferences.getInstance()).getString('paper_draft') ?? '';

Future<void> open(WidgetTester tester,
    [Size screen = const Size(900, 420)]) async {
  tester.view.physicalSize = screen;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(
    home: Directionality(
        textDirection: TextDirection.rtl, child: NewspaperStudio()),
  ));
  await tester.pumpAndSettle();
}

Future<void> addText(WidgetTester tester, String text) async {
  await tester.tap(find.text('أداة النص'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.text('موافق'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('النموذج: إضافة وتراجع وإعادة', () {
    final doc = NewsDoc()..addAll([textBox(0, 0, 100, 50, 'خبر')]);
    expect(doc.items.length, 1);
    doc.undo();
    expect(doc.items, isEmpty);
    doc.redo();
    expect(doc.items.length, 1);
  });

  test('النموذج: النسخ مستقل والترتيب يعمل', () {
    final doc = NewsDoc()..addAll([textBox(0, 0, 100, 50, 'أصل')]);
    final first = doc.items.first as Json;
    final copy = doc.duplicate(first);
    copy['text'] = 'نسخة';
    expect(first['text'], 'أصل');
    doc.order(copy, 0);
    expect(identical(doc.items.first, copy), isTrue);
  });

  test('النموذج: الصفحات', () {
    final doc = NewsDoc()..addAll([textBox(0, 0, 100, 50, 'أولى')]);
    doc.addPage();
    expect(doc.pages.length, 2);
    expect(doc.page, 1);
    doc.movePage(1, 0);
    expect(doc.page, 0);
    expect(doc.items, isEmpty);
    doc.duplicatePage();
    expect(doc.pages.length, 3);
    doc.removePage();
    expect(doc.pages.length, 2);
  });

  test('النموذج: الحفظ وإعادة الفتح', () {
    final doc = NewsDoc()..addAll([textBox(5, 6, 100, 50, 'محفوظ')]);
    doc.setSize('A3', 297, 420);
    final other = NewsDoc()..load(doc.encode());
    expect(other.encode(), doc.encode());
  });

  test('الأعمدة لا تفقد أي كلمة', () {
    final parts = splitColumns('أ ب ت ث ج ح خ', 3);
    expect(parts.length, 3);
    expect(parts.join(' ').trim(), 'أ ب ت ث ج ح خ');
  });

  test('التفاف النص: السطر ينقسم حول الصورة', () {
    final parts =
        lineSegments([const Rect.fromLTWH(40, 0, 20, 30)], 10, 15, 100);
    expect(parts, [(60.0, 100.0), (0.0, 40.0)]);
    expect(lineSegments([const Rect.fromLTWH(40, 0, 20, 30)], 40, 15, 100),
        [(0.0, 100.0)]);
  });

  testWidgets('الواجهة: تظهر على شاشة أفقية دون تجاوز', (tester) async {
    await open(tester);
    expect(find.text('أداة النص'), findsOneWidget);
    expect(find.text('خصائص الصفحة'), findsOneWidget);
    expect(find.text('إضافة صفحة'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('الأدوات: نص ثم تراجع ثم إعادة', (tester) async {
    await open(tester);
    await addText(tester, 'خبر عاجل');
    expect(await draft(), contains('خبر عاجل'));
    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(await draft(), isNot(contains('خبر عاجل')));
    await tester.tap(find.text('إعادة'));
    await tester.pumpAndSettle();
    expect(await draft(), contains('خبر عاجل'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('الأدوات: استعادة آخر مشروع', (tester) async {
    final doc = NewsDoc()..addAll([textBox(0, 0, 100, 50, 'سابق')]);
    doc.addPage();
    SharedPreferences.setMockInitialValues({'paper_draft': doc.encode()});
    await open(tester);
    expect(find.text('1 / 2'), findsOneWidget);
  });

  testWidgets('الأدوات: إضافة صفحة', (tester) async {
    await open(tester);
    await tester.tap(find.text('إضافة صفحة'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
  });

  testWidgets('الواجهة: الوضع الطولي دون تجاوز', (tester) async {
    await open(tester, const Size(400, 840));
    expect(find.text('أداة النص'), findsOneWidget);
    expect(find.text('خصائص الصفحة'), findsOneWidget);
    expect(find.text('إضافة صفحة'), findsOneWidget);
    await addText(tester, 'طولي');
    expect(await draft(), contains('طولي'));
    expect(tester.takeException(), isNull);
  });
}
