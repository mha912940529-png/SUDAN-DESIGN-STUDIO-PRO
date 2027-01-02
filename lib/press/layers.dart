import 'dart:convert';

import 'package:flutter/material.dart';

import '../newspaper_arrange.dart';
import '../newspaper_model.dart';

// مدير الطبقات: ترتيب بالسحب وإخفاء وقفل وتسمية وتجميع ونسخ وحذف

const _typeNames = {
  'image': 'صورة',
  'shape': 'شكل',
  'frame': 'إطار',
  'path': 'مسار منحني',
  'collage': 'إطار صور منحني',
  'header': 'رأس صفحة',
  'draw': 'رسم',
  'backdrop': 'خلفية',
  'scene': 'صورة توضيحية',
  'quote': 'علامة اقتباس',
  'clipping': 'قصاصة صحفية',
  'emoji': 'إيموجي',
};

String layerName(Json e) {
  if (e['name'] != null) return e['name'] as String;
  if (e['type'] == 'text') {
    final one = ((e['text'] ?? e['value']) as String).replaceAll('\n', ' ').trim();
    return one.length <= 24 ? one : '${one.substring(0, 24)}…';
  }
  return _typeNames[e['type']] ?? 'شكل';
}

class LayersManager extends StatefulWidget {
  const LayersManager(
      {super.key,
      required this.items,
      required this.edit,
      required this.select,
      required this.delete,
      required this.close,
      this.selected});
  // قائمة العناصر من الخلف إلى الأمام، وتعدل في مكانها
  final List<Json> items;
  final void Function(VoidCallback change) edit;
  final ValueChanged<Json> select;
  final ValueChanged<Json> delete;
  final VoidCallback close;
  final Json? selected;

  @override
  State<LayersManager> createState() => _LayersManagerState();
}

class _LayersManagerState extends State<LayersManager> {
  final _marked = <Json>{};
  int _copies = 0;

  List<Json> get _items => widget.items;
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
        widget.items.setAll(0, shown.reversed);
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
        // لكل نسخة معرف خاص بها
        if (copy.containsKey('id')) {
          copy['id'] = DateTime.now().microsecondsSinceEpoch + _copies++;
        }
        widget.items.insert(widget.items.indexOf(e) + 1, copy);
      });

  Widget _small(String key, IconData icon, String tip, VoidCallback? tap) =>
      SizedBox(
        width: 30,
        height: 30,
        child: IconButton(
          key: ValueKey(key),
          tooltip: tip,
          padding: EdgeInsets.zero,
          icon: Icon(icon, size: 18),
          onPressed: tap,
        ),
      );

  Widget _row(Json e, int i) {
    final hidden = e['hidden'] == true;
    final locked = e['locked'] == true;
    return Material(
      key: ObjectKey(e),
      color: identical(e, widget.selected)
          ? Theme.of(context).colorScheme.primaryContainer
          : Colors.transparent,
      child: Column(children: [
        Row(children: [
          SizedBox(
            width: 30,
            height: 30,
            child: Checkbox(
              key: ValueKey('layer-mark-$i'),
              visualDensity: VisualDensity.compact,
              value: _marked.contains(e),
              onChanged: (v) =>
                  setState(() => v! ? _marked.add(e) : _marked.remove(e)),
            ),
          ),
          Expanded(
            child: InkWell(
              key: ValueKey('layer-$i'),
              onTap: () => widget.select(e),
              onLongPress: () => _rename(e),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                    '${e['group'] != null ? '🔗 ' : ''}${layerName(e)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12, color: hidden ? Colors.grey : null)),
              ),
            ),
          ),
          ReorderableDragStartListener(
            index: i,
            child: const Padding(
                padding: EdgeInsets.all(6),
                child: Icon(Icons.drag_handle, size: 18)),
          ),
        ]),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          _small(
              'layer-eye-$i',
              hidden ? Icons.visibility_off : Icons.visibility,
              hidden ? 'إظهار' : 'إخفاء',
              () => _edit(() => e['hidden'] = !hidden)),
          _small(
              'layer-lock-$i',
              locked ? Icons.lock : Icons.lock_open,
              locked ? 'فك القفل' : 'قفل',
              () => _edit(() => e['locked'] = !locked)),
          _small('layer-rename-$i', Icons.edit, 'تسمية', () => _rename(e)),
        ]),
        const Divider(height: 1),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final shown = _items.reversed.toList();
    final chosen = _chosen;
    return Material(
      elevation: 4,
      child: Column(children: [
        Row(children: [
          _small('layers-close', Icons.close, 'إغلاق', widget.close),
          Expanded(
            child: Text('الطبقات (${shown.length})',
                style: const TextStyle(
                    fontSize: 12, fontWeight: FontWeight.w800)),
          ),
        ]),
        Expanded(
          child: shown.isEmpty
              ? const Center(child: Text('الصفحة فارغة'))
              : ReorderableListView.builder(
                  buildDefaultDragHandles: false,
                  padding: EdgeInsets.zero,
                  itemCount: shown.length,
                  onReorder: _reorder,
                  itemBuilder: (context, i) => _row(shown[i], i),
                ),
        ),
        const Divider(height: 1),
        Wrap(alignment: WrapAlignment.center, children: [
          _small('layers-group', Icons.link, 'تجميع',
              chosen.length < 2 ? null : () => _edit(() => groupElements(chosen))),
          _small(
              'layers-ungroup',
              Icons.link_off,
              'فك التجميع',
              chosen.any((e) => e['group'] != null)
                  ? () => _edit(() => ungroupElements(chosen))
                  : null),
          _small(
              'layers-spread-x',
              Icons.horizontal_distribute,
              'توزيع أفقي',
              chosen.length < 3
                  ? null
                  : () => _edit(
                      () => distributeElements(chosen, horizontal: true))),
          _small(
              'layers-spread-y',
              Icons.vertical_distribute,
              'توزيع رأسي',
              chosen.length < 3
                  ? null
                  : () => _edit(
                      () => distributeElements(chosen, horizontal: false))),
          _small(
              'layers-copy',
              Icons.copy,
              'نسخ',
              chosen.isEmpty
                  ? null
                  : () {
                      for (final e in chosen) {
                        _duplicate(e);
                      }
                    }),
          _small(
              'layers-delete',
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
      ]),
    );
  }
}
