import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../font_manager.dart';
import 'general.dart';
import 'services.dart';
import 'store.dart';
import 'strings.dart';
import 'widgets.dart';

// يحفظ ملفاً في المكان الذي يختاره المستخدم
Future<bool> saveAs(String name, Uint8List bytes) async =>
    await FilePicker.platform.saveFile(fileName: name, bytes: bytes) != null;

Future<Uint8List?> pickBytes() async {
  final picked = await FilePicker.platform.pickFiles(withData: true);
  return picked?.files.first.bytes;
}

String _today() => DateTime.now().toString().substring(0, 10);

class AdvancedPage extends StatefulWidget {
  const AdvancedPage({super.key});

  @override
  State<AdvancedPage> createState() => _AdvancedPageState();
}

class _AdvancedPageState extends State<AdvancedPage> {
  bool _busy = false;

  // ينفذ عملية ويعرض نتيجتها الحقيقية
  Future<void> _run(Future<String?> Function() task, String failure) async {
    setState(() => _busy = true);
    String? message;
    try {
      message = await task();
    } on FormatException {
      message = 'الملف غير صالح لهذا التطبيق'.tr;
    } catch (e) {
      debugPrint('$e');
      message = failure;
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (message != null) say(context, message);
  }

  Future<String?> _exportSettings() async {
    final s = AppSettings.instance;
    final ok = await saveAs('sudan-settings-${_today()}.json',
        Uint8List.fromList(utf8.encode(s.export())));
    if (!ok) return null;
    await s.log('تصدير الإعدادات'.tr);
    return 'تم حفظ ملف الإعدادات'.tr;
  }

  Future<String?> _importSettings() async {
    final bytes = await pickBytes();
    if (bytes == null) return null;
    final s = AppSettings.instance;
    final count = await s.import(utf8.decode(bytes));
    await s.log('استيراد الإعدادات'.tr);
    return '${'تم استيراد الإعدادات'.tr} ($count)';
  }

  Future<String?> _backup() async {
    final ok = await saveAs(
        'sudan-backup-${_today()}.zip', await Backup.create());
    if (!ok) return null;
    await AppSettings.instance.log('نسخة احتياطية'.tr);
    return 'تم حفظ النسخة الاحتياطية'.tr;
  }

  Future<String?> _restore() async {
    final bytes = await pickBytes();
    if (bytes == null || !mounted) return null;
    if (!await confirm(context, 'استعادة نسخة احتياطية'.tr,
        'تحل بيانات النسخة محل البيانات المطابقة لها'.tr, 'استعادة'.tr)) {
      return null;
    }
    final count = await Backup.restore(bytes);
    await FontManager.init();
    await AppSettings.instance.log('استعادة نسخة احتياطية'.tr);
    return '${'تمت الاستعادة. عدد الملفات'.tr}: $count';
  }

  Future<String?> _reset() async {
    if (!await confirm(context, 'إعادة ضبط الإعدادات'.tr,
        'ترجع كل الإعدادات للوضع الأول ولا تحذف مشاريعك'.tr, 'إعادة ضبط'.tr)) {
      return null;
    }
    await AppSettings.instance.reset();
    await AppSettings.instance.log('إعادة ضبط الإعدادات'.tr);
    return 'تمت إعادة الضبط'.tr;
  }

  Future<String?> _wipe() async {
    if (!await confirm(
        context,
        'حذف كل البيانات'.tr,
        'تحذف المشاريع والصور والملف الشخصي والإعدادات، ولا يمكن التراجع'.tr,
        'حذف نهائي'.tr)) {
      return null;
    }
    await Storage.wipe();
    return 'تم حذف البيانات'.tr;
  }

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'الأدوات المتقدمة',
        builder: (context) => [
          if (_busy) const LinearProgressIndicator(),
          Heading('التخزين'.tr),
          Box([
            Item(Icons.sd_storage_outlined, 'مساحة التخزين والملفات المؤقتة'.tr,
                onTap: () => openPage(context, const StoragePage())),
            Item(Icons.android_outlined, 'حجم التطبيق'.tr,
                subtitle: 'يظهر في صفحة التطبيق بإعدادات الهاتف'.tr,
                onTap: () => openSystem(context)),
          ]),
          Heading('الإعدادات والنسخ'.tr),
          Box([
            Item(Icons.upload_file_outlined, 'تصدير الإعدادات'.tr,
                onTap: () => _run(_exportSettings, 'تعذر التصدير'.tr)),
            Item(Icons.file_download_outlined, 'استيراد الإعدادات'.tr,
                onTap: () => _run(_importSettings, 'تعذر الاستيراد'.tr)),
            Item(Icons.backup_outlined, 'إنشاء نسخة احتياطية'.tr,
                subtitle: 'المشاريع والصور والإعدادات في ملف واحد'.tr,
                onTap: () => _run(_backup, 'تعذر إنشاء النسخة'.tr)),
            Item(Icons.settings_backup_restore, 'استعادة نسخة احتياطية'.tr,
                onTap: () => _run(_restore, 'تعذرت الاستعادة'.tr)),
          ]),
          Heading('المتابعة'.tr),
          Box([
            Item(Icons.history, 'سجل العمليات'.tr,
                onTap: () => openPage(context, const LogPage())),
            Item(Icons.health_and_safety_outlined, 'تشخيص المشكلات'.tr,
                onTap: () => openPage(context, const DiagnosticsPage())),
          ]),
          Heading('إعادة الضبط'.tr),
          Box([
            Item(Icons.restart_alt, 'إعادة ضبط الإعدادات'.tr,
                onTap: () => _run(_reset, 'تعذرت إعادة الضبط'.tr)),
            Item(Icons.delete_forever_outlined, 'حذف كل البيانات'.tr,
                onTap: () => _run(_wipe, 'تعذر الحذف'.tr)),
          ]),
        ],
      );
}

