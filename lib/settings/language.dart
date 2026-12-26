import 'package:flutter/material.dart';

import 'store.dart';
import 'strings.dart';
import 'widgets.dart';

class LanguagePage extends StatefulWidget {
  const LanguagePage({super.key});

  @override
  State<LanguagePage> createState() => _LanguagePageState();
}

class _LanguagePageState extends State<LanguagePage> {
  String _query = '';

  Future<void> _preview(AppLanguage lang) async {
    final apply = await showDialog<bool>(
      context: context,
      builder: (ctx) => MonoScope(
        child: Directionality(
          textDirection: lang.rtl ? TextDirection.rtl : TextDirection.ltr,
          child: AlertDialog(
            title: Text(lang.native),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final sample in const [
                  'الإعدادات',
                  'المظهر والتخصيص',
                  'الشكاوى والاقتراحات',
                  'معلومات التطبيق',
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(translate(sample, lang.code)),
                  ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text('إلغاء'.tr)),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text('تطبيق'.tr)),
            ],
          ),
        ),
      ),
    );
    if (apply == true) await AppSettings.instance.set('language', lang.code);
  }

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'اللغة والمنطقة',
        builder: (context) {
          final s = AppSettings.instance;
          final found =
              languages.where((l) => l.matches(_query)).toList();
          final locale =
              WidgetsBinding.instance.platformDispatcher.locale.toLanguageTag();
          return [
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'ابحث عن لغة'.tr,
              ),
            ),
            const SizedBox(height: 12),
            Note('العربية مكتملة في كل التطبيق. الإنجليزية مترجمة لمركز الإعدادات فقط، وبقية الشاشات تظل بالعربية'
                .tr),
            for (final lang in found)
              Card(
                child: ListTile(
                  enabled: lang.supported,
                  leading: Icon(s.language == lang.code
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked),
                  title: Text(lang.native),
                  subtitle: Text(lang.status.tr),
                  onTap: lang.supported ? () => _preview(lang) : null,
                ),
              ),
            if (found.isEmpty) Note('لا توجد لغة بهذا الاسم'.tr),
            Heading('المنطقة'.tr),
            Box([
              Item(Icons.public, 'منطقة الجهاز'.tr, subtitle: locale),
              Item(Icons.schedule, 'المنطقة الزمنية'.tr,
                  subtitle: DateTime.now().timeZoneName),
            ]),
          ];
        },
      );
}
