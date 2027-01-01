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
  // مع عنصر محدد تُفتح شبكة الأقسام من أدواته
  final sections = find.byKey(const ValueKey('dock-sections'));
  if (sections.evaluate().isNotEmpty) await pressOn(tester, sections);
}

// أوامر القسم والعنصر كلها في شبكة واحدة، فلا فروع تُفتح
Future<void> revealTool(WidgetTester tester, Finder item) async {}

Future<void> revealElementTool(WidgetTester tester, Finder item) async {}
