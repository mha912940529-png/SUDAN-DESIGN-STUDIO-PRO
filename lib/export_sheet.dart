import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'press/output.dart';

// خيارات تصدير الصحيفة

class ExportOptions {
  const ExportOptions({
    required this.format,
    required this.pages,
    required this.dpi,
    required this.quality,
    required this.clear,
    required this.action,
    this.sampling = '4:4:4',
    this.spreads = false,
    this.icc,
    this.title = '',
    this.author = '',
  });
  final String format; // pdf أو png أو jpg أو webp أو tiff
  final List<int> pages; // تبدأ من الصفر
  final int dpi, quality;
  final bool clear; // دون لون الخلفية
  final String action; // save أو share أو preview
  final String sampling; // اختزال ألوان JPEG
  final bool spreads; // صفحتان متقابلتان في ملف واحد
  final Uint8List? icc;
  final String title, author;
}

// أكبر ضلع يلتقط، حتى لا تنفد ذاكرة الهاتف
const exportLimit = 6000;

// ملف ICC صالح لصور RGB
bool isRgbProfile(Uint8List bytes) =>
    bytes.length > 128 &&
    String.fromCharCodes(bytes, 36, 40) == 'acsp' &&
    String.fromCharCodes(bytes, 16, 20) == 'RGB ';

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
        BuildContext context, int count, int current,
        {double? width,
        double? height,
        String title = '',
        Future<int> Function(ExportOptions)? estimate}) =>
    showModalBottomSheet<ExportOptions>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => _ExportSheet(
          count: count,
          current: current,
          width: width,
          height: height,
          title: title,
          estimate: estimate),
    );

class _ExportSheet extends StatefulWidget {
  const _ExportSheet(
      {required this.count,
      required this.current,
      required this.width,
      required this.height,
      required this.title,
      required this.estimate});
  final int count, current;
  final double? width, height; // مقاس الصفحة بالنقاط
  final String title;
  final Future<int> Function(ExportOptions)? estimate;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  String _format = 'pdf';
  String _which = 'all';
  int _dpi = 220;
  int _quality = 92;
  String _sampling = '4:4:4';
  bool _clear = false;
  bool _spreads = false;
  Uint8List? _icc;
  String? _iccName;
  String? _error;
  String? _size;
  bool _busy = false;
  final _range = TextEditingController();
  late final _title = TextEditingController(text: widget.title);
  final _author = TextEditingController();

  bool get _lossy =>
      _format == 'jpg' || _format == 'webp' || _format == 'pdf';
  bool get _profiles =>
      _format == 'jpg' || _format == 'png' || _format == 'tiff';

  @override
  void dispose() {
    _range.dispose();
    _title.dispose();
    _author.dispose();
    super.dispose();
  }

  ExportOptions? _options(String action) {
    final pages = switch (_which) {
      'current' => [widget.current],
      'all' => [for (var i = 0; i < widget.count; i++) i],
      _ => parsePages(_range.text, widget.count),
    };
    if (pages == null) {
      setState(() => _error = 'اكتب أرقاماً بين 1 و${widget.count} مثل: 1-3,5');
      return null;
    }
    final meta = _format != 'webp';
    return ExportOptions(
        format: _format,
        pages: pages,
        dpi: _dpi,
        quality: _quality,
        clear: const ['png', 'webp', 'tiff'].contains(_format) && _clear,
        action: action,
        sampling: _sampling,
        spreads: _spreads,
        icc: _profiles ? _icc : null,
        title: meta ? _title.text.trim() : '',
        author: meta ? _author.text.trim() : '');
  }

  void _finish(String action) {
    final o = _options(action);
    if (o != null) Navigator.pop(context, o);
  }

