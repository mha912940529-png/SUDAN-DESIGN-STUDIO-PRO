import 'dart:io';
import 'dart:ui' show FontVariation;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'settings/store.dart';

class FontManager {
  static const builtIn = [
    'Aref Ruqaa',
    'Amiri', 'Noto Naskh Arabic', 'Scheherazade New', 'Lateef',
    'Harmattan', 'Markazi Text', 'Mirza',
    'Cairo', 'Tajawal', 'Almarai', 'IBM Plex Sans Arabic', 'Readex Pro',
    'Vazirmatn', 'Mada', 'Changa', 'El Messiri', 'Alexandria',
    'Reem Kufi', 'Noto Kufi Arabic', 'Kufam', 'Qahiri',
    'Lalezar', 'Rakkas', 'Jomhuria', 'Katibeh', 'Lemonada', 'Marhey',
    'Blaka', 'Gulzar', 'Noto Nastaliq Urdu',
    'Aref Ruqaa Ink', 'Zain', 'Noto Sans Arabic', 'Rubik', 'Beiruti',
    'Fustat', 'Alkalami', 'Baloo Bhaijaan 2',
  ];
  static final custom = <String>[];

  static List<String> get all => [...builtIn, ...custom];

  static Future<Directory> _dir() async {
    final root = await getApplicationDocumentsDirectory();
    return Directory('${root.path}/fonts').create(recursive: true);
  }

  static Future<void> init() async {
    final dir = await _dir();
    for (final file in dir.listSync().whereType<File>()) {
      final name = file.uri.pathSegments.last.replaceAll('.ttf', '');
      await _load(Uri.decodeComponent(name), await file.readAsBytes());
    }
  }

  static Future<void> _load(String name, Uint8List bytes) async {
    final loader = FontLoader(name)
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
    if (!custom.contains(name)) custom.add(name);
  }

  static Future<void> _install(String name, Uint8List bytes) async {
    final valid = bytes.length > 4 &&
        ((bytes[0] == 0 && bytes[1] == 1) ||
            String.fromCharCodes(bytes.sublist(0, 4)) == 'OTTO' ||
            String.fromCharCodes(bytes.sublist(0, 4)) == 'true');
    if (!valid) throw Exception('الملف ليس خطاً صالحاً');
    final clean =
        name.replaceAll(RegExp(r'\.(ttf|otf)$', caseSensitive: false), '');
    final dir = await _dir();
    await File('${dir.path}/$clean.ttf').writeAsBytes(bytes);
    await _load(clean, bytes);
  }

  static Future<void> fromUrl(String url) async {
    if (!AppSettings.instance.network) {
      throw Exception('الإنترنت معطل من إعدادات البيانات');
    }
    final uri = Uri.parse(url.trim());
    final res = await http.get(uri).timeout(const Duration(seconds: 30));
    if (res.statusCode != 200) throw Exception('فشل التحميل ${res.statusCode}');
    final name = uri.pathSegments.isEmpty ? 'font' : uri.pathSegments.last;
    await _install(name, res.bodyBytes);
  }

  static Future<void> fromDevice() async {
    final result = await FilePicker.platform.pickFiles(withData: true);
    final file = result?.files.single;
    if (file?.bytes == null) return;
    await _install(file!.name, file.bytes!);
  }

  static TextStyle style(String family, TextStyle base) {
    final weight = ((base.fontWeight ?? FontWeight.w400).index + 1) * 100;
    return base.copyWith(
      fontFamily: family,
      fontVariations: [FontVariation('wght', weight.toDouble())],
    );
  }
}

class FontsScreen extends StatefulWidget {
  const FontsScreen({super.key});

  @override
  State<FontsScreen> createState() => _FontsScreenState();
}

class _FontsScreenState extends State<FontsScreen> {
  final _url = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() task) async {
    setState(() => _busy = true);
    try {
      await task();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('الخطوط (${FontManager.all.length})')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _url,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(labelText: 'رابط ملف ttf'),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _busy
                ? null
                : () => _run(() => FontManager.fromUrl(_url.text)),
            child: const Text('تحميل من الرابط'),
          ),
          OutlinedButton(
            onPressed: _busy ? null : () => _run(FontManager.fromDevice),
            child: const Text('استيراد من الهاتف'),
          ),
          if (_busy) const LinearProgressIndicator(),
          for (final f in FontManager.all)
            ListTile(
              title: Text(
                'صحيفة السودان اليوم',
                style: FontManager.style(f, const TextStyle(fontSize: 22)),
              ),
              subtitle: Text(f),
            ),
        ],
      ),
    );
  }
}
