import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'app_info.dart';
import 'services.dart';
import 'store.dart';
import 'strings.dart';
import 'support.dart';
import 'widgets.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  PackageInfo? _info;
  bool _checking = false;
  String? _result;
  String? _download;

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _info = info);
    });
  }

  Future<void> _check() async {
    if (!AppSettings.instance.network) {
      say(context, 'الإنترنت معطل من إعدادات البيانات'.tr);
      return;
    }
    setState(() {
      _checking = true;
      _result = null;
      _download = null;
    });
    try {
      final (number, url) = await Updates.check();
      final mine = int.tryParse(_info?.buildNumber ?? '') ?? 0;
      _download = number > mine ? url : null;
      _result = number > mine
          ? '${'توجد نسخة أحدث رقم'.tr} $number'
          : 'أنت تستخدم أحدث نسخة'.tr;
    } catch (e) {
      _result = 'تعذر التحقق. تأكد من الاتصال بالإنترنت'.tr;
    }
    if (mounted) setState(() => _checking = false);
  }

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'معلومات التطبيق',
        builder: (context) {
          final scheme = Theme.of(context).colorScheme;
          return [
            Center(
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(Icons.design_services_outlined,
                    size: 46, color: scheme.onPrimary),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(appName.tr,
                  style: Theme.of(context).textTheme.titleLarge),
            ),
            const SizedBox(height: 16),
            Box([
              Item(Icons.tag, 'رقم الإصدار'.tr, subtitle: _info?.version ?? '…'),
              Item(Icons.numbers, 'رقم البناء'.tr,
                  subtitle: _info?.buildNumber ?? '…'),
              Item(Icons.event_outlined, 'تاريخ آخر تحديث'.tr,
                  subtitle: buildDate.isEmpty ? 'غير متوفر'.tr : buildDate),
              Item(Icons.person_outline, 'اسم المطور'.tr,
                  subtitle: developerName),
              Item(Icons.mail_outline, 'بريد الدعم'.tr,
                  subtitle: supportEmail,
                  onTap: () => openLink(context, 'mailto:$supportEmail')),
            ]),
            FilledButton.icon(
              onPressed: _checking ? null : _check,
              icon: const Icon(Icons.system_update_outlined),
              label: Text('التحقق من التحديثات'.tr),
            ),
            if (_checking) const LinearProgressIndicator(),
            if (_result != null)
              Padding(
                padding: const EdgeInsets.all(10),
                child: Center(child: Text(_result!)),
              ),
            if (_download != null)
              OutlinedButton.icon(
                onPressed: () => openLink(context, _download!),
                icon: const Icon(Icons.download_outlined),
                label: Text('تنزيل النسخة الجديدة'.tr),
              ),
            const SizedBox(height: 12),
            Box([
              Item(Icons.new_releases_outlined, 'ما الجديد'.tr,
                  onTap: () => openPage(
                      context, const TextListPage('ما الجديد', changelog))),
              Item(Icons.handshake_outlined, 'اتفاقية الاستخدام'.tr,
                  onTap: () => openPage(context,
                      const TextListPage('اتفاقية الاستخدام', terms))),
              Item(Icons.privacy_tip_outlined, 'سياسة الخصوصية'.tr,
                  onTap: () => openPage(context,
                      const TextListPage('سياسة الخصوصية', privacyPolicy))),
              Item(Icons.copyright, 'حقوق الملكية والتراخيص'.tr,
                  onTap: () => showLicensePage(
                        context: context,
                        applicationName: appName,
                        applicationVersion: _info?.version,
                      )),
            ]),
          ];
        },
      );
}
