import 'package:flutter/material.dart';

import '../background_manager.dart';
import '../font_manager.dart';
import 'store.dart';
import 'strings.dart';
import 'theme.dart';
import 'widgets.dart';

String timeText(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

class AppearancePage extends StatelessWidget {
  const AppearancePage({super.key, this.onBanner});
  // تغيير صورة الإعلان في الرئيسية
  final Future<void> Function()? onBanner;

  Future<void> _time(BuildContext context, String field, int current) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current ~/ 60, minute: current % 60),
    );
    if (picked != null) {
      await AppSettings.instance.set(field, picked.hour * 60 + picked.minute);
    }
  }

  Future<void> _background(BuildContext context, String kind) async {
    final s = AppSettings.instance;
    if (kind == 'image') {
      try {
        final path = await BackgroundManager.fromGallery();
        if (path == null) return;
        await s.set('backgroundImage', path);
      } catch (e) {
        if (context.mounted) say(context, 'تعذر فتح الصورة'.tr);
        return;
      }
    }
    await s.set('background', kind);
  }

  Widget _slider(BuildContext context, IconData icon, String title,
          String field, double value, double min, double max) =>
      Column(
        children: [
          ListTile(
            leading: Icon(icon),
            title: Text(title),
            trailing: Text('${(value * 100).round()}%'),
          ),
          Slider(
            key: ValueKey(field),
            value: value,
            min: min,
            max: max,
            divisions: ((max - min) * 20).round(),
            label: '${(value * 100).round()}%',
            onChanged: (v) => AppSettings.instance
                .set(field, double.parse(v.toStringAsFixed(2))),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'المظهر والتخصيص',
        builder: (context) {
          final s = AppSettings.instance;
          final forced = s.background == 'white' || s.background == 'black';
          final adjustable = const ['dots', 'lines', 'grid', 'waves', 'image']
              .contains(s.background);
          return [
            Note('كل تغيير هنا يُطبق فوراً على التطبيق ويُحفظ تلقائياً'.tr),
            Heading('الوضع'.tr),
            Box([
              const SizedBox(height: 12),
              Choices(
                options: {
                  'light': 'فاتح'.tr,
                  'dark': 'داكن'.tr,
                  'system': 'حسب الجهاز'.tr,
                  'time': 'حسب الوقت'.tr,
                },
                selected: s.themeMode,
                onSelected: (v) => s.set('themeMode', v),
              ),
              if (s.themeMode == 'time') ...[
                Item(Icons.nightlight_outlined, 'يبدأ الوضع الداكن'.tr,
                    subtitle: timeText(s.darkFrom),
                    onTap: () => _time(context, 'darkFrom', s.darkFrom)),
                Item(Icons.wb_sunny_outlined, 'ينتهي الوضع الداكن'.tr,
                    subtitle: timeText(s.darkTo),
                    onTap: () => _time(context, 'darkTo', s.darkTo)),
              ],
            ]),
            if (forced)
              Note('الخلفية البيضاء أو السوداء تحدد الوضع تلقائياً حتى تبقى الكتابة واضحة'
                  .tr),
            Heading('خلفية التطبيق'.tr),
            Box([
              const SizedBox(height: 12),
              Choices(
                options: {
                  'default': 'الافتراضية'.tr,
                  'white': 'بيضاء'.tr,
                  'gray': 'رمادية'.tr,
                  'black': 'سوداء'.tr,
                  'dots': 'نقاط'.tr,
                  'lines': 'خطوط مائلة'.tr,
                  'grid': 'مربعات'.tr,
                  'waves': 'أمواج'.tr,
                  'image': 'صورة من المعرض'.tr,
                },
                selected: s.background,
                onSelected: (v) => _background(context, v),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    height: 90,
                    width: double.infinity,
                    child: AppBackground(
                      child: Center(child: Text('معاينة الخلفية'.tr)),
                    ),
                  ),
                ),
              ),
              if (adjustable)
                _slider(context, Icons.opacity, 'شفافية الخلفية'.tr,
                    'backgroundOpacity', s.backgroundOpacity, 0.05, 0.6),
            ]),
            Heading('الخط والأيقونات'.tr),
            Box([
              _slider(context, Icons.format_size, 'حجم الخط'.tr, 'textScale',
                  s.textScale, 0.85, 1.25),
              Item(Icons.font_download_outlined, 'نوع الخط'.tr,
                  subtitle: s.font,
                  onTap: () => openPage(context, const FontChoicePage())),
              _slider(context, Icons.interests_outlined, 'حجم الأيقونات'.tr,
                  'iconScale', s.iconScale, 0.85, 1.3),
            ]),
            Heading('كثافة الواجهة والمسافات'.tr),
            Box([
              const SizedBox(height: 12),
              Choices(
                options: {
                  'compact': 'مضغوطة'.tr,
                  'comfortable': 'مريحة'.tr,
                  'wide': 'واسعة'.tr,
                },
                selected: s.density,
                onSelected: (v) => s.set('density', v),
              ),
            ]),
            if (onBanner != null)
              Box([
                Item(Icons.image_outlined, 'صورة الإعلان في الرئيسية'.tr,
                    onTap: onBanner),
              ]),
            OutlinedButton.icon(
              onPressed: () async {
                if (await confirm(
                    context,
                    'استعادة المظهر الافتراضي'.tr,
                    'ترجع الألوان والخلفية والخط والأحجام كما كانت'.tr,
                    'استعادة'.tr)) {
                  await s.resetAppearance();
                  if (context.mounted) {
                    say(context, 'تمت استعادة المظهر الافتراضي'.tr);
                  }
                }
              },
              icon: const Icon(Icons.restart_alt),
              label: Text('استعادة المظهر الافتراضي'.tr),
            ),
          ];
        },
      );
}

class FontChoicePage extends StatelessWidget {
  const FontChoicePage({super.key});

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'نوع الخط',
        builder: (context) {
          final s = AppSettings.instance;
          return [
            Box([
              Item(Icons.add, 'إضافة خط من الهاتف أو من رابط'.tr,
                  onTap: () => openPage(context, const FontsScreen())),
            ]),
            for (final f in FontManager.all)
              Card(
                child: ListTile(
                  title: Text('استوديو التصميم Abc 123',
                      style: FontManager.style(
                          f, const TextStyle(fontSize: 18))),
                  subtitle: Text(f),
                  trailing: s.font == f ? const Icon(Icons.check) : null,
                  onTap: () => s.set('font', f),
                ),
              ),
          ];
        },
      );
}
