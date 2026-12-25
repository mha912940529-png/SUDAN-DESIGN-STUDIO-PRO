import 'dart:convert';
import 'dart:io';

import 'newspaper_model.dart';

// ملف قالب مستقل: المستند ومعه صوره، حتى يفتح في هاتف آخر

const templateMagic = 'sudan-design-template';

String packTemplate(String name, String doc) {
  final data = jsonDecode(doc) as Json;
  final files = <String, String>{};
  for (final page in data['pages'] as List) {
    for (final e in (page as List).cast<Json>()) {
      final path = e['path'];
      if (path is String && File(path).existsSync()) {
        files[path] = base64Encode(File(path).readAsBytesSync());
      }
    }
  }
  return jsonEncode(
      {'format': templateMagic, 'name': name, 'doc': data, 'files': files});
}

// يرمي FormatException إن لم يكن الملف قالباً صالحاً
(String, String) unpackTemplate(String source, Directory folder) {
  try {
    final data = jsonDecode(source) as Json;
    if (data['format'] != templateMagic) throw const FormatException();
    final doc = data['doc'] as Json;
    final restored = <String, String>{};
    var i = 0;
    for (final f in (data['files'] as Json).entries) {
      // لا يؤخذ من الملف المستورد إلا الامتداد، لا المسار
      final ext = f.key.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
      final file = File(
          '${folder.path}/tpl_${DateTime.now().microsecondsSinceEpoch}_${i++}.$ext');
      file.writeAsBytesSync(base64Decode(f.value as String));
      restored[f.key] = file.path;
    }
    for (final page in doc['pages'] as List) {
      for (final e in (page as List).cast<Json>()) {
        final path = e['path'];
        if (path is String) e['path'] = restored[path] ?? '';
      }
    }
    final text = jsonEncode(doc);
    NewsDoc().load(text);
    return (data['name'] as String, text);
  } on FormatException {
    rethrow;
  } catch (_) {
    throw const FormatException('ملف قالب غير صالح');
  }
}
