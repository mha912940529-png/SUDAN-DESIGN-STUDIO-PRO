import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/painting.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'store.dart';

// ───── التخزين ─────

class Storage {
  static Future<int> sizeOf(Directory dir) async {
    if (!await dir.exists()) return 0;
    var total = 0;
    await for (final e in dir.list(recursive: true, followLinks: false)) {
      if (e is File) {
        try {
          total += await e.length();
        } on FileSystemException {
          // ملف مؤقت حُذف أثناء العد
        }
      }
    }
    return total;
  }

  static String readable(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  // حجم مجلدات المستندات: images, thumbs, fonts ...
  static Future<Map<String, int>> documents() async {
    final root = await getApplicationDocumentsDirectory();
    final out = <String, int>{};
    if (!await root.exists()) return out;
    await for (final e in root.list(followLinks: false)) {
      final name = e.path.split(Platform.pathSeparator).last;
      if (e is Directory) {
        out[name] = await sizeOf(e);
      } else if (e is File) {
        out['*'] = (out['*'] ?? 0) + await e.length();
      }
    }
    return out;
  }

  static Future<int> cacheSize() async =>
      sizeOf(await getTemporaryDirectory());

  // يمسح الملفات المؤقتة فقط، ولا يلمس المشاريع. يعيد المساحة المحررة
  static Future<int> clearCache() async {
    final dir = await getTemporaryDirectory();
    final before = await sizeOf(dir);
    if (await dir.exists()) {
      await for (final e in dir.list(followLinks: false)) {
        try {
          await e.delete(recursive: true);
        } on FileSystemException {
          // ملف مستخدم الآن
        }
      }
    }
    PaintingBinding.instance.imageCache.clear();
    return before - await sizeOf(dir);
  }

  // حذف كل ما حفظه التطبيق في الهاتف
  static Future<void> wipe() async {
    final root = await getApplicationDocumentsDirectory();
    if (await root.exists()) {
      await for (final e in root.list(followLinks: false)) {
        final name = e.path.split(Platform.pathSeparator).last;
        if (const ['images', 'thumbs', 'fonts', 'cutouts', 'attachments']
            .contains(name)) {
          await e.delete(recursive: true);
        }
      }
    }
    await (await SharedPreferences.getInstance()).clear();
    await clearCache();
    await AppSettings.instance.load();
  }
}

// ───── النسخة الاحتياطية ─────

class Backup {
  static const _marker = 'backup.json';

  static Future<Uint8List> create() async {
    final prefs = await SharedPreferences.getInstance();
    final data = <String, Object?>{
      for (final k in prefs.getKeys()) k: prefs.get(k),
    };
    final root = await getApplicationDocumentsDirectory();
    final archive = Archive();
    final meta = utf8.encode(jsonEncode({
      'app': 'sudan_design_studio',
      'root': root.path,
      'prefs': data,
    }));
    archive.addFile(ArchiveFile(_marker, meta.length, meta));
    if (await root.exists()) {
      await for (final e in root.list(recursive: true, followLinks: false)) {
        if (e is! File) continue;
        final name = e.path.substring(root.path.length + 1);
        if (name.startsWith('flutter_assets')) continue;
        final bytes = await e.readAsBytes();
        archive.addFile(ArchiveFile('files/$name', bytes.length, bytes));
      }
    }
    final Object? zip = ZipEncoder().encode(archive);
    return Uint8List.fromList((zip as List).cast<int>());
  }

