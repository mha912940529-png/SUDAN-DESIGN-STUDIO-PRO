import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background_manager.dart';
import 'emoji_keyboard.dart';
import 'font_manager.dart';
import 'photo_studio.dart';
import 'shapes.dart';
import 'tools_data.dart';

typedef Json = Map<String, dynamic>;

const _sizes = <String, (double, double)>{
  'A4': (210, 297),
  'A3': (297, 420),
  'Tabloid': (279, 432),
  'Letter': (216, 279),
  'Legal': (216, 356),
  'A5': (148, 210),
  'A6': (105, 148),
};

const _pt = 72 / 25.4;
const _m = 24.0; // هامش الصفحة

Json _blank() => <String, dynamic>{
      'size': 'A4',
      'w': 210 * _pt,
      'h': 297 * _pt,
      'pages': <dynamic>[<dynamic>[]],
    };

double _n(Json e, String k) => (e[k] as num).toDouble();

Json _box(String type, double x, double y, double w, double h,
        [Json extra = const {}]) =>
    <String, dynamic>{
      'type': type,
      'x': x,
      'y': y,
      'w': w,
      'h': h,
      'color': 0xFF000000,
      ...extra,
    };

Json _textBox(double x, double y, double w, double h, String text,
        {double size = 14,
        String font = 'Amiri',
        bool bold = false,
        String align = 'justify',
        int color = 0xFF000000}) =>
    _box('text', x, y, w, h, {
      'text': text,
      'font': font,
      'size': size,
      'spacing': 1.5,
      'bold': bold,
      'italic': false,
      'underline': false,
      'align': align,
      'wrap': true,
      'bg': 0,
      'color': color,
    });

Json _shapeBox(
        String shape, double x, double y, double w, double h, int color,
        {bool filled = true, double thickness = 2}) =>
    _box('shape', x, y, w, h, {
      'shape': shape,
      'color': color,
      'filled': filled,
      'thickness': thickness,
    });

class NewspaperStudio extends StatefulWidget {
  const NewspaperStudio({super.key});

  @override
  State<NewspaperStudio> createState() => _NewspaperStudioState();
}

class _NewspaperStudioState extends State<NewspaperStudio> {
  static const _draft = 'paper_draft';
  static const _prefix = 'paper_doc_';

  final _canvas = GlobalKey();
  final _zoom = TransformationController();
  final _undo = <String>[];
  final _redo = <String>[];
  final _stroke = <Offset>[];
  Json _doc = _blank();
  Json? _sel;
  String _tab = 'add';
  String? _name;
  bool _drawing = false;
  bool _grid = false;
  bool _ready = false;
  int _guides = 0;
  int _page = 0;
  Size _view = Size.zero;