class StoragePage extends StatefulWidget {
  const StoragePage({super.key});

  @override
  State<StoragePage> createState() => _StoragePageState();
}

class _StoragePageState extends State<StoragePage> {
  Map<String, int>? _files;
  int _cache = 0;
  bool _failed = false;

  static const _names = {
    'images': 'الصور المستخدمة',
    'thumbs': 'مصغرات المشاريع',
    'fonts': 'الخطوط المضافة',
    'attachments': 'مرفقات الطلبات',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final files = await Storage.documents();
      final cache = await Storage.cacheSize();
      if (mounted) {
        setState(() {
          _files = files;
          _cache = cache;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _clear() async {
    try {
      final freed = await Storage.clearCache();
      await AppSettings.instance.log('مسح الملفات المؤقتة'.tr);
      await _load();
      if (mounted) {
        say(context,
            '${'تم المسح. المساحة المحررة'.tr}: ${Storage.readable(freed)}');
      }
    } catch (e) {
      if (mounted) say(context, 'تعذر المسح'.tr);
    }
  }

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'الملفات والتخزين المؤقت',
        builder: (context) {
          final files = _files;
          if (_failed) return [Note('تعذرت قراءة التخزين'.tr)];
          if (files == null) return const [LinearProgressIndicator()];
          final total = files.values.fold(0, (a, b) => a + b);
          return [
            Box([
              Item(Icons.folder_outlined, 'ملفاتي'.tr,
                  trailing: Text(Storage.readable(total))),
              for (final e in files.entries)
                if (_names[e.key] != null)
                  Item(Icons.subdirectory_arrow_left, _names[e.key]!.tr,
                      trailing: Text(Storage.readable(e.value))),
              Item(Icons.cached, 'الملفات المؤقتة'.tr,
                  trailing: Text(Storage.readable(_cache))),
            ]),
            FilledButton.icon(
              onPressed: _clear,
              icon: const Icon(Icons.cleaning_services_outlined),
              label: Text('مسح الملفات المؤقتة'.tr),
            ),
            const SizedBox(height: 10),
            Note('المسح لا يحذف مشاريعك'.tr),
          ];
        },
      );
}

class LogPage extends StatefulWidget {
  const LogPage({super.key});

  @override
  State<LogPage> createState() => _LogPageState();
}

class _LogPageState extends State<LogPage> {
  List<String> _list = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await AppSettings.instance.logs();
    if (mounted) setState(() => _list = list);
  }

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'سجل العمليات',
        builder: (context) => [
          if (_list.isEmpty) Note('السجل فارغ'.tr),
          for (final line in _list) Card(child: ListTile(title: Text(line))),
          if (_list.isNotEmpty)
            OutlinedButton(
              onPressed: () async {
                await AppSettings.instance.clearLog();
                await _load();
              },
              child: Text('مسح السجل'.tr),
            ),
        ],
      );
}

class DiagnosticsPage extends StatefulWidget {
  const DiagnosticsPage({super.key});

  @override
  State<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends State<DiagnosticsPage> {
  List<(String, bool, String)>? _results;

  Future<(String, bool, String)> _test(
      String name, Future<String> Function() task) async {
    try {
      return (name, true, await task());
    } catch (e) {
      return (name, false, '$e');
    }
  }

  Future<void> _start() async {
    setState(() => _results = null);
    final results = [
      await _test('حفظ الإعدادات', () async {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('diagnostic', 'ok');
        if (prefs.getString('diagnostic') != 'ok') throw 'read failed';
        await prefs.remove('diagnostic');
        return 'يعمل'.tr;
      }),
      await _test('الكتابة في الملفات', () async {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/diagnostic.txt');
        await file.writeAsString('ok');
        await file.delete();
        return 'يعمل'.tr;
      }),
      await _test('الخطوط', () async => '${FontManager.all.length}'),
      await _test('النسخة', () async {
        final info = await PackageInfo.fromPlatform();
        return '${info.version} (${info.buildNumber})';
      }),
      await _test('الاتصال بخادم التحديثات', () async {
        final (number, _) = await Updates.check();
        return '${'متصل'.tr} ($number)';
      }),
      (
        'النظام',
        true,
        '${Platform.operatingSystem} ${Platform.operatingSystemVersion}'
      ),
    ];
    if (mounted) setState(() => _results = results);
  }

  String get _report => [
        for (final r in _results ?? const <(String, bool, String)>[])
          '${r.$1.tr}: ${r.$2 ? 'OK' : 'FAIL'} - ${r.$3}',
      ].join('\n');

  @override
  Widget build(BuildContext context) => SettingsPage(
        title: 'تشخيص المشكلات',
        builder: (context) => [
          FilledButton.icon(
            onPressed: _start,
            icon: const Icon(Icons.play_arrow_outlined),
            label: Text('بدء الفحص'.tr),
          ),
          const SizedBox(height: 12),
          for (final r in _results ?? const <(String, bool, String)>[])
            Card(
              child: ListTile(
                leading: Icon(r.$2
                    ? Icons.check_circle_outline
                    : Icons.error_outline),
                title: Text(r.$1.tr),
                subtitle: Text(r.$3),
              ),
            ),
          if (_results != null)
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: _report));
                if (context.mounted) say(context, 'تم نسخ التقرير'.tr);
              },
              icon: const Icon(Icons.copy_outlined),
              label: Text('نسخ التقرير'.tr),
            ),
        ],
      );
}
