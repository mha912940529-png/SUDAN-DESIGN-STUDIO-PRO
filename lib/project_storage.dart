import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'editor_engine.dart';

class ProjectStorage {
  static const _prefix = 'project_';

  static Future<String> saveFile(String folder, String name, Uint8List bytes) async {
    final root = await getApplicationDocumentsDirectory();
    final dir = await Directory('${root.path}/$folder').create(recursive: true);
    final file = File('${dir.path}/$name');
    await file.writeAsBytes(bytes);
    return file.path;
  }

  static Future<void> save(Project p, Uint8List thumb) async {
    final old = p.thumb;
    p.updated = DateTime.now();
    p.thumb = await saveFile(
      'thumbs',
      '${p.id}_${p.updated.millisecondsSinceEpoch}.png',
      thumb,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefix${p.id}', jsonEncode(p.toJson()));
    if (old != null && old != p.thumb && await File(old).exists()) {
      await File(old).delete();
    }
  }

  // حفظ البيانات وحدها دون صورة مصغرة: للحفظ التلقائي أثناء العمل
  static Future<void> saveData(Project p) async {
    p.updated = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefix${p.id}', jsonEncode(p.toJson()));
  }

  static Future<void> rename(Project p, String name) async {
    final prefs = await SharedPreferences.getInstance();
    final data = p.toJson()..['name'] = name;
    await prefs.setString('$_prefix${p.id}', jsonEncode(data));
  }

  // نسخة مستقلة: معرف جديد وصورة مصغرة خاصة بها
  static Future<void> duplicate(Project p) async {
    final now = DateTime.now();
    final id = '${now.microsecondsSinceEpoch}';
    String? thumb;
    if (p.thumb != null && await File(p.thumb!).exists()) {
      thumb = await saveFile('thumbs', '${id}_copy.png',
          await File(p.thumb!).readAsBytes());
    }
    final data = p.toJson()
      ..['id'] = id
      ..['name'] = '${p.name} (نسخة)'
      ..['thumb'] = thumb
      ..['updated'] = now.toIso8601String();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefix$id', jsonEncode(data));
  }

  static Future<List<Project>> all() async {
    final prefs = await SharedPreferences.getInstance();
    final list = [
      for (final k in prefs.getKeys())
        if (k.startsWith(_prefix))
          Project.fromJson(jsonDecode(prefs.getString(k)!) as Map<String, dynamic>),
    ];
    list.sort((a, b) => b.updated.compareTo(a.updated));
    return list;
  }

  static Future<void> delete(Project p) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefix${p.id}');
  }
}

Future<bool> confirmDelete(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف «$name»؟'),
        content: const Text('لا يمكن استرجاع المشروع بعد حذفه'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف')),
        ],
      ),
    ) ==
    true;

// قائمة المشروع: إعادة تسمية ونسخ وحذف بعد تأكيد
class ProjectMenu extends StatelessWidget {
  const ProjectMenu(this.project, {super.key, required this.onChanged});
  final Project project;
  final Future<void> Function() onChanged;

  Future<void> _run(BuildContext context, String action) async {
    if (action == 'copy') {
      await ProjectStorage.duplicate(project);
    } else if (action == 'delete') {
      if (!await confirmDelete(context, project.name)) return;
      await ProjectStorage.delete(project);
    } else {
      var name = project.name;
      final next = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('الاسم الجديد'),
          content: TextFormField(
              initialValue: name,
              autofocus: true,
              onChanged: (v) => name = v),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, name.trim()),
                child: const Text('موافق')),
          ],
        ),
      );
      if (next == null || next.isEmpty) return;
      await ProjectStorage.rename(project, next);
    }
    await onChanged();
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        tooltip: 'خيارات المشروع',
        onSelected: (v) => _run(context, v),
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'rename', child: Text('إعادة تسمية')),
          PopupMenuItem(value: 'copy', child: Text('عمل نسخة')),
          PopupMenuItem(value: 'delete', child: Text('حذف')),
        ],
      );
}

class ProjectsScreen extends StatefulWidget {
  const ProjectsScreen({super.key});

  @override
  State<ProjectsScreen> createState() => _ProjectsScreenState();
}

class _ProjectsScreenState extends State<ProjectsScreen> {
  late Future<List<Project>> _future = ProjectStorage.all();

  void _reload() => setState(() {
        _future = ProjectStorage.all();
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مشاريعي')),
      body: FutureBuilder<List<Project>>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.data!.isEmpty) {
            return const Center(child: Text('لا توجد مشاريع بعد'));
          }
          return ListView(
            children: [
              for (final p in snap.data!)
                ListTile(
                  leading: SizedBox(
                    width: 56,
                    child: p.thumb == null
                        ? const Icon(Icons.image)
                        : Image.file(
                            File(p.thumb!),
                            errorBuilder: (_, __, ___) => const Icon(Icons.image),
                          ),
                  ),
                  title: Text(p.name),
                  subtitle: Text(p.updated.toString().substring(0, 16)),
                  trailing: ProjectMenu(p, onChanged: () async {
                    if (mounted) _reload();
                  }),
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => EditorScreen(project: p),
                      ),
                    );
                    if (mounted) _reload();
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}
