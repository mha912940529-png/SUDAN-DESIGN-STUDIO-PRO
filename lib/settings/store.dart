import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

// مخزن الإعدادات المركزي: كل إعداد يُحفظ فور تغييره
class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final instance = AppSettings._();

  static const _key = 'app_settings';
  static const _logKey = 'app_log';

  static const defaults = <String, Object>{
    'themeMode': 'system', // light dark system time
    'darkFrom': 18 * 60,
    'darkTo': 6 * 60,
    'background': 'default', // default white gray black dots lines grid waves image
    'backgroundImage': '',
    'backgroundOpacity': 0.25,
    'textScale': 1.0,
    'font': 'Cairo',
    'iconScale': 1.0,
    'density': 'comfortable', // compact comfortable wide
    'language': 'ar',
    'haptics': true,
    'sounds': true,
    'network': true,
    'intro': true,
    'introSound': true,
  };

  final Map<String, Object> _values = {...defaults};

  String get themeMode => _values['themeMode'] as String;
  int get darkFrom => _values['darkFrom'] as int;
  int get darkTo => _values['darkTo'] as int;
  String get background => _values['background'] as String;
  String get backgroundImage => _values['backgroundImage'] as String;
  double get backgroundOpacity => _values['backgroundOpacity'] as double;
  double get textScale => _values['textScale'] as double;
  String get font => _values['font'] as String;
  double get iconScale => _values['iconScale'] as double;
  String get density => _values['density'] as String;
  String get language => _values['language'] as String;
  bool get haptics => _values['haptics'] as bool;
  bool get sounds => _values['sounds'] as bool;
  bool get network => _values['network'] as bool;
  bool get intro => _values['intro'] as bool;
  bool get introSound => _values['introSound'] as bool;

  Map<String, Object> get values => Map.unmodifiable(_values);

  // هل الوقت داخل فترة الوضع الداكن؟ الفترة قد تعبر منتصف الليل
  static bool inDarkHours(int minute, int from, int to) => from <= to
      ? minute >= from && minute < to
      : minute >= from || minute < to;

  bool isDark([Brightness? system, DateTime? now]) {
    // الخلفية البيضاء أو السوداء تفرض الوضع المناسب حتى تبقى الكتابة مقروءة
    if (background == 'black') return true;
    if (background == 'white') return false;
    switch (themeMode) {
      case 'dark':
        return true;
      case 'system':
        return (system ??
                WidgetsBinding.instance.platformDispatcher.platformBrightness) ==
            Brightness.dark;
      case 'time':
        final t = now ?? DateTime.now();
        return inDarkHours(t.hour * 60 + t.minute, darkFrom, darkTo);
      default:
        return false;
    }
  }

  // يقبل فقط المفاتيح المعروفة بنفس النوع، ويعيد الأرقام إلى حدودها
  static Object? clean(String key, Object? value) {
    final base = defaults[key];
    if (base == null || value == null) return null;
    if (base is double) {
      if (value is! num) return null;
      final v = value.toDouble();
      if (key == 'textScale') return v.clamp(0.85, 1.25).toDouble();
      if (key == 'iconScale') return v.clamp(0.85, 1.3).toDouble();
      return v.clamp(0.05, 0.6).toDouble();
    }
    if (base is int) {
      return value is int ? value.clamp(0, 24 * 60 - 1).toInt() : null;
    }
    if (base is bool) return value is bool ? value : null;
    if (value is! String) return null;
    const choices = {
      'themeMode': ['light', 'dark', 'system', 'time'],
      'background': [
        'default', 'white', 'gray', 'black',
        'dots', 'lines', 'grid', 'waves', 'image',
      ],
      'density': ['compact', 'comfortable', 'wide'],
      'language': ['ar', 'en'],
    };
    final allowed = choices[key];
    return allowed == null || allowed.contains(value) ? value : null;
  }

  int _apply(Map<dynamic, dynamic> map) {
    var count = 0;
    map.forEach((key, value) {
      final v = key is String ? clean(key, value) : null;
      if (v != null) {
        _values[key as String] = v;
        count++;
      }
    });
    return count;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _values
      ..clear()
      ..addAll(defaults);
    final text = prefs.getString(_key);
    if (text != null) {
      try {
        _apply(jsonDecode(text) as Map);
      } catch (e) {
        debugPrint('Settings are damaged: $e');
      }
    }
    // مرة واحدة: من كان على الفاتح الافتراضي القديم ينتقل للتلقائي
    if (!(prefs.getBool('theme_auto_v1') ?? false)) {
      await prefs.setBool('theme_auto_v1', true);
      if (text != null && _values['themeMode'] == 'light') {
        _values['themeMode'] = 'system';
        await _persist();
      }
    }
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(_values));
  }

  Future<void> set(String key, Object value) async {
    final v = clean(key, value);
    if (v == null || _values[key] == v) return;
    _values[key] = v;
    notifyListeners();
    await _persist();
  }

  String export() => const JsonEncoder.withIndent('  ')
      .convert({'app': 'sudan_design_studio', 'settings': _values});

  // يعيد عدد الإعدادات المستوردة، ويرمي خطأ إذا كان الملف لغير التطبيق
  Future<int> import(String text) async {
    final data = jsonDecode(text);
    if (data is! Map ||
        data['app'] != 'sudan_design_studio' ||
        data['settings'] is! Map) {
      throw const FormatException('not a settings file');
    }
    final count = _apply(data['settings'] as Map);
    notifyListeners();
    await _persist();
    return count;
  }

  Future<void> resetAppearance() async {
    for (final key in [
      'themeMode', 'darkFrom', 'darkTo', 'background', 'backgroundImage',
      'backgroundOpacity', 'textScale', 'font', 'iconScale', 'density',
    ]) {
      _values[key] = defaults[key]!;
    }
    notifyListeners();
    await _persist();
  }

  Future<void> reset() async {
    _values
      ..clear()
      ..addAll(defaults);
    notifyListeners();
    await _persist();
  }

  // صوت واهتزاز اللمس حسب اختيار المستخدم
  void tap() {
    if (haptics) unawaited(HapticFeedback.lightImpact());
    if (sounds) unawaited(SystemSound.play(SystemSoundType.click));
  }

  // سجل العمليات المهمة
  Future<void> log(String text) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_logKey) ?? [];
    final time = DateTime.now().toString().substring(0, 16);
    list.insert(0, '$time — $text');
    await prefs.setStringList(_logKey, list.take(100).toList());
  }

  Future<List<String>> logs() async =>
      (await SharedPreferences.getInstance()).getStringList(_logKey) ?? [];

  Future<void> clearLog() async =>
      (await SharedPreferences.getInstance()).remove(_logKey);
}

// ألوان الأسطح في الاستوديوهات حسب الوضع الفاتح أو الداكن
class Pal {
  static bool get dark => AppSettings.instance.isDark();
  static Color get surface => Color(dark ? 0xFF1D2027 : 0xFFFFFFFF);
  static Color get page => Color(dark ? 0xFF111317 : 0xFFF1F5FD);
  static Color get homePage => Color(dark ? 0xFF111317 : 0xFFF4F1FF);
  static Color get soft => Color(dark ? 0xFF2A2F3A : 0xFFEAF0FD);
  static Color get softPurple => Color(dark ? 0xFF2D2942 : 0xFFE9E2FF);
  static Color get navy => Color(dark ? 0xFFDCE5FF : 0xFF0B2A6F);
  static Color get text => Color(dark ? 0xFFECECF4 : 0xFF1B1446);
  static Color get muted => Color(dark ? 0xFFA9ABB8 : 0x73000000);
  static Color get line => Color(dark ? 0xFF353B48 : 0xFFDDE5F6);
}