  double get _w => _n(_doc, 'w');
  double get _h => _n(_doc, 'h');
  double get _cw => _w - _m * 2;
  List<dynamic> get _pages => _doc['pages'] as List<dynamic>;
  List<dynamic> get _items => _pages[_page] as List<dynamic>;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _zoom.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_draft);
      if (saved != null) _doc = jsonDecode(saved) as Json;
    } catch (e) {
      debugPrint('Draft load failed: $e');
    }
    if (mounted) setState(() => _ready = true);
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_draft, jsonEncode(_doc));
  }

  void _checkpoint() {
    _undo.add(jsonEncode(_doc));
    if (_undo.length > 40) _undo.removeAt(0);
    _redo.clear();
  }

  void _change(VoidCallback fn) {
    _checkpoint();
    setState(fn);
    _persist();
  }

  void _restore(Json doc) {
    setState(() {
      _doc = doc;
      _sel = null;
      _tab = 'add';
      _page = min(_page, _pages.length - 1);
    });
    _persist();
  }

  void _travel(List<String> from, List<String> to) {
    to.add(jsonEncode(_doc));
    _restore(jsonDecode(from.removeLast()) as Json);
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  Future<String?> _ask(String title, [String initial = '', int lines = 1]) {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: lines,
          maxLines: lines == 1 ? 1 : 12,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: const Text('موافق')),
        ],
      ),
    );
  }

  // ───── الإضافة ─────

  void _insert(List<Json> elements) {
    _change(() {
      _items.addAll(elements);
      _sel = elements.last;
      _tab = 'edit';
      _drawing = false;
    });
  }

  Future<void> _addText() async {
    final text = await _ask('اكتب أو الصق النص', '', 4);
    if (text == null || text.isEmpty) return;
    _insert([_textBox(_m, _h * 0.3, _cw, min(260, _h * 0.5), text)]);
  }

  Future<void> _addTitle(String label, double size, int color) async {
    final text = await _ask(label);
    if (text == null || text.isEmpty) return;
    _insert([
      _textBox(_m, _h * 0.2, _cw, size * 2, text,
          size: size,
          font: 'Cairo',
          bold: true,
          align: 'center',
          color: color),
    ]);
  }

  // يقسم النص على أعمدة متجاورة من اليمين
  Future<void> _addColumns(int count) async {
    final text = await _ask('الصق النص ليتوزع على $count أعمدة', '', 6);
    if (text == null || text.trim().isEmpty) return;
    final words = text.trim().split(' ');
    final each = (words.length / count).ceil();
    const gap = 12.0;
    final width = (_cw - gap * (count - 1)) / count;
    final top = _h * 0.3;
    final height = _h - top - _m;
    _insert([
      for (var i = 1; i < count; i++)
        _shapeBox('rect', _m + i * (width + gap) - gap / 2 - 0.4, top, 0.8,
            height, 0xFF000000),
      for (var i = 0; i < count; i++)
        _textBox(
          _w - _m - width - i * (width + gap),
          top,
          width,
          height,
          words.skip(i * each).take(each).join(' '),
          size: 12,
        ),
    ]);
  }

  Future<void> _masthead() async {
    final name = await _ask('اسم الصحيفة', 'فجر السودان');
    if (name == null || name.isEmpty) return;
    if (!mounted) return;
    final date = await _ask(
        'اليوم والتاريخ', 'الثلاثاء 22 ديسمبر 2026م - العدد 1');
    if (date == null) return;
    _insert([
      _textBox(_m, _m, _cw, 66, name,
          size: 40,
          font: 'Aref Ruqaa',
          bold: true,
          align: 'center',
          color: 0xFFC0392B),
      _shapeBox('rect', _m, _m + 68, _cw, 24, 0xFF007A3D),
      _textBox(_m, _m + 69, _cw, 22, date,
          size: 12,
          font: 'Cairo',
          bold: true,
          align: 'center',
          color: 0xFFFFFFFF),
      _shapeBox('double_line', _m, _m + 94, _cw, 12, 0xFF000000),
    ]);
  }

  Future<void> _sectionBar() async {
    final title = await _ask('عنوان القسم', 'اعلانات محاكم');
    if (title == null || title.isEmpty) return;
    final top = _h * 0.16;
    _insert([
      _shapeBox('rect', _m, top, _cw, 26, 0xFF000000),
      _textBox(_m, top + 2, _cw, 24, title,
          size: 14,
          font: 'Cairo',
          bold: true,
          align: 'center',
          color: 0xFFFFFFFF),
    ]);
  }

  Future<void> _courtNotice() async {
    final text = await _ask(
        'نص الإعلان',
        'السلطة القضائية\nمحكمة \nالتاريخ: \nالنمرة: \n'
            'الموضوع: إعلان بالنشر\nإلى المدعى عليه: \nالقاضي: ',
        8);
    if (text == null || text.isEmpty) return;
    final width = (_cw - 16) / 3;
    _insert([
      _shapeBox('rect', _w - _m - width, _h * 0.3, width, 260, 0xFF000000,
          filled: false, thickness: 1),
      _textBox(_w - _m - width + 5, _h * 0.3 + 5, width - 10, 250, text,
          size: 11, bold: true, align: 'right'),
    ]);
  }

  Future<void> _addImage({bool caption = false}) async {
    final path = await BackgroundManager.fromGallery();
    if (path == null) return;
    final image = await decodeImageFromList(await File(path).readAsBytes());
    final w = _w * 0.45;
    final h = min(w * image.height / image.width, _h * 0.6);
    image.dispose();
    if (!mounted) return;
    final text = caption ? await _ask('تعليق الصورة') : null;
    final x = (_w - w) / 2;
    final y = (_h - h) / 2;
    _insert([
      if (text != null && text.isNotEmpty)
        _textBox(x, y + h + 2, w, 22, text,
            size: 11, bold: true, align: 'center'),
      _box('image', x, y, w, h, {'path': path, 'fit': 'cover'}),
    ]);
  }

  Future<void> _addShape() async {
    final shape = await pickShape(context);
    if (shape == null) return;
    final line = isLineShape(shape);
    final w = line ? _cw : 120.0;
    final h = line ? 24.0 : 120.0;
    _insert([
      _shapeBox(shape, (_w - w) / 2, (_h - h) / 2, w, h, 0xFF000000,
          thickness: line ? 3 : 2),
    ]);
  }

  Future<void> _addFrame() async {
    final frame = await pickFrame(context);
    if (frame == null) return;
    _insert([
      _box('frame', _m, _m, _cw, _h - _m * 2,
          {'frame': frame, 'thickness': 6.0}),
    ]);
  }

  Future<void> _addEmoji() async {
    final emoji = await pickEmoji(context);
    if (emoji == null) return;
    _insert([
      _textBox((_w - 60) / 2, _h / 2, 60, 64, emoji,
          size: 40, align: 'center'),
    ]);
  }

  // ───── أوامر العنصر ─────

  Future<void> _editText(Json e) async {
    final text = await _ask('تعديل النص', e['text'] as String, 4);
    if (text != null) _change(() => e['text'] = text);
  }

  Future<void> _replaceImage(Json e) async {
    final path = await BackgroundManager.fromGallery();
    if (path != null) _change(() => e['path'] = path);
  }

  Future<void> _cropImage(Json e) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute<({String path, int w, int h})>(
        builder: (_) => PhotoStudio(
          path: e['path'] as String,
          original: (e['original'] ?? e['path']) as String,
        ),
      ),
    );
    if (result == null || !mounted) return;
    _change(() {
      e['original'] ??= e['path'];
      e['path'] = result.path;
      e['h'] = _n(e, 'w') * result.h / result.w;
    });
  }

  void _delete(Json e) => _change(() {
        _items.remove(e);
        _sel = null;
        _tab = 'add';
      });

  void _duplicate(Json e) {
    final copy = jsonDecode(jsonEncode(e)) as Json;
    copy['x'] = _n(e, 'x') + 14;
    copy['y'] = _n(e, 'y') + 14;
    copy['locked'] = false;
    _insert([copy]);
  }

  void _order(Json e, int to) {
    final from = _items.indexOf(e);
    final target = to.clamp(0, _items.length - 1).toInt();
    if (from == target) return;
    _change(() => _items.insert(target, _items.removeAt(from)));
  }

  // ───── الملفات ─────

  Future<void> _save() async {
    _name ??= await _ask('اسم الملف', 'جريدتي');
    if (_name == null || _name!.isEmpty) {
      _name = null;
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_prefix$_name', jsonEncode(_doc));
    _message('تم الحفظ: $_name');
  }

  Future<void> _open() async {
    final prefs = await SharedPreferences.getInstance();
    final keys =
        prefs.getKeys().where((k) => k.startsWith(_prefix)).toList()..sort();
    if (!mounted) return;
    if (keys.isEmpty) {
      _message('لا توجد ملفات محفوظة');
      return;
    }
    final key = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => ListView(
        children: [
          for (final k in keys)
            ListTile(
              title: Text(k.substring(_prefix.length)),
              onTap: () => Navigator.pop(ctx, k),
              trailing: IconButton(
                icon: const Icon(Icons.delete),
                onPressed: () async {
                  await prefs.remove(k);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ),
        ],
      ),
    );
    if (key == null) return;
    _checkpoint();
    _name = key.substring(_prefix.length);
    _page = 0;
    _restore(jsonDecode(prefs.getString(key)!) as Json);
  }

  Future<Uint8List> _capture() async {
    for (final item in _items) {
      final e = item as Json;
      if (e['type'] == 'image') {
        await precacheImage(FileImage(File(e['path'] as String)), context);
      }
    }
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        _canvas.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 3);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }

  Future<Uint8List> _pdf() async {
    final current = _page;
    final pdf = pw.Document();
    for (var i = 0; i < _pages.length; i++) {
      setState(() => _page = i);
      final png = await _capture();
      pdf.addPage(pw.Page(
        pageFormat: PdfPageFormat(_w, _h),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill),
      ));
    }
    if (mounted) setState(() => _page = current);
    return pdf.save();
  }

  Future<void> _output(String kind) async {
    setState(() {
      _sel = null;
      _tab = 'add';
    });
    try {
      if (kind == 'print') {
        final bytes = await _pdf();
        await Printing.layoutPdf(onLayout: (_) async => bytes);
      } else if (kind == 'share') {
        await Printing.sharePdf(bytes: await _pdf(), filename: 'newspaper.pdf');
      } else {
        final bytes = kind == 'png' ? await _capture() : await _pdf();
        await FilePicker.platform
            .saveFile(fileName: 'newspaper.$kind', bytes: bytes);
      }
    } catch (e) {
      _message('فشل: $e');
    }
  }

  void _zoomBy(double factor) {
    final s =
        (_zoom.value.getMaxScaleOnAxis() * factor).clamp(1.0, 6.0).toDouble();
    _zoom.value = Matrix4.identity()
      ..translate(_view.width / 2 * (1 - s), _view.height / 2 * (1 - s))
      ..scale(s);
  }

  // ───── عرض الصفحة ─────

  List<Rect> _obstacles(Json text) {
    final origin = Offset(_n(text, 'x'), _n(text, 'y'));
    return [
      for (final item in _items)
        if ((item as Json)['type'] == 'image')
          Rect.fromLTWH(_n(item, 'x'), _n(item, 'y'), _n(item, 'w'),
                  _n(item, 'h'))
              .inflate(6)
              .shift(-origin),
    ];
  }

  Widget _content(Json e) {
    final color = Color(e['color'] as int);
    switch (e['type']) {
      case 'text':
        return ColoredBox(
          color: Color(e['bg'] as int),
          child: CustomPaint(
            painter: _FlowPainter(
              text: e['text'] as String,
              style: FontManager.style(
                e['font'] as String,
                TextStyle(
                  fontSize: _n(e, 'size'),
                  color: color,
                  fontWeight:
                      e['bold'] == true ? FontWeight.w700 : FontWeight.w400,
                  fontStyle:
                      e['italic'] == true ? FontStyle.italic : FontStyle.normal,
                  decoration: e['underline'] == true
                      ? TextDecoration.underline
                      : TextDecoration.none,
                ),
              ),
              align: e['align'] as String,
              lineHeight: _n(e, 'size') * _n(e, 'spacing'),
              obstacles: e['wrap'] == true ? _obstacles(e) : const [],
              showOverflow: identical(_sel, e),
            ),
          ),
        );
      case 'image':
        return Image.file(
          File(e['path'] as String),
          fit: e['fit'] == 'contain' ? BoxFit.contain : BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              const Icon(Icons.broken_image, color: Colors.grey),
        );
      case 'frame':
        return CustomPaint(
          painter: FramePainter(
              e['frame'] as String, color, _n(e, 'thickness')),
        );
      case 'draw':
        return CustomPaint(painter: _DrawPaint(e));
      default:
        return CustomPaint(
          painter: ShapePainter(
            (e['shape'] ?? e['type']) as String,
            color,
            e['filled'] == true,
            _n(e, 'thickness'),
          ),
        );
    }
  }

  Widget _element(Json e) {
    final selected = identical(_sel, e);
    final locked = e['locked'] == true;
    double snap(double v) => _grid ? (v / 10).round() * 10.0 : v;
    void select() => setState(() {
          _sel = e;
          _tab = 'edit';
        });
    final width = max(1.0, _n(e, 'w'));
    return Positioned(
      key: ObjectKey(e),
      left: snap(_n(e, 'x')),
      top: snap(_n(e, 'y')),
      width: width,
      height: max(1.0, _n(e, 'h')),
      child: GestureDetector(
        behavior: e['type'] == 'frame'
            ? HitTestBehavior.deferToChild
            : HitTestBehavior.opaque,
        onTap: select,
        onDoubleTap: e['type'] == 'text' ? () => _editText(e) : null,
        onPanStart: locked
            ? null
            : (_) {
                _checkpoint();
                select();
              },
        onPanUpdate: locked
            ? null
            : (d) => setState(() {
                  e['x'] = _n(e, 'x') + d.delta.dx;
                  e['y'] = _n(e, 'y') + d.delta.dy;
                }),
        onPanEnd: locked ? null : (_) => _persist(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Transform.rotate(
              angle: ((e['angle'] ?? 0) as num) * pi / 180,
              child: _content(e),
            ),
            if (selected) ...[
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                        color: locked ? Colors.orange : Colors.blue,
                        width: 1.5),
                  ),
                ),
              ),
              if (!locked) ...[
                Positioned(
                  left: 0,
                  top: 0,
                  width: 20,
                  height: 20,
                  child: GestureDetector(
                    onTap: () => _delete(e),
                    child: const ColoredBox(
                      color: Colors.red,
                      child: Icon(Icons.close, size: 14, color: Colors.white),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  width: 26,
                  height: 26,
                  child: GestureDetector(
                    onPanStart: (_) => _checkpoint(),
                    onPanUpdate: (d) => setState(() {
                      e['w'] = max(20.0, _n(e, 'w') + d.delta.dx);
                      e['h'] = max(12.0, _n(e, 'h') + d.delta.dy);
                    }),
                    onPanEnd: (_) => _persist(),
                    child: const ColoredBox(
                      color: Colors.blue,
                      child: Icon(Icons.open_in_full,
                          size: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  void _finishStroke() {
    if (_stroke.length < 2) {
      setState(_stroke.clear);
      return;
    }
    final left = _stroke.map((p) => p.dx).reduce(min);
    final top = _stroke.map((p) => p.dy).reduce(min);
    final w = max(20.0, _stroke.map((p) => p.dx).reduce(max) - left);
    final h = max(20.0, _stroke.map((p) => p.dy).reduce(max) - top);
    final points = <double>[
      for (final p in _stroke) ...[(p.dx - left) / w, (p.dy - top) / h],
    ];
    _change(() {
      _items.add(
          _box('draw', left, top, w, h, {'thickness': 2.0, 'points': points}));
      _stroke.clear();
    });
  }

  Widget _pageView() {
    return Stack(
      children: [
        RepaintBoundary(
          key: _canvas,
          child: GestureDetector(
            onTap: () => setState(() {
              _sel = null;
              if (_tab == 'edit') _tab = 'add';
            }),
            child: Container(
              width: _w,
              height: _h,
              color: Colors.white,
              child: Stack(
                children: [for (final e in _items) _element(e as Json)],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _GuidePaint(_grid, _guides)),
          ),
        ),
        if (_drawing)
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (d) => setState(() => _stroke.add(d.localPosition)),
              onPanUpdate: (d) => setState(() => _stroke.add(d.localPosition)),
              onPanEnd: (_) => _finishStroke(),
              child: CustomPaint(painter: _LivePaint(List.of(_stroke))),
            ),
          ),
      ],
    );
  }

  // ───── لوحة الأدوات ─────

  Widget _tile(IconData icon, String label, int color, VoidCallback onTap,
      {bool active = false}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 68,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Color(color),
                borderRadius: BorderRadius.circular(13),
                border: active
                    ? Border.all(color: Colors.white, width: 2.5)
                    : null,
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 3),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10)),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> tiles) {
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFF1E2430),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title,
              style:
                  const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
          const SizedBox(height: 6),
          Wrap(spacing: 4, runSpacing: 8, children: tiles),
        ],
      ),
    );
  }

  List<Widget> _addTab() {
    const blue = 0xFF2D7FF9;
    const red = 0xFFE74C3C;
    const green = 0xFF16A085;
    const purple = 0xFF8E44AD;
    const orange = 0xFFE67E22;
    return [
      _section('النصوص', [
        _tile(Icons.notes, 'نص', blue, _addText),
        _tile(Icons.title, 'مانشيت', red,
            () => _addTitle('العنوان الرئيسي', 34, 0xFFC0392B)),
        _tile(Icons.short_text, 'عنوان فرعي', red,
            () => _addTitle('العنوان الفرعي', 20, 0xFF000000)),
        _tile(Icons.view_column, 'عمودين', blue, () => _addColumns(2)),
        _tile(Icons.view_week, '3 أعمدة', blue, () => _addColumns(3)),
        _tile(Icons.calendar_view_week, '4 أعمدة', blue,
            () => _addColumns(4)),
      ]),
      _section('عناصر الصحيفة', [
        _tile(Icons.newspaper, 'ترويسة', green, _masthead),
        _tile(Icons.view_day, 'شريط قسم', green, _sectionBar),
        _tile(Icons.gavel, 'إعلان محكمة', green, _courtNotice),
        _tile(Icons.filter_frames, 'إطار', green, _addFrame),
      ]),
      _section('الصور والأشكال', [
        _tile(Icons.category, 'الأشكال', purple, _addShape),
        _tile(Icons.image, 'صورة', orange, _addImage),
        _tile(Icons.subtitles, 'صورة بتعليق', orange,
            () => _addImage(caption: true)),
        _tile(Icons.brush, 'رسم حر', purple, () {
          setState(() {
            _drawing = !_drawing;
            _sel = null;
          });
        }, active: _drawing),
        _tile(Icons.emoji_emotions, 'إيموجي', orange, _addEmoji),
      ]),
    ];
  }

  Future<void> _pickFont(Json e) async {
    final font = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => ListView.builder(
        itemCount: FontManager.all.length,
        itemBuilder: (ctx, i) {
          final name = FontManager.all[i];
          return ListTile(
            title: Text('فجر السودان',
                style: FontManager.style(name, const TextStyle(fontSize: 22))),
            subtitle: Text(name),
            trailing: name == e['font']
                ? const Icon(Icons.check_circle, color: Colors.green)
                : null,
            onTap: () => Navigator.pop(ctx, name),
          );
        },
      ),
    );
    if (font != null) _change(() => e['font'] = font);
  }

  Widget _circles(Json e, String key, String label) {
    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        children: [
          Padding(padding: const EdgeInsets.all(8), child: Text(label)),
          if (key == 'bg')
            IconButton(
              icon: const Icon(Icons.format_color_reset),
              onPressed: () => _change(() => e[key] = 0),
            ),
          for (final c in palette)
            InkWell(
              onTap: () => _change(() => e[key] = c),
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor:
                      e[key] == c ? Colors.greenAccent : Colors.white38,
                  child: CircleAvatar(radius: 13, backgroundColor: Color(c)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Widget> _editTab() {
    final e = _sel;
    if (e == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(30),
          child: Center(child: Text('المس عنصراً في الصفحة لتعديله')),
        ),
      ];
    }
    final type = e['type'];
    const blue = 0xFF2D7FF9;
    const grey = 0xFF5D6D7E;
    void step(String key, double by, double low, double high) => _change(
        () => e[key] = (_n(e, key) + by).clamp(low, high).toDouble());
    Widget toggle(IconData icon, String label, String key) => _tile(
        icon, label, grey, () => _change(() => e[key] = e[key] != true),
        active: e[key] == true);
    Widget align(String value, IconData icon, String label) => _tile(
        icon, label, grey, () => _change(() => e['align'] = value),
        active: e['align'] == value);

    return [
      if (type != 'image') _circles(e, 'color', 'اللون'),
      if (type == 'text') _circles(e, 'bg', 'الخلفية'),
      if (type == 'text') ...[
        _section('الخط', [
          _tile(Icons.edit, 'تعديل النص', blue, () => _editText(e)),
          _tile(Icons.font_download, '${e['font']}', blue, () => _pickFont(e)),
          _tile(Icons.text_increase, 'تكبير ${_n(e, 'size').toInt()}', blue,
              () => step('size', 1, 6, 150)),
          _tile(Icons.text_decrease, 'تصغير', blue,
              () => step('size', -1, 6, 150)),
          toggle(Icons.format_bold, 'عريض', 'bold'),
          toggle(Icons.format_italic, 'مائل', 'italic'),
          toggle(Icons.format_underline, 'تسطير', 'underline'),
        ]),
        _section('الفقرة', [
          align('right', Icons.format_align_right, 'يمين'),
          align('center', Icons.format_align_center, 'وسط'),
          align('left', Icons.format_align_left, 'يسار'),
          align('justify', Icons.format_align_justify, 'ضبط'),
          _tile(Icons.density_small, 'تقارب', grey,
              () => step('spacing', -0.1, 1, 3)),
          _tile(Icons.density_large, 'تباعد', grey,
              () => step('spacing', 0.1, 1, 3)),
          toggle(Icons.wrap_text, 'التفاف', 'wrap'),
        ]),
      ],
      if (type == 'image')
        _section('الصورة', [
          _tile(Icons.swap_horiz, 'استبدال', blue, () => _replaceImage(e)),
          _tile(Icons.crop, 'قص وفلاتر', blue, () => _cropImage(e)),
          _tile(
              Icons.fit_screen,
              e['fit'] == 'cover' ? 'ملء' : 'احتواء',
              grey,
              () => _change(() =>
                  e['fit'] = e['fit'] == 'cover' ? 'contain' : 'cover')),
        ]),
      if (type != 'text' && type != 'image')
        _section('الشكل', [
          if (e['filled'] != null)
            toggle(Icons.format_color_fill, 'تعبئة', 'filled'),
          _tile(Icons.remove, 'أرفع', grey,
              () => step('thickness', -0.5, 0.5, 30)),
          _tile(Icons.add, 'أسمك', grey,
              () => step('thickness', 0.5, 0.5, 30)),
        ]),
      _section('أوامر', [
        _tile(Icons.copy, 'نسخ', 0xFF16A085, () => _duplicate(e)),
        toggle(Icons.lock, 'قفل', 'locked'),
        _tile(Icons.delete, 'حذف', 0xFFE74C3C, () => _delete(e)),
      ]),
    ];
  }

  List<Widget> _arrangeTab() {
    final e = _sel;
    if (e == null) return _editTab();
    const color = 0xFF8E44AD;
    void set(String key, double value) => _change(() => e[key] = value);
    void rotate(double by) =>
        _change(() => e['angle'] = (((e['angle'] ?? 0) as num) + by) % 360);
    return [
      _section('المحاذاة على الصفحة', [
        _tile(Icons.align_horizontal_right, 'يمين', color,
            () => set('x', _w - _m - _n(e, 'w'))),
        _tile(Icons.align_horizontal_center, 'وسط', color,
            () => set('x', (_w - _n(e, 'w')) / 2)),
        _tile(Icons.align_horizontal_left, 'يسار', color, () => set('x', _m)),
        _tile(Icons.align_vertical_top, 'أعلى', color, () => set('y', _m)),
        _tile(Icons.align_vertical_center, 'منتصف', color,
            () => set('y', (_h - _n(e, 'h')) / 2)),
        _tile(Icons.align_vertical_bottom, 'أسفل', color,
            () => set('y', _h - _m - _n(e, 'h'))),
        _tile(Icons.swap_horiz, 'عرض كامل', color, () {
          _change(() {
            e['x'] = _m;
            e['w'] = _cw;
          });
        }),
      ]),
      _section('الترتيب والتدوير', [
        _tile(Icons.flip_to_front, 'للمقدمة', 0xFF2D7FF9,
            () => _order(e, _items.length - 1)),
        _tile(Icons.arrow_upward, 'للأمام', 0xFF2D7FF9,
            () => _order(e, _items.indexOf(e) + 1)),
        _tile(Icons.arrow_downward, 'للخلف', 0xFF2D7FF9,
            () => _order(e, _items.indexOf(e) - 1)),
        _tile(Icons.flip_to_back, 'للآخر', 0xFF2D7FF9, () => _order(e, 0)),
        _tile(Icons.rotate_right, 'تدوير 15°', 0xFF5D6D7E, () => rotate(15)),
        _tile(Icons.rotate_left, 'عكسي 15°', 0xFF5D6D7E, () => rotate(-15)),
      ]),
    ];
  }

  Future<void> _customSize() async {
    final value = await _ask('العرض × الطول بالمليمتر', '210x297');
    final parts = value?.toLowerCase().split('x');
    if (parts == null || parts.length != 2) return;
    final w = double.tryParse(parts[0].trim());
    final h = double.tryParse(parts[1].trim());
    if (w == null || h == null || w < 50 || h < 50 || w > 1000 || h > 1000) {
      _message('مقاس غير صالح');
      return;
    }
    _setSize('مخصص', w, h);
  }

  void _setSize(String name, double w, double h) => _change(() {
        _doc['size'] = name;
        _doc['w'] = w * _pt;
        _doc['h'] = h * _pt;
      });

  void _goPage(int page) => setState(() {
        _page = page;
        _sel = null;
      });

  List<Widget> _pageTab() {
    const color = 0xFF16A085;
    return [
      _section('الصفحات  ${_page + 1} / ${_pages.length}', [
        _tile(Icons.chevron_right, 'السابقة', color, () {
          if (_page > 0) _goPage(_page - 1);
        }),
        _tile(Icons.chevron_left, 'التالية', color, () {
          if (_page < _pages.length - 1) _goPage(_page + 1);
        }),
        _tile(Icons.note_add, 'صفحة جديدة', color, () {
          _change(() {
            _pages.add(<dynamic>[]);
            _page = _pages.length - 1;
            _sel = null;
          });
        }),
        _tile(Icons.copy_all, 'تكرار', color, () {
          _change(() {
            _pages.insert(
                _page + 1, jsonDecode(jsonEncode(_items)) as List<dynamic>);
            _page++;
            _sel = null;
          });
        }),
        _tile(Icons.delete_forever, 'حذف', 0xFFE74C3C, () {
          if (_pages.length == 1) return;
          _change(() {
            _pages.removeAt(_page);
            _page = min(_page, _pages.length - 1);
            _sel = null;
          });
        }),
      ]),
      _section('المقاس', [
        for (final s in _sizes.entries)
          ChoiceChip(
            label: Text(s.key),
            selected: _doc['size'] == s.key,
            onSelected: (_) => _setSize(s.key, s.value.$1, s.value.$2),
          ),
        ChoiceChip(
          label: const Text('مخصص'),
          selected: _doc['size'] == 'مخصص',
          onSelected: (_) => _customSize(),
        ),
      ]),
      _section('العرض والأدلة', [
        _tile(Icons.grid_on, 'شبكة', 0xFF5D6D7E,
            () => setState(() => _grid = !_grid),
            active: _grid),
        _tile(
            Icons.view_column_outlined,
            _guides == 0 ? 'أدلة أعمدة' : '$_guides أعمدة',
            0xFF5D6D7E,
            () => setState(() =>
                _guides = _guides == 0 ? 2 : (_guides == 6 ? 0 : _guides + 1))),
        _tile(Icons.zoom_in, 'تكبير', 0xFF5D6D7E, () => _zoomBy(1.4)),
        _tile(Icons.zoom_out, 'تصغير', 0xFF5D6D7E, () => _zoomBy(1 / 1.4)),
      ]),
    ];
  }

  List<Widget> _layersTab() {
    const names = {
      'image': 'صورة',
      'shape': 'شكل',
      'frame': 'إطار',
      'draw': 'رسم',
    };
    return [
      for (final item in _items.reversed)
        ListTile(
          dense: true,
          selected: identical(_sel, item),
          title: Text(
            (item as Json)['type'] == 'text'
                ? item['text'] as String
                : names[item['type']] ?? 'شكل',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          onTap: () => setState(() {
            _sel = item;
            _tab = 'edit';
          }),
          trailing: IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () => _delete(item),
          ),
        ),
    ];
  }

  Widget _panel() {
    const tabs = <String, (IconData, String)>{
      'add': (Icons.add_circle, 'إضافة'),
      'edit': (Icons.tune, 'تعديل'),
      'arrange': (Icons.layers, 'ترتيب'),
      'page': (Icons.description, 'الصفحة'),
      'layers': (Icons.list, 'الطبقات'),
    };
    final children = switch (_tab) {
      'add' => _addTab(),
      'edit' => _editTab(),
      'arrange' => _arrangeTab(),
      'page' => _pageTab(),
      _ => _layersTab(),
    };
    return Container(
      height: MediaQuery.of(context).size.height * 0.34,
      color: const Color(0xFF151A22),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              key: ValueKey(_tab),
              padding: const EdgeInsets.only(top: 8),
              children: children,
            ),
          ),
          Row(
            children: [
              for (final t in tabs.entries)
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _tab = t.key),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [
                          Icon(t.value.$1,
                              color: _tab == t.key
                                  ? Colors.blueAccent
                                  : Colors.white60),
                          Text(
                            t.value.$2,
                            style: TextStyle(
                                fontSize: 10,
                                color: _tab == t.key
                                    ? Colors.blueAccent
                                    : Colors.white60),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Text('${_page + 1}/${_pages.length}',
            style: const TextStyle(fontSize: 14)),
        actions: [
          IconButton(
            tooltip: 'تراجع',
            icon: const Icon(Icons.undo),
            onPressed: _undo.isEmpty ? null : () => _travel(_undo, _redo),
          ),
          IconButton(
            tooltip: 'إعادة',
            icon: const Icon(Icons.redo),
            onPressed: _redo.isEmpty ? null : () => _travel(_redo, _undo),
          ),
          IconButton(
              tooltip: 'فتح',
              icon: const Icon(Icons.folder_open),
              onPressed: _open),
          IconButton(
              tooltip: 'حفظ', icon: const Icon(Icons.save), onPressed: _save),
          PopupMenuButton<String>(
            icon: const Icon(Icons.ios_share),
            onSelected: (v) {
              if (v == 'new') {
                _name = null;
                _page = 0;
                _checkpoint();
                _restore(_blank());
              } else {
                _output(v);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'new', child: Text('ملف جديد')),
              PopupMenuItem(value: 'print', child: Text('طباعة')),
              PopupMenuItem(value: 'share', child: Text('مشاركة PDF')),
              PopupMenuItem(value: 'png', child: Text('حفظ الصفحة PNG')),
              PopupMenuItem(value: 'pdf', child: Text('حفظ كل الصفحات PDF')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  _view = box.biggest;
                  return InteractiveViewer(
                    transformationController: _zoom,
                    maxScale: 6,
                    panEnabled: !_drawing,
                    scaleEnabled: !_drawing,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: FittedBox(child: _pageView()),
                      ),
                    ),
                  );
                },
              ),
            ),
            _panel(),
          ],
        ),
      ),
    );
  }
}

