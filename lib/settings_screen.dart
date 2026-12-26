import 'dart:io';

import 'package:flutter/material.dart';

import 'profile_screen.dart';
import 'settings/about.dart';
import 'settings/advanced.dart';
import 'settings/appearance.dart';
import 'settings/general.dart';
import 'settings/language.dart';
import 'settings/strings.dart';
import 'settings/support.dart';
import 'settings/widgets.dart';

export 'profile_screen.dart';

class _Group {
  const _Group(this.icon, this.title, this.description, this.page);
  final IconData icon;
  final String title;
  final String description;
  final Widget Function() page;
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.onBanner});
  // تغيير صورة الإعلان في الرئيسية
  final Future<void> Function() onBanner;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Profile _profile = const Profile();
  String _query = '';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final profile = await Profile.load();
    if (mounted) setState(() => _profile = profile);
  }

  Future<void> _open(Widget page) async {
    await Navigator.push(
        context, MaterialPageRoute<void>(builder: (_) => page));
    await _reload();
  }

  List<_Group> get _groups => [
        _Group(
            Icons.palette_outlined,
            'المظهر والتخصيص',
            'الوضع والخلفية والخط والأيقونات',
            () => AppearancePage(onBanner: widget.onBanner)),
        _Group(Icons.language, 'اللغة والمنطقة', 'لغة الواجهة واتجاهها',
            () => const LanguagePage()),
        _Group(Icons.tune, 'إعدادات التطبيق العامة',
            'الأصوات والأذونات والملفات والخصوصية', () => const GeneralPage()),
        _Group(Icons.forum_outlined, 'الشكاوى والاقتراحات',
            'أبلغ عن مشكلة أو اطلب ميزة', () => const ComplaintsPage()),
        _Group(Icons.help_outline, 'المساعدة والدعم',
            'الأسئلة والدليل وسياسة الخصوصية', () => const HelpPage()),
        _Group(Icons.construction_outlined, 'الأدوات المتقدمة',
            'النسخ الاحتياطي والتخزين والتشخيص', () => const AdvancedPage()),
        _Group(Icons.info_outline, 'معلومات التطبيق',
            'الإصدار والتحديثات وما الجديد', () => const AboutPage()),
      ];

  // كل إعداد وكلمات البحث عنه والصفحة التي تحتويه
  static const _index = <(String, String)>[
    ('الملف الشخصي', 'profile'),
    ('الاسم والصورة والبريد', 'profile'),
    ('الوضع الداكن والفاتح', 'المظهر والتخصيص'),
    ('خلفية التطبيق', 'المظهر والتخصيص'),
    ('حجم الخط', 'المظهر والتخصيص'),
    ('نوع الخط', 'المظهر والتخصيص'),
    ('حجم الأيقونات', 'المظهر والتخصيص'),
    ('كثافة الواجهة والمسافات', 'المظهر والتخصيص'),
    ('صورة الإعلان في الرئيسية', 'المظهر والتخصيص'),
    ('اللغة', 'اللغة والمنطقة'),
    ('صوت اللمس', 'إعدادات التطبيق العامة'),
    ('اهتزاز اللمس', 'إعدادات التطبيق العامة'),
    ('الإشعارات', 'إعدادات التطبيق العامة'),
    ('أذونات التطبيق', 'إعدادات التطبيق العامة'),
    ('الخصوصية', 'إعدادات التطبيق العامة'),
    ('الأمان', 'إعدادات التطبيق العامة'),
    ('مسح الملفات المؤقتة', 'الأدوات المتقدمة'),
    ('إنشاء نسخة احتياطية', 'الأدوات المتقدمة'),
    ('استعادة نسخة احتياطية', 'الأدوات المتقدمة'),
    ('تصدير الإعدادات', 'الأدوات المتقدمة'),
    ('استيراد الإعدادات', 'الأدوات المتقدمة'),
    ('إعادة ضبط الإعدادات', 'الأدوات المتقدمة'),
    ('تشخيص المشكلات', 'الأدوات المتقدمة'),
    ('إرسال شكوى', 'الشكاوى والاقتراحات'),
    ('إرسال اقتراح', 'الشكاوى والاقتراحات'),
    ('الأسئلة الشائعة', 'المساعدة والدعم'),
    ('سياسة الخصوصية', 'المساعدة والدعم'),
    ('شروط الاستخدام', 'المساعدة والدعم'),
    ('التحقق من التحديثات', 'معلومات التطبيق'),
    ('رقم الإصدار', 'معلومات التطبيق'),
  ];

  void _openTarget(String target) {
    if (target == 'profile') {
      _open(ProfileScreen(profile: _profile));
    } else {
      _open(_groups.firstWhere((g) => g.title == target).page());
    }
  }

  List<Widget> _results(String query) {
    final q = query.toLowerCase();
    final found = [
      for (final e in _index)
        if (e.$1.contains(query) || e.$1.tr.toLowerCase().contains(q)) e,
    ];
    return [
      if (found.isEmpty) Note('لا يوجد إعداد بهذا الاسم'.tr),
      for (final e in found)
        Card(
          child: ListTile(
            leading: const Icon(Icons.tune),
            title: Text(e.$1.tr),
            subtitle: Text(
                (e.$2 == 'profile' ? 'الملف الشخصي' : e.$2).tr),
            onTap: () => _openTarget(e.$2),
          ),
        ),
    ];
  }

  Widget _profileCard(BuildContext context) {
    final p = _profile;
    return Card(
      child: ListTile(
        key: const ValueKey('profile-card'),
        contentPadding: const EdgeInsets.all(14),
        leading: CircleAvatar(
          radius: 28,
          backgroundImage: p.photo == null ? null : FileImage(File(p.photo!)),
          child: p.photo == null ? const Icon(Icons.person_outline) : null,
        ),
        title: Text(p.isEmpty ? 'إنشاء ملف شخصي (اختياري)'.tr : p.name,
            style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Text(p.isEmpty ? 'الاسم والصورة والبريد'.tr : p.email),
        trailing: const Icon(Icons.edit_outlined),
        onTap: () => _open(ProfileScreen(profile: p)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'الإعدادات',
        builder: (context) => [
          Appear(0, _profileCard(context)),
          TextField(
            key: const ValueKey('settings-search'),
            onChanged: (v) => setState(() => _query = v.trim()),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'ابحث في الإعدادات'.tr,
            ),
          ),
          const SizedBox(height: 14),
          if (_query.isNotEmpty)
            ..._results(_query)
          else
            for (final (i, g) in _groups.indexed)
              Appear(
                i + 1,
                Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 4),
                    leading: Icon(g.icon),
                    title: Text(g.title.tr,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(g.description.tr),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                    onTap: () => _open(g.page()),
                  ),
                ),
              ),
        ],
      );
}
