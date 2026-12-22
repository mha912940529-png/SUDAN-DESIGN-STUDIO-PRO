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
                  trailing: IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () async {
                      await ProjectStorage.delete(p);
                      if (mounted) _reload();
                    },
                  ),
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