  // يعيد عدد الملفات المستعادة. يرفض أي ملف ليس نسخة من هذا التطبيق
  static Future<int> restore(Uint8List bytes) async {
    final archive = ZipDecoder().decodeBytes(bytes);
    final meta = archive.files.where((f) => f.name == _marker);
    if (meta.isEmpty) throw const FormatException('not a backup');
    final json = jsonDecode(
        utf8.decode((meta.first.content as List).cast<int>())) as Map;
    if (json['app'] != 'sudan_design_studio') {
      throw const FormatException('not a backup');
    }
    final root = await getApplicationDocumentsDirectory();
    final oldRoot = json['root'] as String;
    var files = 0;
    for (final f in archive.files) {
      if (!f.isFile || !f.name.startsWith('files/')) continue;
      final name = f.name.substring(6);
      // لا نسمح بالكتابة خارج مجلد التطبيق
      if (name.split('/').contains('..') || name.startsWith('/')) continue;
      final out = File('${root.path}/$name');
      await out.parent.create(recursive: true);
      await out.writeAsBytes((f.content as List).cast<int>());
      files++;
    }
    final prefs = await SharedPreferences.getInstance();
    final values = json['prefs'] as Map;
    for (final e in values.entries) {
      final key = e.key as String;
      final v = e.value;
      if (v is String) {
        // مسارات الصور تشير إلى مجلد التطبيق الحالي
        await prefs.setString(key, v.replaceAll(oldRoot, root.path));
      } else if (v is bool) {
        await prefs.setBool(key, v);
      } else if (v is int) {
        await prefs.setInt(key, v);
      } else if (v is double) {
        await prefs.setDouble(key, v);
      } else if (v is List) {
        await prefs.setStringList(key,
            [for (final x in v) '$x'.replaceAll(oldRoot, root.path)]);
      }
    }
    await AppSettings.instance.load();
    return files;
  }
}

// ───── التحديثات ─────

class Updates {
  static const api = 'https://api.github.com/repos/'
      'mha912940529-png/SUDAN-DESIGN-STUDIO-PRO/releases/tags/latest-apk';

  // أعلى رقم بناء منشور، ورابط تنزيله
  static (int, String)? newest(String body) {
    final data = jsonDecode(body);
    if (data is! Map) return null;
    (int, String)? best;
    for (final a in (data['assets'] as List? ?? const [])) {
      final m = RegExp(r'^SudanDesignStudio-v(\d+)\.apk$')
          .firstMatch('${(a as Map)['name']}');
      if (m == null) continue;
      final number = int.parse(m.group(1)!);
      if (best == null || number > best.$1) {
        best = (number, '${a['browser_download_url']}');
      }
    }
    return best;
  }

  static Future<(int, String)> check() async {
    if (!AppSettings.instance.network) {
      throw const SocketException('network is turned off');
    }
    final res = await http.get(Uri.parse(api), headers: {
      'Accept': 'application/vnd.github+json'
    }).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) throw HttpException('${res.statusCode}');
    final found = newest(utf8.decode(res.bodyBytes));
    if (found == null) throw const HttpException('no release');
    return found;
  }
}

// ───── الشكاوى والاقتراحات ─────

class Ticket {
  Ticket({
    required this.number,
    required this.type,
    required this.title,
    required this.body,
    required this.created,
    this.image = '',
    this.file = '',
    this.rating = 0,
    this.shared = false,
  });

  final String number, type, title, body, image, file;
  final DateTime created;
  final int rating;
  bool shared;

  static const _key = 'app_tickets';

  static String newNumber([DateTime? now, Random? random]) {
    final t = now ?? DateTime.now();
    String two(int v) => '$v'.padLeft(2, '0');
    final r = (random ?? Random()).nextInt(10000).toString().padLeft(4, '0');
    return 'SDS-${t.year}${two(t.month)}${two(t.day)}-$r';
  }

  Map<String, Object> toJson() => {
        'number': number,
        'type': type,
        'title': title,
        'body': body,
        'created': created.toIso8601String(),
        'image': image,
        'file': file,
        'rating': rating,
        'shared': shared,
      };

  static Ticket fromJson(Map<String, dynamic> j) => Ticket(
        number: j['number'] as String,
        type: j['type'] as String,
        title: j['title'] as String,
        body: j['body'] as String,
        created: DateTime.parse(j['created'] as String),
        image: j['image'] as String? ?? '',
        file: j['file'] as String? ?? '',
        rating: j['rating'] as int? ?? 0,
        shared: j['shared'] as bool? ?? false,
      );

  static Future<List<Ticket>> all() async {
    final prefs = await SharedPreferences.getInstance();
    return [
      for (final text in prefs.getStringList(_key) ?? const <String>[])
        Ticket.fromJson(jsonDecode(text) as Map<String, dynamic>),
    ];
  }

  static Future<void> _write(List<Ticket> list) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        _key, [for (final t in list) jsonEncode(t.toJson())]);
  }

  Future<void> save() async {
    final list = await all();
    final i = list.indexWhere((t) => t.number == number);
    if (i < 0) {
      list.insert(0, this);
    } else {
      list[i] = this;
    }
    await _write(list);
  }

  Future<void> delete() async {
    final list = await all()
      ..removeWhere((t) => t.number == number);
    await _write(list);
  }
}