// ───── الرسامين ─────

// يرص الكلمات سطراً سطراً ويتجنب الصور
class _FlowPainter extends CustomPainter {
  _FlowPainter({
    required this.text,
    required this.style,
    required this.align,
    required this.lineHeight,
    required this.obstacles,
    required this.showOverflow,
  });

  final String text;
  final TextStyle style;
  final String align;
  final double lineHeight;
  final List<Rect> obstacles;
  final bool showOverflow;

  // الكلمات اللاتينية المتتالية تبقى معاً
  List<String> _tokens(String paragraph) {
    final latin = RegExp('[A-Za-z]');
    final result = <String>[];
    for (final word in paragraph.split(' ')) {
      if (word.isEmpty) continue;
      if (result.isNotEmpty &&
          latin.hasMatch(word) &&
          latin.hasMatch(result.last)) {
        result.last = '${result.last} $word';
      } else {
        result.add(word);
      }
    }
    return result;
  }

  List<(double, double)> _segments(double top, double width) {
    var segments = <(double, double)>[(0, width)];
    for (final o in obstacles) {
      if (o.top >= top + lineHeight || o.bottom <= top) continue;
      segments = [
        for (final s in segments) ...[
          if (o.left > s.$1) (s.$1, min(s.$2, o.left)),
          if (o.right < s.$2) (max(s.$1, o.right), s.$2),
        ],
      ];
    }
    segments.sort((a, b) => b.$2.compareTo(a.$2));
    return segments;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final fontSize = style.fontSize!;
    final space = fontSize * 0.27;
    var y = 0.0;

    for (final paragraph in text.split('\n')) {
      final words = [
        for (final t in _tokens(paragraph))
          TextPainter(
            text: TextSpan(text: t, style: style),
            textDirection: TextDirection.rtl,
          )..layout(),
      ];
      if (words.isEmpty) {
        y += lineHeight;
        continue;
      }
      var i = 0;
      while (i < words.length) {
        if (y + lineHeight > size.height + 2) {
          if (showOverflow) {
            canvas.drawCircle(Offset(8, size.height - 8), 6,
                Paint()..color = Colors.red);
          }
          return;
        }
        for (final s in _segments(y, size.width)) {
          final width = s.$2 - s.$1;
          if (width < fontSize * 2 && width < size.width) continue;
          final first = i;
          var used = 0.0;
          while (i < words.length) {
            final next = used + (i == first ? 0 : space) + words[i].width;
            if (next > width) break;
            used = next;
            i++;
          }
          if (i == first && width >= size.width - 1) {
            used = words[i].width;
            i++;
          }
          final count = i - first;
          if (count == 0) continue;

          var gap = space;
          if (align == 'justify' && i < words.length && count > 1) {
            gap = space + (width - used) / (count - 1);
          }
          var x = align == 'center'
              ? s.$2 - (width - used) / 2
              : align == 'left'
                  ? s.$1 + used
                  : s.$2;
          for (var k = first; k < i; k++) {
            x -= words[k].width;
            words[k].paint(canvas, Offset(x, y));
            x -= gap;
          }
          if (i >= words.length) break;
        }
        y += lineHeight;
      }
    }
  }

