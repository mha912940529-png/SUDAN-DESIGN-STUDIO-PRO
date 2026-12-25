import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'project_storage.dart';
import 'stock_elements.dart';

// مكتبة العناصر: الجاهزة مقسمة بالأنواع، وعناصر المستخدم التي استوردها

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
Future<String?> pickElement(BuildContext context, [String? category]) =>
    Navigator.push(
        context,
        MaterialPageRoute<String>(
            builder: (_) => ElementLibrary(category: category)));

class ElementLibrary extends StatefulWidget {
  const ElementLibrary({super.key, this.category});
  final String? category;

  @override
  State<ElementLibrary> createState() => _ElementLibraryState();
}

class _ElementLibraryState extends State<ElementLibrary> {
  static const mine = 'عناصري';
  late String _category = widget.category ?? stockElements.keys.first;
  List<String>? _items;

  Future<void> _choose(StockItem item) async {
    final path = await ProjectStorage.saveFile(
        'elements',
        'stock_${DateTime.now().microsecondsSinceEpoch}.png',
        await renderStock(item));
    if (mounted) Navigator.pop(context, path);
  }

  Widget _tile({required VoidCallback onTap, VoidCallback? onLongPress,
          required Widget child}) =>
      InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: const Color(0xFFE3E6EC),
              borderRadius: BorderRadius.circular(10)),
          child: child,
        ),
      );

  Widget _stock() => GridView.count(
        key: ValueKey(_category),
        crossAxisCount: 3,
        padding: const EdgeInsets.all(10),
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: [
          for (final item in stockElements[_category]!)
            _tile(
              onTap: () => _choose(item),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: AspectRatio(
                        aspectRatio: item.aspect,
                        child: CustomPaint(painter: _StockPainter(item)),
                      ),
                    ),
                  ),
                  Text(item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11)),
                ],
              ),
            ),
        ],
      );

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

  Widget _own() {
    final items = _items;
    if (items == null) return const SizedBox();
    if (items.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(30),
          child: Text(
              'المكتبة فارغة. استورد صور PNG شفافة، أو أضفها من استوديو الصور',
              textAlign: TextAlign.center),
        ),
      );
    }
    return GridView.count(
      crossAxisCount: 3,
      padding: const EdgeInsets.all(10),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: [
        for (final p in items)
          _tile(
            onTap: () => Navigator.pop(context, p),
            onLongPress: () => _delete(p),
            child: Image.file(File(p), cacheWidth: 300),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('مكتبة العناصر PNG')),
        floatingActionButton: _category == mine
            ? FloatingActionButton.extended(
                onPressed: _import,
                icon: const Icon(Icons.add),
                label: const Text('استيراد PNG'),
              )
            : null,
        body: Column(
          children: [
            SizedBox(
              height: 50,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (final c in [mine, ...stockElements.keys])
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: ChoiceChip(
                        label: Text(c),
                        selected: _category == c,
                        onSelected: (_) => setState(() => _category = c),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(child: _category == mine ? _own() : _stock()),
          ],
        ),
      );
}

class _StockPainter extends CustomPainter {
  _StockPainter(this.item);
  final StockItem item;

  @override
  void paint(Canvas canvas, Size size) => item.paint(canvas, size);

  @override
  bool shouldRepaint(_StockPainter old) => old.item != item;
}
