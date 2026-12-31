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
  for (final tip in ['رجوع للفروع', 'رجوع للأقسام']) {
    if (find.byTooltip(tip).evaluate().isNotEmpty) {
      await pressOn(tester, find.byTooltip(tip));
    }
  }
}

// يفتح فروع القسم المفتوح واحداً واحداً حتى يظهر الزر
Future<void> revealTool(WidgetTester tester, Finder item) async {
  for (var i = 0; item.evaluate().isEmpty; i++) {
    final group = find.byKey(ValueKey('group-$i'));
    if (group.evaluate().isEmpty) return;
    await pressOn(tester, group);
    if (item.evaluate().isEmpty) {
      await pressOn(tester, find.byTooltip('رجوع للفروع'));
    }
  }
}

// أدوات العنصر المحدد داخل فروعها
Future<void> revealElementTool(WidgetTester tester, Finder item) async {
  if (item.evaluate().isNotEmpty) return;
  final up = find.byTooltip('رجوع لأدوات العنصر');
  if (up.evaluate().isNotEmpty) await pressOn(tester, up);
  for (final g in ['shape', 'look', 'place']) {
    await pressOn(tester, find.byKey(ValueKey('dgroup-$g')));
    if (item.evaluate().isNotEmpty) return;
    await pressOn(tester, up);
  }
}