  @override
  bool shouldRepaint(_FlowPainter old) => true;
}

class _DrawPaint extends CustomPainter {
  _DrawPaint(this.e);
  final Json e;

  @override
  void paint(Canvas canvas, Size size) {
    final v = e['points'] as List<dynamic>;
    final path = Path()
      ..moveTo((v[0] as num) * size.width, (v[1] as num) * size.height);
    for (var i = 2; i < v.length; i += 2) {
      path.lineTo((v[i] as num) * size.width, (v[i + 1] as num) * size.height);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = Color(e['color'] as int)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = _n(e, 'thickness'),
    );
  }

  @override
  bool shouldRepaint(_DrawPaint old) => true;
}

// خطوط إرشادية لا تظهر في الطباعة
class _GuidePaint extends CustomPainter {
  _GuidePaint(this.grid, this.columns);
  final bool grid;
  final int columns;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x332196F3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    if (grid) {
      for (var x = 0.0; x <= size.width; x += 20) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
      for (var y = 0.0; y <= size.height; y += 20) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
    }
    if (columns > 0) {
      paint.color = const Color(0x88E91E63);
      const gap = 12.0;
      final width = (size.width - _m * 2 - gap * (columns - 1)) / columns;
      for (var i = 0; i < columns; i++) {
        canvas.drawRect(
          Rect.fromLTWH(
              _m + i * (width + gap), _m, width, size.height - _m * 2),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_GuidePaint old) =>
      old.grid != grid || old.columns != columns;
}

class _LivePaint extends CustomPainter {
  _LivePaint(this.points);
  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.black,
    );
  }

  @override
  bool shouldRepaint(_LivePaint old) => true;
}
