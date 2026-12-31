import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// التنقل في صف الأدوات بفروعه المتداخلة
Future<void> press(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Future<void> closeSection(WidgetTester tester) async {
  for (final tip in ['رجوع للفروع', 'رجوع للأقسام']) {
    if (find.byTooltip(tip).evaluate().isNotEmpty) {
      await press(tester, find.byTooltip(tip));
    }
  }
}

// يفتح فروع القسم المفتوح واحداً واحداً حتى يظهر الزر
Future<void> revealTool(WidgetTester tester, Finder item) async {
  for (var i = 0; item.evaluate().isEmpty; i++) {
    final group = find.byKey(ValueKey('group-$i'));
    if (group.evaluate().isEmpty) return;
    await press(tester, group);
    if (item.evaluate().isEmpty) {
      await press(tester, find.byTooltip('رجوع للفروع'));
    }
  }
}
