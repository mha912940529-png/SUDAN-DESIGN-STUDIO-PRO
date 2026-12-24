import 'package:flutter/material.dart';

// خيارات تصدير الصحيفة

class ExportOptions {
  const ExportOptions({
    required this.format,
    required this.pages,
    required this.dpi,
    required this.quality,
    required this.clear,
    required this.action,
  });
  final String format; // pdf أو png أو jpg
  final List<int> pages; // تبدأ من الصفر
  final int dpi, quality;
  final bool clear; // PNG دون لون الخلفية
  final String action; // save أو share أو preview
}

// يفهم «1-3,5» بالأرقام العربية أو اللاتينية، ويرجع null إن كان النص غير صالح
List<int>? parsePages(String text, int count) {
  const arabic = '٠١٢٣٤٥٦٧٨٩';
  var clean = text.replaceAll('،', ',').replaceAll(' ', '');
  for (var i = 0; i < 10; i++) {
    clean = clean.replaceAll(arabic[i], '$i');
  }
  final pages = <int>{};
  for (final part in clean.split(',')) {
    if (part.isEmpty) continue;
    final match = RegExp(r'^(\d+)(?:-(\d+))?$').firstMatch(part);
    if (match == null) return null;
    final from = int.parse(match[1]!);
    final to = int.parse(match[2] ?? match[1]!);
    if (from < 1 || to > count || from > to) return null;
    for (var p = from; p <= to; p++) {
      pages.add(p - 1);
    }
  }
  return pages.isEmpty ? null : (pages.toList()..sort());
}

Future<ExportOptions?> showExportSheet(
        BuildContext context, int count, int current) =>
    showModalBottomSheet<ExportOptions>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ExportSheet(count: count, current: current),
    );

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({required this.count, required this.current});
  final int count, current;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  String _format = 'pdf';
  String _which = 'all';
  int _dpi = 220;
  int _quality = 92;
  bool _clear = false;
  String? _error;
  final _range = TextEditingController();

  @override
  void dispose() {
    _range.dispose();
    super.dispose();
  }

  void _finish(String action) {
    final pages = switch (_which) {
      'current' => [widget.current],
      'all' => [for (var i = 0; i < widget.count; i++) i],
      _ => parsePages(_range.text, widget.count),
    };
    if (pages == null) {
      setState(() => _error = 'اكتب أرقاماً بين 1 و${widget.count} مثل: 1-3,5');
      return;
    }
    Navigator.pop(
        context,
        ExportOptions(
            format: _format,
            pages: pages,
            dpi: _dpi,
            quality: _quality,
            clear: _format == 'png' && _clear,
            action: action));
  }

  Widget _choices<T>(
          String title, Map<T, String> items, T value, ValueChanged<T> pick) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            Wrap(
              spacing: 6,
              children: [
                for (final e in items.entries)
                  ChoiceChip(
                    label: Text(e.value),
                    selected: value == e.key,
                    onSelected: (_) => setState(() {
                      pick(e.key);
                      _error = null;
                    }),
                  ),
              ],
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _choices('الصيغة', const {'pdf': 'PDF', 'png': 'PNG', 'jpg': 'JPG'},
                _format, (v) => _format = v),
            _choices(
                'الصفحات (العدد ${widget.count})',
                {
                  'current': 'الحالية (${widget.current + 1})',
                  'all': 'كل الصفحات',
                  'range': 'أرقام محددة',
                },
                _which,
                (v) => _which = v),
            if (_which == 'range')
              TextField(
                controller: _range,
                textDirection: TextDirection.ltr,
                decoration: const InputDecoration(hintText: '1-3,5'),
              ),
            _choices(
                'الدقة',
                const {110: 'شاشة', 220: 'جيدة', 300: 'طباعة 300'},
                _dpi,
                (v) => _dpi = v),
            if (_format != 'png')
              _choices(
                  'جودة الصور',
                  const {92: 'عالية', 75: 'متوسطة', 55: 'حجم صغير'},
                  _quality,
                  (v) => _quality = v),
            if (_format == 'png')
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('خلفية شفافة'),
                value: _clear,
                onChanged: (v) => setState(() => _clear = v),
              ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                      onPressed: () => _finish('save'),
                      icon: const Icon(Icons.download),
                      label: const Text('حفظ')),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                      onPressed: () => _finish('share'),
                      icon: const Icon(Icons.share),
                      label: const Text('مشاركة')),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                      onPressed: () => _finish('preview'),
                      icon: const Icon(Icons.visibility),
                      label: const Text('معاينة')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
