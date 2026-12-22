import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background_manager.dart';
import 'font_manager.dart';
import 'photo_studio.dart';
import 'tools_data.dart';

typedef Json = Map<String, dynamic>;

// المقاسات بالمليمتر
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

Json _blank() => <String, dynamic>{
      'size': 'A4',
      'w': 210 * _pt,
      'h': 297 * _pt,
      'pages': <dynamic>[<dynamic>[]],
    };

double _n(Json e, String k) => (e[k] as num).toDouble();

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
  String _tool = 'select';
  String _tab = 'props';
  String? _name;
  bool _grid = false;
  bool _ready = false;
  int _page = 0;
  Size _view = Size.zero;

  double get _w => _n(_doc, 'w');
  double get _h => _n(_doc, 'h');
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
    if (!mounted) return;
    setState(() => _ready = true);
    _waitFonts();
  }

  Future<void> _waitFonts() async {
    await WidgetsBinding.instance.endOfFrame;
    try {
      await GoogleFonts.pendingFonts();
    } catch (_) {}
    if (mounted) setState(() {});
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
      _page = min(_page, _pages.length - 1);
    });
    _persist();
    _waitFonts();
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

  // ───── إضافة العناصر ─────

  void _add(String type, double w, double h, [Json extra = const {}]) {
    _change(() {
      final e = <String, dynamic>{
        'type': type,
        'x': (_w - w) / 2,
        'y': (_h - h) / 2,
        'w': w,
        'h': h,
        'color': 0xFF000000,
        ...extra,
      };
      _items.add(e);
      _sel = e;
      _tool = 'select';
      _tab = 'props';
    });
  }

  Future<void> _addText() async {
    final text = await _ask('اكتب أو الصق النص', '', 4);
    if (text == null || text.isEmpty) return;
    _add('text', _w - 60, min(260, _h - 60), {
      'text': text,
      'font': 'Amiri',
      'size': 14.0,
      'spacing': 1.5,
      'bold': false,
      'italic': false,
      'underline': false,
      'align': 'justify',
      'wrap': true,
      'bg': 0,
    });
    _waitFonts();
  }

  Future<void> _addImage() async {
    final path = await BackgroundManager.fromGallery();
    if (path == null) return;
    final image = await decodeImageFromList(await File(path).readAsBytes());
    final w = _w * 0.45;
    final h = min(w * image.height / image.width, _h * 0.6);
    image.dispose();
    if (mounted) _add('image', w, h, {'path': path, 'fit': 'cover'});
  }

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
      });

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
      setState(() {
        _page = i;
        _sel = null;
      });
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
    try {
      if (kind == 'print') {
        final bytes = await _pdf();
        await Printing.layoutPdf(onLayout: (_) async => bytes);
      } else if (kind == 'share') {
        await Printing.sharePdf(bytes: await _pdf(), filename: 'newspaper.pdf');
      } else {
        final type = await showModalBottomSheet<String>(
          context: context,
          builder: (ctx) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                  title: const Text('الصفحة الحالية PNG'),
                  onTap: () => Navigator.pop(ctx, 'png')),
              ListTile(
                  title: const Text('كل الصفحات PDF'),
                  onTap: () => Navigator.pop(ctx, 'pdf')),
            ],
          ),
        );
        if (type == null) return;
        setState(() => _sel = null);
        final bytes = type == 'png' ? await _capture() : await _pdf();
        await FilePicker.platform
            .saveFile(fileName: 'newspaper.$type', bytes: bytes);
      }
    } catch (e) {
      _message('فشل: $e');
    }
  }

  void _zoomBy(double factor) {
    final s = (_zoom.value.getMaxScaleOnAxis() * factor).clamp(1.0, 6.0);
    _zoom.value = Matrix4.identity()
      ..translate(_view.width / 2 * (1 - s), _view.height / 2 * (1 - s))
      ..scale(s.toDouble());
  }

  // ───── عرض العناصر ─────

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
      default:
        return CustomPaint(painter: _ShapePaint(e));
    }
  }

  Widget _element(Json e) {
    final selected = identical(_sel, e);
    final active = _tool == 'select';
    double snap(double v) => _grid ? (v / 10).round() * 10.0 : v;
    return Positioned(
      key: ObjectKey(e),
      left: snap(_n(e, 'x')),
      top: snap(_n(e, 'y')),
      width: _n(e, 'w'),
      height: _n(e, 'h'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: active ? () => setState(() => _sel = e) : null,
        onDoubleTap:
            active && e['type'] == 'text' ? () => _editText(e) : null,
        onPanStart: active
            ? (_) {
                _checkpoint();
                setState(() => _sel = e);
              }
            : null,
        onPanUpdate: active
            ? (d) => setState(() {
                  e['x'] = _n(e, 'x') + d.delta.dx;
                  e['y'] = _n(e, 'y') + d.delta.dy;
                })
            : null,
        onPanEnd: active ? (_) => _persist() : null,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _content(e),
            if (selected) ...[
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                      border: Border.all(color: Colors.blue, width: 1.5)),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                width: 22,
                height: 22,
                child: GestureDetector(
                  onTap: () => _delete(e),
                  child: const ColoredBox(
                    color: Colors.red,
                    child: Icon(Icons.close, size: 16, color: Colors.white),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                bottom: 0,
                width: 28,
                height: 28,
                child: GestureDetector(
                  onPanStart: (_) => _checkpoint(),
                  onPanUpdate: (d) => setState(() {
                    e['w'] = max(30.0, _n(e, 'w') + d.delta.dx);
                    e['h'] = max(20.0, _n(e, 'h') + d.delta.dy);
                  }),
                  onPanEnd: (_) => _persist(),
                  child: const ColoredBox(
                    color: Colors.blue,
                    child:
                        Icon(Icons.open_in_full, size: 18, color: Colors.white),
                  ),
                ),
              ),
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
      _items.add(<String, dynamic>{
        'type': 'draw',
        'x': left,
        'y': top,
        'w': w,
        'h': h,
        'color': 0xFF000000,
        'thickness': 2.0,
        'points': points,
      });
      _stroke.clear();
    });
  }

  Widget _pageView() {
    final drawing = _tool == 'draw';
    return Stack(
      children: [
        RepaintBoundary(
          key: _canvas,
          child: GestureDetector(
            onTap: () => setState(() => _sel = null),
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
        if (_grid)
          Positioned.fill(
              child: IgnorePointer(child: CustomPaint(painter: _GridPaint()))),
        if (drawing)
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

  // ───── الأشرطة ─────

  Widget _button(IconData icon, String label, VoidCallback? onTap,
      {bool active = false}) {
    final color = onTap == null
        ? Colors.white30
        : active
            ? Colors.blueAccent
            : Colors.white;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: color),
            Text(label, style: TextStyle(fontSize: 9, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _button(Icons.arrow_back, 'رجوع', () => Navigator.pop(context)),
          _button(Icons.note_add, 'جديد', () {
            _name = null;
            _change(() {
              _doc = _blank();
              _page = 0;
              _sel = null;
            });
          }),
          _button(Icons.folder_open, 'فتح', _open),
          _button(Icons.save, 'حفظ', _save),
          _button(Icons.undo, 'تراجع',
              _undo.isEmpty ? null : () => _travel(_undo, _redo)),
          _button(Icons.redo, 'إعادة',
              _redo.isEmpty ? null : () => _travel(_redo, _undo)),
          _button(Icons.print, 'طباعة', () => _output('print')),
          _button(Icons.file_download, 'تصدير', () => _output('export')),
          _button(Icons.share, 'مشاركة', () => _output('share')),
        ],
      ),
    );
  }

  Widget _rail() {
    void pick(String tool) => setState(() {
          _tool = tool;
          _sel = null;
        });
    return Container(
      width: 54,
      color: const Color(0xFF151A22),
      child: SingleChildScrollView(
        child: Column(
          children: [
            _button(Icons.near_me, 'تحديد', () => pick('select'),
                active: _tool == 'select'),
            _button(Icons.title, 'نص', _addText),
            _button(
                Icons.crop_square,
                'مستطيل',
                () => _add('rect', 200, 100,
                    {'filled': false, 'thickness': 2.0})),
            _button(
                Icons.circle_outlined,
                'دائرة',
                () => _add('circle', 120, 120,
                    {'filled': false, 'thickness': 2.0})),
            _button(Icons.horizontal_rule, 'خط',
                () => _add('line', _w - 60, 20, {'thickness': 2.0})),
            _button(Icons.image, 'صورة', _addImage),
            _button(Icons.brush, 'رسم', () => pick('draw'),
                active: _tool == 'draw'),
            _button(Icons.zoom_in, 'تكبير', () => _zoomBy(1.4)),
            _button(Icons.zoom_out, 'تصغير', () => _zoomBy(1 / 1.4)),
            _button(Icons.grid_on, 'شبكة', () => setState(() => _grid = !_grid),
                active: _grid),
          ],
        ),
      ),
    );
  }

  Future<void> _pickFont(Json e) async {
    final font = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => ListView.builder(
        itemCount: FontManager.all.length,
        itemBuilder: (ctx, i) {
          final name = FontManager.all[i];
          return ListTile(
            title: Text('فجر السودان - $name',
                style: FontManager.style(name, const TextStyle(fontSize: 18))),
            trailing: name == e['font']
                ? const Icon(Icons.check_circle, color: Colors.green)
                : null,
            onTap: () => Navigator.pop(ctx, name),
          );
        },
      ),
    );
    if (font != null) {
      _change(() => e['font'] = font);
      _waitFonts();
    }
  }

  Widget _circles(Json e, String key) {
    return SizedBox(
      height: 38,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(key == 'bg' ? 'الخلفية' : 'اللون'),
          ),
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
                  radius: 15,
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

  Widget _properties() {
    final e = _sel;
    if (e == null) {
      return const Center(child: Text('المس عنصراً لتظهر خصائصه'));
    }
    final type = e['type'];
    void step(String key, double by, double low, double high) => _change(
        () => e[key] = (_n(e, key) + by).clamp(low, high).toDouble());
    Widget toggle(IconData icon, String label, String key) => _button(
        icon, label, () => _change(() => e[key] = e[key] != true),
        active: e[key] == true);

    return ListView(
      children: [
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            if (type == 'text') ...[
              _button(Icons.edit, 'تعديل', () => _editText(e)),
              _button(Icons.font_download, '${e['font']}', () => _pickFont(e)),
              _button(Icons.text_decrease, 'أصغر', () => step('size', -1, 6, 150)),
              _button(Icons.text_increase, '${_n(e, 'size').toInt()}',
                  () => step('size', 1, 6, 150)),
              toggle(Icons.format_bold, 'عريض', 'bold'),
              toggle(Icons.format_italic, 'مائل', 'italic'),
              toggle(Icons.format_underline, 'تسطير', 'underline'),
              for (final a in const [
                ('right', Icons.format_align_right, 'يمين'),
                ('center', Icons.format_align_center, 'وسط'),
                ('left', Icons.format_align_left, 'يسار'),
                ('justify', Icons.format_align_justify, 'ضبط'),
              ])
                _button(a.$2, a.$3, () => _change(() => e['align'] = a.$1),
                    active: e['align'] == a.$1),
              _button(Icons.density_small, 'تقارب',
                  () => step('spacing', -0.1, 1, 3)),
              _button(Icons.density_large, 'تباعد',
                  () => step('spacing', 0.1, 1, 3)),
              toggle(Icons.wrap_text, 'التفاف', 'wrap'),
            ],
            if (type == 'image') ...[
              _button(Icons.swap_horiz, 'استبدال', () => _replaceImage(e)),
              _button(Icons.crop, 'قص وفلاتر', () => _cropImage(e)),
              _button(
                  Icons.fit_screen,
                  e['fit'] == 'cover' ? 'ملء' : 'احتواء',
                  () => _change(() =>
                      e['fit'] = e['fit'] == 'cover' ? 'contain' : 'cover')),
            ],
            if (type == 'rect' || type == 'circle')
              toggle(Icons.format_color_fill, 'تعبئة', 'filled'),
            if (type != 'text' && type != 'image') ...[
              _button(Icons.remove, 'أرفع', () => step('thickness', -1, 1, 30)),
              _button(Icons.add, 'أسمك', () => step('thickness', 1, 1, 30)),
            ],
            _button(Icons.copy, 'نسخ', () {
              _change(() {
                final copy = jsonDecode(jsonEncode(e)) as Json;
                copy['x'] = _n(e, 'x') + 15;
                copy['y'] = _n(e, 'y') + 15;
                _items.add(copy);
                _sel = copy;
              });
            }),
            _button(Icons.delete, 'حذف', () => _delete(e)),
          ],
        ),
        if (type != 'image') _circles(e, 'color'),
        if (type == 'text') _circles(e, 'bg'),
      ],
    );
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

  Widget _pageTab() {
    return ListView(
      padding: const EdgeInsets.all(6),
      children: [
        Wrap(
          spacing: 6,
          alignment: WrapAlignment.center,
          children: [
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
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _button(
                Icons.chevron_right,
                'السابقة',
                _page == 0
                    ? null
                    : () => setState(() {
                          _page--;
                          _sel = null;
                        })),
            Text('${_page + 1} / ${_pages.length}'),
            _button(
                Icons.chevron_left,
                'التالية',
                _page >= _pages.length - 1
                    ? null
                    : () => setState(() {
                          _page++;
                          _sel = null;
                        })),
            _button(Icons.add, 'صفحة', () {
              _change(() {
                _pages.add(<dynamic>[]);
                _page = _pages.length - 1;
                _sel = null;
              });
            }),
            _button(
                Icons.delete_forever,
                'حذف',
                _pages.length == 1
                    ? null
                    : () => _change(() {
                          _pages.removeAt(_page);
                          _page = min(_page, _pages.length - 1);
                          _sel = null;
                        })),
          ],
        ),
      ],
    );
  }

  Widget _layers() {
    const names = {
      'text': 'نص',
      'image': 'صورة',
      'rect': 'مستطيل',
      'circle': 'دائرة',
      'line': 'خط',
      'draw': 'رسم',
    };
    void move(int from, int to) {
      if (to < 0 || to >= _items.length) return;
      _change(() => _items.insert(to, _items.removeAt(from)));
    }

    return ListView(
      children: [
        for (var i = _items.length - 1; i >= 0; i--)
          ListTile(
            dense: true,
            selected: identical(_sel, _items[i]),
            title: Text(
              (_items[i] as Json)['type'] == 'text'
                  ? (_items[i] as Json)['text'] as String
                  : names[(_items[i] as Json)['type']]!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => setState(() {
              _sel = _items[i] as Json;
              _tool = 'select';
            }),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                    icon: const Icon(Icons.arrow_upward),
                    onPressed: () => move(i, i + 1)),
                IconButton(
                    icon: const Icon(Icons.arrow_downward),
                    onPressed: () => move(i, i - 1)),
                IconButton(
                    icon: const Icon(Icons.delete),
                    onPressed: () => _delete(_items[i] as Json)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _panel() {
    const tabs = {'props': 'الخصائص', 'page': 'الصفحة', 'layers': 'الطبقات'};
    return Container(
      height: 210,
      color: const Color(0xFF151A22),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final t in tabs.entries)
                Padding(
                  padding: const EdgeInsets.all(3),
                  child: ChoiceChip(
                    label: Text(t.value),
                    selected: _tab == t.key,
                    onSelected: (_) => setState(() => _tab = t.key),
                  ),
                ),
            ],
          ),
          Expanded(
            child: _tab == 'page'
                ? _pageTab()
                : _tab == 'layers'
                    ? _layers()
                    : _properties(),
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
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            Expanded(
              child: Row(
                textDirection: TextDirection.ltr,
                children: [
                  _rail(),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        _view = box.biggest;
                        return InteractiveViewer(
                          transformationController: _zoom,
                          maxScale: 6,
                          panEnabled: _tool != 'draw',
                          scaleEnabled: _tool != 'draw',
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: FittedBox(child: _pageView()),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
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

// يرصّ الكلمات سطراً سطراً ويتجنب مستطيلات الصور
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

  // الكلمات اللاتينية المتتالية تبقى معاً حتى لا ينعكس ترتيبها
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
    segments.sort((a, b) => b.$2.compareTo(a.$2)); // من اليمين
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
        if (y + lineHeight > size.height + 1) {
          if (showOverflow) {
            canvas.drawCircle(Offset(10, size.height - 10), 7,
                Paint()..color = Colors.red);
          }
          return;
        }
        for (final s in _segments(y, size.width)) {
          final width = s.$2 - s.$1;
          if (width < fontSize * 2) continue;
          final first = i;
          var used = 0.0;
          while (i < words.length) {
            final next = used + (i == first ? 0 : space) + words[i].width;
            if (next > width) break;
            used = next;
            i++;
          }
          // كلمة أطول من السطر كله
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

class _ShapePaint extends CustomPainter {
  _ShapePaint(this.e);
  final Json e;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Color(e['color'] as int)
      ..strokeWidth = _n(e, 'thickness')
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = e['filled'] == true ? PaintingStyle.fill : PaintingStyle.stroke;
    switch (e['type']) {
      case 'rect':
        canvas.drawRect(Offset.zero & size, paint);
      case 'circle':
        canvas.drawOval(Offset.zero & size, paint);
      case 'line':
        canvas.drawLine(Offset(0, size.height / 2),
            Offset(size.width, size.height / 2), paint);
      case 'draw':
        final v = e['points'] as List<dynamic>;
        final path = Path()
          ..moveTo((v[0] as num) * size.width, (v[1] as num) * size.height);
        for (var i = 2; i < v.length; i += 2) {
          path.lineTo(
              (v[i] as num) * size.width, (v[i + 1] as num) * size.height);
        }
        canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(_ShapePaint old) => true;
}

class _GridPaint extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0x332196F3)
      ..strokeWidth = 0.5;
    for (var x = 0.0; x <= size.width; x += 20) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y <= size.height; y += 20) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPaint old) => false;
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