  Future<void> _measure() async {
    final o = _options('size');
    if (o == null) return;
    setState(() {
      _busy = true;
      _size = null;
    });
    try {
      final bytes = await widget.estimate!(o);
      if (mounted) setState(() => _size = sizeText(bytes));
    } catch (e) {
      if (mounted) setState(() => _error = 'تعذر حساب الحجم: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickProfile() async {
    final result = await FilePicker.platform.pickFiles(withData: true);
    final file = result?.files.firstOrNull;
    if (file?.bytes == null || !mounted) return;
    setState(() {
      if (isRgbProfile(file!.bytes!)) {
        _icc = file.bytes;
        _iccName = file.name;
        _error = null;
      } else {
        _error = 'الملف ليس ملف ICC لألوان RGB';
      }
    });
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
                    visualDensity: VisualDensity.compact,
                    label: Text(e.value),
                    selected: value == e.key,
                    onSelected: (_) => setState(() {
                      pick(e.key);
                      _error = null;
                      _size = null;
                    }),
                  ),
              ],
            ),
          ],
        ),
      );

  // الأبعاد الفعلية بعد الدقة المختارة
  String? get _pixels {
    final w = widget.width, h = widget.height;
    if (w == null || h == null) return null;
    final ratio = min(_dpi / 72, exportLimit / max(w, h));
    final real = (ratio * 72).round();
    return '${(w * ratio).round()} × ${(h * ratio).round()} بكسل'
        '${real < _dpi ? ' (أقصى ما يتحمله الهاتف: $real DPI)' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    final pixels = _pixels;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              key: const ValueKey('export-options'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _choices(
                      'الصيغة',
                      const {
                        'pdf': 'PDF',
                        'png': 'PNG',
                        'jpg': 'JPG',
                        'webp': 'WEBP',
                        'tiff': 'TIFF',
                      },
                      _format,
                      (v) => _format = v),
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
                      'الدقة DPI',
                      const {
                        72: '72',
                        96: '96',
                        150: '150',
                        220: '220',
                        300: 'طباعة 300',
                        400: '400',
                        600: '600',
                      },
                      _dpi,
                      (v) => _dpi = v),
                  if (pixels != null)
                    Text(pixels, style: const TextStyle(fontSize: 12)),
                  if (_lossy) ...[
                    Text('جودة الصورة: $_quality'),
                    Slider(
                        key: const ValueKey('export-quality'),
                        min: 10,
                        max: 100,
                        divisions: 90,
                        value: _quality.toDouble(),
                        onChanged: (v) => setState(() {
                              _quality = v.round();
                              _size = null;
                            })),
                  ],
                  if (_format == 'jpg' || _format == 'pdf' && _quality < 92)
                    _choices(
                        'اختزال عينات الألوان',
                        const {
                          '4:4:4': '4:4:4 أفضل',
                          '4:2:2': '4:2:2',
                          '4:2:0': '4:2:0 أصغر',
                          '4:1:1': '4:1:1',
                        },
                        _sampling,
                        (v) => _sampling = v),
                  if (const ['png', 'webp', 'tiff'].contains(_format))
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('خلفية شفافة'),
                      value: _clear,
                      onChanged: (v) => setState(() => _clear = v),
                    ),
                  if (widget.count > 1)
                    SwitchListTile(
                      key: const ValueKey('export-spreads'),
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      title: const Text('صفحات متقابلة (كل صفحتين معاً)'),
                      value: _spreads,
                      onChanged: (v) => setState(() {
                        _spreads = v;
                        _size = null;
                      }),
                    ),
                  if (_profiles)
                    Row(children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _pickProfile,
                          icon: const Icon(Icons.color_lens),
                          label: Text('ملف ICC: ${_iccName ?? 'لا شيء'}',
                              overflow: TextOverflow.ellipsis),
                        ),
                      ),
                      if (_icc != null)
                        IconButton(
                            tooltip: 'إزالة ملف ICC',
                            onPressed: () => setState(() {
                                  _icc = null;
                                  _iccName = null;
                                }),
                            icon: const Icon(Icons.close)),
                    ]),
                  if (_format != 'webp') ...[
                    TextField(
                      key: const ValueKey('export-title'),
                      controller: _title,
                      decoration:
                          const InputDecoration(labelText: 'العنوان (اختياري)'),
                    ),
                    TextField(
                      key: const ValueKey('export-author'),
                      controller: _author,
                      decoration:
                          const InputDecoration(labelText: 'المؤلف (اختياري)'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (widget.estimate != null)
            TextButton.icon(
              key: const ValueKey('export-size'),
              onPressed: _busy ? null : _measure,
              icon: const Icon(Icons.data_usage),
              label: Text(_busy
                  ? 'جاري الحساب…'
                  : _size == null
                      ? 'احسب حجم الملف'
                      : 'حجم الملف: $_size'),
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
    );
  }
}
