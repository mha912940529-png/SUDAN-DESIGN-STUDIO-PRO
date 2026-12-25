import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'project_storage.dart';

// مكتبة عناصر المستخدم: صور شفافة يحفظها مرة ويستخدمها في أي تصميم

const _key = 'png_library';

Future<List<String>> elementList() async {
  final prefs = await SharedPreferences.getInstance();
  return [
    for (final p in prefs.getStringList(_key) ?? const <String>[])
      if (File(p).existsSync()) p,
  ];
}

Future<String> addElement(Uint8List bytes, [String ext = 'png']) async {
  final path = await ProjectStorage.saveFile(
      'elements', '${DateTime.now().microsecondsSinceEpoch}.$ext', bytes);
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(_key, [path, ...await elementList()]);
  return path;
}

// لا يحذف الملف نفسه لأن تصاميم سابقة قد تستخدمه
Future<void> removeElement(String path) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setStringList(
      _key, [...await elementList()]..removeWhere((p) => p == path));
}

// يرجع مسار العنصر المختار
Future<String?> pickElement(BuildContext context) => Navigator.push(context,
    MaterialPageRoute<String>(builder: (_) => const ElementLibrary()));

class ElementLibrary extends StatefulWidget {
  const ElementLibrary({super.key});

  @override
  State<ElementLibrary> createState() => _ElementLibraryState();
}

class _ElementLibraryState extends State<ElementLibrary> {
  List<String>? _items;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await elementList();
    if (mounted) setState(() => _items = items);
  }

  Future<void> _import() async {
    final picked = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['png', 'webp'],
        allowMultiple: true);
    for (final f in picked?.files ?? const <PlatformFile>[]) {
      if (f.path == null) continue;
      await addElement(
          await File(f.path!).readAsBytes(), f.extension ?? 'png');
    }
    await _load();
  }

  Future<void> _delete(String path) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إزالة العنصر من المكتبة؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('إزالة')),
        ],
      ),
    );
    if (yes != true) return;
    await removeElement(path);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: const Text('مكتبة العناصر PNG')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _import,
        icon: const Icon(Icons.add),
        label: const Text('استيراد PNG'),
      ),
      body: items == null
          ? const SizedBox()
          : items.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(30),
                    child: Text(
                        'المكتبة فارغة. استورد صور PNG شفافة، أو أضفها من استوديو الصور',
                        textAlign: TextAlign.center),
                  ),
                )
              : GridView.count(
                  crossAxisCount: 3,
                  padding: const EdgeInsets.all(10),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  children: [
                    for (final p in items)
                      InkWell(
                        onTap: () => Navigator.pop(context, p),
                        onLongPress: () => _delete(p),
                        child: ColoredBox(
                          color: const Color(0xFFE3E6EC),
                          child: Image.file(File(p), cacheWidth: 300),
                        ),
                      ),
                  ],
                ),
    );
  }
}
