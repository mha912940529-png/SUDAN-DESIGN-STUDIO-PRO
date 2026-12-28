import 'dart:convert';

import 'package:flutter/material.dart';

import '../newspaper_arrange.dart';
import '../newspaper_model.dart';

// مدير الطبقات: ترتيب بالسحب وإخفاء وقفل وتسمية وتجميع ونسخ وحذف

const _typeNames = {
  'image': 'صورة',
  'shape': 'شكل',
  'frame': 'إطار',
  'draw': 'رسم',
  'backdrop': 'خلفية',
  'scene': 'صورة توضيحية',
  'quote': 'علامة اقتباس',
  'clipping': 'قصاصة صحفية',
};

String layerName(Json e) {
  if (e['name'] != null) return e['name'] as String;
  if (e['type'] == 'text') {
    final one = (e['text'] as String).replaceAll('\n', ' ').trim();
    return one.length <= 24 ? one : '${one.substring(0, 24)}…';
  }
  return _typeNames[e['type']] ?? 'شكل';
}

class LayersManager extends StatefulWidget {
  const LayersManager(
      {super.key,
      required this.doc,
      required this.edit,
      required this.select,
      required this.delete});
  final NewsDoc doc;
  final void Function(VoidCallback change) edit;
  final ValueChanged<Json> select;
  final ValueChanged<Json> delete;

  @override
  State<LayersManager> createState() => _LayersManagerState();
}

class _LayersManagerState extends State<LayersManager> {
  final _marked = <Json>{};

  List<Json> get _items => widget.doc.items.cast<Json>();
  List<Json> get _chosen => [
        for (final e in _items)
          if (_marked.contains(e)) e
      ];

  void _edit(VoidCallback change) => setState(() => widget.edit(change));

  // الأعلى في القائمة هو الأمامي في الصفحة
  void _reorder(int from, int to) => _edit(() {
        final shown = _items.reversed.toList();
        final moved = shown.removeAt(from);
        shown.insert(to > from ? to - 1 : to, moved);
        widget.doc.items.setAll(0, shown.reversed);
      });

  Future<void> _rename(Json e) async {
    final controller = TextEditingController(text: layerName(e));
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('اسم الطبقة'),
        content: TextField(
            key: const ValueKey('layer-name'),
            controller: controller,
            autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('موافق')),
        ],
      ),
    );
    if (name == null || !mounted) return;
    _edit(() => name.isEmpty ? e.remove('name') : e['name'] = name);
  }

  void _duplicate(Json e) => _edit(() {
        final copy = jsonDecode(jsonEncode(e)) as Json
          ..['x'] = num_(e, 'x') + 14
          ..['y'] = num_(e, 'y') + 14
          ..['locked'] = false
          ..remove('group')
          ..remove('masthead')
          ..remove('chain')
          ..remove('chainIndex')
          ..remove('chainSep');
        widget.doc.items.insert(widget.doc.items.indexOf(e) + 1, copy);
      });

  Widget _action(String key, IconData icon, String label, VoidCallback? tap) =>
      Expanded(
        child: TextButton(
          key: ValueKey('layers-$key'),
          onPressed: tap,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 20),
            Text(label, style: const TextStyle(fontSize: 10)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final shown = _items.reversed.toList();
    final chosen = _chosen;
    return Scaffold(
      appBar: AppBar(title: Text('الطبقات (${shown.length})')),
      body: shown.isEmpty
          ? const Center(child: Text('الصفحة فارغة'))
          : ReorderableListView.builder(
              buildDefaultDragHandles: false,
              itemCount: shown.length,
              onReorder: _reorder,
              itemBuilder: (context, i) {
                final e = shown[i];
                final hidden = e['hidden'] == true;
                final locked = e['locked'] == true;
                return Material(
                  key: ObjectKey(e),
                  color: Colors.transparent,
                  child: Row(children: [
                    Checkbox(
                      key: ValueKey('layer-mark-$i'),
                      value: _marked.contains(e),
                      onChanged: (v) => setState(
                          () => v! ? _marked.add(e) : _marked.remove(e)),
                    ),
                    Expanded(
                      child: InkWell(
                        key: ValueKey('layer-$i'),
                        onTap: () {
                          widget.select(e);
                          Navigator.pop(context);
                        },
                        onLongPress: () => _rename(e),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Text(
                              '${e['group'] != null ? '🔗 ' : ''}${layerName(e)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: hidden ? Colors.grey : null)),
                        ),
                      ),
                    ),
                    for (final (key, icon, tip, tap) in [
                      (
                        'eye',
                        hidden ? Icons.visibility_off : Icons.visibility,
                        hidden ? 'إظهار' : 'إخفاء',
                        () => _edit(() => e['hidden'] = !hidden)
                      ),
                      (
                        'lock',
                        locked ? Icons.lock : Icons.lock_open,
                        locked ? 'فك القفل' : 'قفل',
                        () => _edit(() => e['locked'] = !locked)
                      ),
                      ('rename', Icons.edit, 'تسمية', () => _rename(e)),
                    ])
                      IconButton(
                        key: ValueKey('layer-$key-$i'),
                        tooltip: tip,
                        visualDensity: VisualDensity.compact,
                        icon: Icon(icon, size: 20),
                        onPressed: tap,
                      ),
                    ReorderableDragStartListener(
                      index: i,
                      child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: Icon(Icons.drag_handle)),
                    ),
                  ]),
                );
              },
            ),
      bottomNavigationBar: SafeArea(
        child: Row(children: [
          _action(
              'group',
              Icons.link,
              'تجميع',
              chosen.length < 2
                  ? null
                  : () => _edit(() => groupElements(chosen))),
          _action(
              'ungroup',
              Icons.link_off,
              'فك التجميع',
              chosen.any((e) => e['group'] != null)
                  ? () => _edit(() => ungroupElements(chosen))
                  : null),
          _action(
              'spread-x',
              Icons.horizontal_distribute,
              'توزيع أفقي',
              chosen.length < 3
                  ? null
                  : () => _edit(
                      () => distributeElements(chosen, horizontal: true))),
          _action(
              'spread-y',
              Icons.vertical_distribute,
              'توزيع رأسي',
              chosen.length < 3
                  ? null
                  : () => _edit(
                      () => distributeElements(chosen, horizontal: false))),
          _action(
              'copy',
              Icons.copy,
              'نسخ',
              chosen.isEmpty
                  ? null
                  : () {
                      for (final e in chosen) {
                        _duplicate(e);
                      }
                    }),
          _action(
              'delete',
              Icons.delete,
              'حذف',
              chosen.isEmpty
                  ? null
                  : () => setState(() {
                        for (final e in chosen) {
                          widget.delete(e);
                        }
                        _marked.clear();
                      })),
        ]),
      ),
    );
  }
}
