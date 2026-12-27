import 'package:app_settings/app_settings.dart' as system;
import 'package:flutter/material.dart';

import '../profile_screen.dart';
import 'advanced.dart';
import 'store.dart';
import 'strings.dart';
import 'widgets.dart';

// يفتح صفحة التطبيق في إعدادات أندرويد
Future<void> openSystem(BuildContext context,
    [system.AppSettingsType type = system.AppSettingsType.settings]) async {
  try {
    await system.AppSettings.openAppSettings(type: type);
  } catch (e) {
    if (context.mounted) say(context, 'تعذر فتح إعدادات النظام'.tr);
  }
}

class GeneralPage extends StatelessWidget {
  const GeneralPage({super.key});

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'إعدادات التطبيق العامة',
        builder: (context) {
          final s = AppSettings.instance;
          return [
            Heading('الأصوات والاهتزاز'.tr),
            Box([
              Toggle(Icons.volume_up_outlined, 'صوت اللمس'.tr, 'sounds',
                  value: s.sounds,
                  subtitle: 'يعمل إذا كان صوت اللمس مفعلاً في الهاتف'.tr),
              Toggle(Icons.vibration, 'اهتزاز اللمس'.tr, 'haptics',
                  value: s.haptics),
            ]),
            Heading('الافتتاحية'.tr),
            Box([
              Toggle(Icons.movie_outlined, 'عرض الافتتاحية عند التشغيل'.tr,
                  'intro',
                  value: s.intro),
              Toggle(Icons.music_note_outlined, 'صوت الافتتاحية'.tr,
                  'introSound',
                  value: s.introSound,
                  subtitle: 'يتبع وضع الصامت في الهاتف'.tr),
            ]),
            Heading('الإشعارات والأذونات'.tr),
            Box([
              Item(Icons.notifications_none, 'الإشعارات'.tr,
                  subtitle:
                      'التطبيق لا يرسل إشعارات حالياً. اضغط لفتح إعدادها في الهاتف'
                          .tr,
                  onTap: () => openSystem(
                      context, system.AppSettingsType.notification)),
              Item(Icons.verified_user_outlined, 'أذونات التطبيق'.tr,
                  subtitle: 'تُدار من إعدادات الهاتف'.tr,
                  onTap: () => openSystem(context)),
              Item(Icons.power_settings_new, 'التشغيل عند فتح الهاتف'.tr,
                  subtitle:
                      'غير مطبق: تطبيق التصميم لا يحتاج أن يعمل من تلقاء نفسه'
                          .tr),
            ]),
            Heading('البيانات والخصوصية'.tr),
            Box([
              Item(Icons.folder_outlined, 'الملفات والتخزين المؤقت'.tr,
                  onTap: () => openPage(context, const StoragePage())),
              Item(Icons.privacy_tip_outlined, 'الخصوصية'.tr,
                  onTap: () => openPage(context, const PrivacyPage())),
              Item(Icons.lock_outline, 'الأمان'.tr,
                  onTap: () => openPage(context, const SecurityPage())),
              Item(Icons.data_usage, 'البيانات والاستخدام'.tr,
                  onTap: () => openPage(context, const DataPage())),
            ]),
          ];
        },
      );
}

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'الخصوصية',
        builder: (context) => [
          Box([
            Item(Icons.smartphone, 'مكان بياناتك'.tr,
                subtitle:
                    'مشاريعك وملفك الشخصي وإعداداتك محفوظة في هذا الهاتف فقط'.tr),
            Item(Icons.visibility_off_outlined, 'التتبع والإعلانات'.tr,
                subtitle: 'لا توجد أدوات تتبع ولا إعلانات ولا حسابات'.tr),
            Item(Icons.person_outline, 'الملف الشخصي'.tr,
                onTap: () async {
              final profile = await Profile.load();
              if (context.mounted) {
                openPage(context, ProfileScreen(profile: profile));
              }
            }),
            Item(Icons.delete_outline, 'حذف كل بياناتي'.tr,
                subtitle: 'في صفحة الأدوات المتقدمة'.tr,
                onTap: () => openPage(context, const AdvancedPage())),
          ]),
        ],
      );
}

class SecurityPage extends StatelessWidget {
  const SecurityPage({super.key});

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'الأمان',
        builder: (context) => [
          Note('لا توجد حسابات ولا كلمات مرور في التطبيق، وحماية ملفاتك هي قفل الهاتف نفسه'
              .tr),
          Box([
            Item(Icons.screen_lock_portrait_outlined, 'إعدادات قفل الهاتف'.tr,
                onTap: () =>
                    openSystem(context, system.AppSettingsType.security)),
            Item(Icons.verified_user_outlined, 'أذونات التطبيق'.tr,
                onTap: () => openSystem(context)),
          ]),
        ],
      );
}

class DataPage extends StatelessWidget {
  const DataPage({super.key});

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'البيانات والاستخدام',
        builder: (context) => [
          Box([
            Toggle(Icons.wifi, 'السماح باستخدام الإنترنت'.tr, 'network',
                value: AppSettings.instance.network,
                subtitle:
                    'للتحقق من التحديثات وتحميل خط أو صورة من رابط'.tr),
          ]),
          Note('إزالة الخلفية الذكية قد تحمل نموذجها من خدمات جوجل بلاي أول مرة، ولا يتحكم فيها هذا المفتاح'
              .tr),
          Box([
            Item(Icons.settings_cell_outlined, 'استهلاك البيانات في الهاتف'.tr,
                onTap: () => openSystem(context)),
          ]),
        ],
      );
}
