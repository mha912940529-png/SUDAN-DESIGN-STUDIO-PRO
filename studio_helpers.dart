import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// التنقل في صف الأدوات بفروعه المتداخلة
Future<void> pressOn(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> closeSection(WidgetTester tester) async {
  final open = find.byTooltip('رجوع للأقسام');
  if (open.evaluate().isNotEmpty) await pressOn(tester, open);
}

// يفتح فروع القسم المفتوح واحداً واحداً حتى يظهر الزر
Future<void> revealTool(WidgetTester tester, Finder item) async {
  for (var i = 0; item.evaluate().isEmpty; i++) {
    final group = find.byKey(ValueKey('group-$i'));
    if (group.evaluate().isEmpty) return;
    await pressOn(tester, group);
  }
}

// أدوات العنصر المحدد داخل فروعها
Future<void> revealElementTool(WidgetTester tester, Finder item) async {
  if (item.evaluate().isNotEmpty) return;
  for (final g in ['shape', 'look', 'place']) {
    await pressOn(tester, find.byKey(ValueKey('dgroup-$g')));
    if (item.evaluate().isNotEmpty) return;
  }
}
