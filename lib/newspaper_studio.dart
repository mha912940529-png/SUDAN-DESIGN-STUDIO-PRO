import 'dart:convert';
import 'dart:io';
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
import 'tools_data.dart';

typedef Json = Map<String, dynamic>;

Json _cell() => <String, dynamic>{
      'flex': 1,
      'title': '',
      'text': '',
      'image': null,
      'font': 'Amiri',
      'size': 14.0,
      'bold': true,
      'align': 'right',
      'color': 0xFF000000,
      'bg': 0xFFFFFFFF,
    };

Json _newPage(int columns, int rows) => <String, dynamic>{
      'rows': <dynamic>[
        for (var r = 0; r < rows; r++)
          <String, dynamic>{
            'h': 1.0,
            'cells': <dynamic>[for (var c = 0; c < columns; c++) _cell()],
          },
      ],
    };

Json _newDoc() => <String, dynamic>{
      'name': 'اسم الصحيفة',
      'day': 'الثلاثاء',
      'date': '22 ديسمبر 2026م',
      'hijri': '13 رجب 1448هـ',
      'issue': '1',
      'page': '1',
      'section': 'محاكم',
      'banner': 'اعلانات محاكم',
      'accent': 0xFF1ABC9C,
      'pages': <dynamic>[_newPage(3, 3)],
    };

class NewspaperStudio extends StatefulWidget {
  const NewspaperStudio({super.key});

  @override
  State<NewspaperStudio> createState() => _NewspaperStudioState();
}

class _NewspaperStudioState extends State<NewspaperStudio> {
  static const _key = 'news_draft';
  final _canvas = GlobalKey();
  final _undo = <String>[];
  final _redo = <String>[];
  Json _doc = _newDoc();
  bool _ready = false;
  bool _paintBackground = false;
  int _page = 0;
  int? _r;
  int? _c;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_key);
      if (saved != null) _doc = jsonDecode(saved) as Json;
    } catch (e) {
      debugPrint('Draft load failed: $e');
    }
    if (!mounted) return;
    setState(() => _ready = true);
    _waitFonts();
  }

  // يعيد قياس النص بعد اكتمال تحميل الخط
  Future<void> _waitFonts() async {
    await WidgetsBinding.instance.endOfFrame;
    try {
      await GoogleFonts.pendingFonts();
    } catch (_) {}
    if (mounted) setState(() {});
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(_doc));
  }

  void _change(VoidCallback fn) {
    _undo.add(jsonEncode(_doc));
    if (_undo.length > 40) _undo.removeAt(0);
    _redo.clear();
    setState(fn);
    _persist();
  }

  void _travel(List<String> from, List<String> to) {
    to.add(jsonEncode(_doc));
    setState(() {
      _doc = jsonDecode(from.removeLast()) as Json;
      if (_page >= _pages.length) _page = _pages.length - 1;
      _r = _c = null;
    });
    _persist();
  }

  List<dynamic> get _pages => _doc['pages'] as List<dynamic>;
  List<dynamic> get _rows => (_pages[_page] as Json)['rows'] as List<dynamic>;
  List<dynamic> _cells(int r) => (_rows[r] as Json)['cells'] as List<dynamic>;
  Json? get _selected => _r == null ? null : _cells(_r!)[_c!] as Json;
  String _d(String k) => _doc[k] as String;
  Color get _accent => Color(_doc['accent'] as int);

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  // ينفذ الأمر على الخانة المحددة
  void _onCell(void Function(Json) fn) {
    final cell = _selected;
    if (cell == null) {
      _message('المس خانة في الصفحة أولاً');
      return;
    }
    _change(() => fn(cell));
  }

  Future<String?> _ask(String title, String initial) {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(
            controller: controller, minLines: 2, maxLines: 10, autofocus: true),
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

  Future<void> _editText(String key, String label) async {
    final cell = _selected;
    if (cell == null) {
      _message('المس خانة في الصفحة أولاً');
      return;
    }
    final value = await _ask(label, cell[key] as String);
    if (value != null) {
      _change(() => cell[key] = value);
      _waitFonts();
    }
  }

  Future<void> _editHeader() async {
    const labels = {
      'name': 'اسم الصحيفة',
      'day': 'اليوم',
      'date': 'التاريخ الميلادي',
      'hijri': 'التاريخ الهجري',
      'issue': 'رقم العدد',
      'page': 'رقم أول صفحة',
      'section': 'القسم',
      'banner': 'شريط القسم (فارغ = بدون)',
    };
    final fields = {
      for (final k in labels.keys) k: TextEditingController(text: _d(k)),
    };
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('الترويسة'),
        content: SingleChildScrollView(
          child: Column(
            children: [
              for (final e in labels.entries)
                TextField(
                  controller: fields[e.key],
                  decoration: InputDecoration(labelText: e.value),
                ),
            ],
          ),
        ),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('موافق')),
        ],
      ),
    );
    if (ok == true) {
      _change(() {
        for (final e in fields.entries) {
          _doc[e.key] = e.value.text;
        }
      });
    }
  }

  Future<void> _font() async {
    final cell = _selected;
    if (cell == null) {
      _message('المس خانة في الصفحة أولاً');
      return;
    }
    final font = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => ListView.builder(
        itemCount: FontManager.all.length,
        itemBuilder: (ctx, i) {
          final name = FontManager.all[i];
          return ListTile(
            title: Text('محكمة أمدرمان - $name',
                style: FontManager.style(name, const TextStyle(fontSize: 18))),
            trailing: name == cell['font']
                ? const Icon(Icons.check_circle, color: Colors.green)
                : null,
            onTap: () => Navigator.pop(ctx, name),
          );
        },
      ),
    );
    if (font != null) {
      _change(() => cell['font'] = font);
      _waitFonts();
    }
  }

  Future<void> _image() async {
    final cell = _selected;
    if (cell == null) {
      _message('المس خانة في الصفحة أولاً');
      return;
    }
    final path = await BackgroundManager.fromGallery();
    if (path != null) _change(() => cell['image'] = path);
  }

  Future<void> _layout() async {
    final choice = await showModalBottomSheet<(int, int)>(
      context: context,
      builder: (ctx) => GridView.count(
        crossAxisCount: 3,
        padding: const EdgeInsets.all(16),
        children: [
          for (final rows in [1, 2, 3, 4])
            for (final cols in [1, 2, 3])
              InkWell(
                onTap: () => Navigator.pop(ctx, (cols, rows)),
                child: Container(
                  margin: const EdgeInsets.all(8),
                  color: Colors.white,
                  padding: const EdgeInsets.all(4),
                  child: Column(
                    children: [
                      for (var r = 0; r < rows; r++)
                        Expanded(
                          child: Row(
                            children: [
                              for (var c = 0; c < cols; c++)
                                Expanded(
                                  child: Container(
                                    margin: const EdgeInsets.all(2),
                                    color: Colors.blueGrey,
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
    if (choice != null) {
      _change(() {
        _pages[_page] = _newPage(choice.$1, choice.$2);
        _r = _c = null;
      });
    }
  }

  void _merge() {
    if (_r == null || _c! >= _cells(_r!).length - 1) {
      _message('حدد خانة بعدها خانة في نفس الصف');
      return;
    }
    _change(() {
      final cells = _cells(_r!);
      final a = cells[_c!] as Json;
      final b = cells.removeAt(_c! + 1) as Json;
      a['flex'] = (a['flex'] as int) + (b['flex'] as int);
      a['text'] = [a['text'], b['text']].where((t) => t != '').join('\n');
    });
  }

  void _split() {
    if (_r == null) {
      _message('المس خانة في الصفحة أولاً');
      return;
    }
    final cells = _cells(_r!);
    final cell = _selected!;
    if (cell['flex'] == 1 && cells.length >= 4) return;
    _change(() {
      if ((cell['flex'] as int) > 1) cell['flex'] = (cell['flex'] as int) - 1;
      cells.insert(_c! + 1, _cell());
    });
  }

  void _addRow() => _change(() {
        final at = _r == null ? _rows.length : _r! + 1;
        _rows.insert(at, <String, dynamic>{
          'h': 1.0,
          'cells': <dynamic>[_cell(), _cell(), _cell()],
        });
      });

  void _deleteRow() {
    if (_r == null || _rows.length == 1) {
      _message('حدد صفاً، ولازم يبقى صف واحد');
      return;
    }
    _change(() {
      _rows.removeAt(_r!);
      _r = _c = null;
    });
  }

  void _height(double step) {
    if (_r == null) {
      _message('المس خانة في الصفحة أولاً');
      return;
    }
    _change(() {
      final row = _rows[_r!] as Json;
      row['h'] =
          ((row['h'] as num).toDouble() + step).clamp(0.2, 4.0).toDouble();
    });
  }

  void _size(double step) => _onCell((c) => c['size'] =
      ((c['size'] as num).toDouble() + step).clamp(6.0, 60.0).toDouble());

  Future<Uint8List> _capture() async {
    final paths = [
      for (var r = 0; r < _rows.length; r++)
        for (final c in _cells(r))
          if ((c as Json)['image'] != null) c['image'] as String,
    ];
    for (final path in paths) {
      await precacheImage(FileImage(File(path)), context);
    }
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        _canvas.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 4);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }

  Future<void> _export(String kind) async {
    final current = _page;
    setState(() => _r = _c = null);
    try {
      if (kind == 'png') {
        await FilePicker.platform
            .saveFile(fileName: 'page_${_page + 1}.png', bytes: await _capture());
      } else {
        final pdf = pw.Document();
        for (var i = 0; i < _pages.length; i++) {
          setState(() => _page = i);
          final png = await _capture();
          pdf.addPage(pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Center(
              child: pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.contain),
            ),
          ));
        }
        await Printing.sharePdf(
            bytes: await pdf.save(), filename: 'newspaper.pdf');
      }
    } catch (e) {
      _message('فشل التصدير: $e');
    }
    if (mounted) setState(() => _page = current);
  }

  Widget _label(String text,
          {double size = 11, Color color = Colors.black, String font = 'Cairo'}) =>
      Text(
        text,
        textScaler: TextScaler.noScaling,
        textAlign: TextAlign.center,
        style: FontManager.style(
          font,
          TextStyle(
              fontSize: size,
              color: color,
              height: 1.2,
              fontWeight: FontWeight.w700),
        ),
      );

  Widget _header() {
    final number = (int.tryParse(_d('page')) ?? 1) + _page;
    return GestureDetector(
      onTap: _editHeader,
      child: SizedBox(
        height: 66,
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: FittedBox(
                child: _label(_d('name'),
                    size: 30,
                    color: const Color(0xFFC0392B),
                    font: 'Aref Ruqaa'),
              ),
            ),
            Expanded(
              flex: 5,
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                padding: const EdgeInsets.all(3),
                color: _accent,
                child: FittedBox(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _label(_d('day'), size: 24, color: Colors.white),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        color: Colors.white,
                        child: Column(
                          children: [
                            _label(_d('date')),
                            _label(_d('hijri')),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: FittedBox(
                child: Column(
                  children: [
                    _label('رقم العدد ${_d('issue')}'),
                    _label(_d('section'), size: 16, color: _accent),
                  ],
                ),
              ),
            ),
            Expanded(
              child: FittedBox(child: _label('$number', size: 30)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fitted(Json cell) {
    final title = cell['title'] as String;
    final body = cell['text'] as String;
    final font = cell['font'] as String;
    final color = Color(cell['color'] as int);
    final align = {
      'right': TextAlign.right,
      'center': TextAlign.center,
      'justify': TextAlign.justify,
    }[cell['align']]!;

    return LayoutBuilder(
      builder: (context, box) {
        TextSpan span(double size) => TextSpan(
              children: [
                if (title.isNotEmpty)
                  TextSpan(
                    text: '$title${body.isEmpty ? '' : '\n'}',
                    style: FontManager.style(
                      font,
                      TextStyle(
                          fontSize: size * 1.35,
                          height: 1.3,
                          color: color,
                          fontWeight: FontWeight.w900),
                    ),
                  ),
                TextSpan(
                  text: body,
                  style: FontManager.style(
                    font,
                    TextStyle(
                        fontSize: size,
                        height: 1.35,
                        color: color,
                        fontWeight: cell['bold'] == true
                            ? FontWeight.w700
                            : FontWeight.w400),
                  ),
                ),
              ],
            );

        var low = 3.0;
        var high = (cell['size'] as num).toDouble();
        bool fits(double size) {
          final painter = TextPainter(
            text: span(size),
            textAlign: align,
            textDirection: TextDirection.rtl,
          )..layout(maxWidth: box.maxWidth);
          final ok = painter.height <= box.maxHeight;
          painter.dispose();
          return ok;
        }

        if (!fits(high)) {
          for (var i = 0; i < 8; i++) {
            final mid = (low + high) / 2;
            if (fits(mid)) {
              low = mid;
            } else {
              high = mid;
            }
          }
          high = low;
        }
        return ClipRect(
          child: SizedBox.expand(
            child: Text.rich(span(high),
                textAlign: align, textScaler: TextScaler.noScaling),
          ),
        );
      },
    );
  }

  Widget _cellView(int r, int c) {
    final cell = _cells(r)[c] as Json;
    final selected = _r == r && _c == c;
    final image = cell['image'] as String?;
    final hasText = cell['title'] != '' || cell['text'] != '';
    return Expanded(
      flex: cell['flex'] as int,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() {
          _r = r;
          _c = c;
        }),
        onDoubleTap: () {
          setState(() {
            _r = r;
            _c = c;
          });
          _editText('text', 'نص الخبر أو الإعلان');
        },
        child: Container(
          decoration: BoxDecoration(
            color: Color(cell['bg'] as int),
            border: Border.all(color: Colors.black, width: 0.6),
          ),
          foregroundDecoration: selected
              ? BoxDecoration(border: Border.all(color: Colors.blue, width: 3))
              : null,
          padding: const EdgeInsets.all(4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (image != null)
                Expanded(
                  child: Image.file(
                    File(image),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) =>
                        const Icon(Icons.broken_image, color: Colors.grey),
                  ),
                ),
              if (hasText || image == null) Expanded(child: _fitted(cell)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheet() {
    final banner = _d('banner');
    return Container(
      width: a4.w,
      height: a4.h,
      color: Colors.white,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(),
          Container(height: 2, color: Colors.black),
          if (banner.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 6),
              height: 22,
              color: Colors.black,
              child: FittedBox(
                child: _label('  ${List.filled(6, banner).join('   ')}  ',
                    size: 14, color: Colors.white),
              ),
            ),
          const SizedBox(height: 4),
          for (var r = 0; r < _rows.length; r++)
            Expanded(
              flex: (((_rows[r] as Json)['h'] as num) * 100).round(),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var c = 0; c < _cells(r).length; c++) _cellView(r, c),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _colors() {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          Padding(
            padding: const EdgeInsets.all(4),
            child: ChoiceChip(
              label: Text(_paintBackground ? 'الخلفية' : 'النص'),
              selected: _paintBackground,
              onSelected: (v) => setState(() => _paintBackground = v),
            ),
          ),
          for (final color in palette)
            InkWell(
              onTap: () {
                final cell = _selected;
                _change(() {
                  if (cell == null) {
                    _doc['accent'] = color;
                  } else {
                    cell[_paintBackground ? 'bg' : 'color'] = color;
                  }
                });
              },
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: Colors.white54,
                  child:
                      CircleAvatar(radius: 15, backgroundColor: Color(color)),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tools() {
    final tools = <(IconData, String, VoidCallback)>[
      (Icons.edit_note, 'النص', () => _editText('text', 'نص الخبر أو الإعلان')),
      (Icons.title, 'العنوان', () => _editText('title', 'العنوان')),
      (Icons.web, 'الترويسة', _editHeader),
      (Icons.grid_view, 'التقسيم', _layout),
      (Icons.add_photo_alternate, 'صورة', _image),
      (Icons.hide_image, 'إزالة صورة', () => _onCell((c) => c['image'] = null)),
      (Icons.font_download, 'الخط', _font),
      (Icons.format_bold, 'سميك',
          () => _onCell((c) => c['bold'] = c['bold'] != true)),
      (Icons.text_increase, 'تكبير', () => _size(1)),
      (Icons.text_decrease, 'تصغير', () => _size(-1)),
      (Icons.format_align_right, 'يمين',
          () => _onCell((c) => c['align'] = 'right')),
      (Icons.format_align_center, 'توسيط',
          () => _onCell((c) => c['align'] = 'center')),
      (Icons.format_align_justify, 'ضبط',
          () => _onCell((c) => c['align'] = 'justify')),
      (Icons.call_merge, 'دمج', _merge),
      (Icons.vertical_split, 'شطر', _split),
      (Icons.table_rows, 'صف جديد', _addRow),
      (Icons.remove_circle_outline, 'حذف صف', _deleteRow),
      (Icons.expand, 'أطول', () => _height(0.15)),
      (Icons.compress, 'أقصر', () => _height(-0.15)),
      (Icons.delete, 'مسح الخانة', () => _onCell((c) {
            c['title'] = '';
            c['text'] = '';
            c['image'] = null;
          })),
    ];
    return SizedBox(
      height: 124,
      child: GridView.count(
        scrollDirection: Axis.horizontal,
        crossAxisCount: 2,
        childAspectRatio: 0.9,
        children: [
          for (final t in tools)
            InkWell(
              onTap: t.$3,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(t.$1),
                  const SizedBox(height: 2),
                  Text(t.$2,
                      style: const TextStyle(fontSize: 10), maxLines: 1),
                ],
              ),
            ),
        ],
      ),
    );
  }

  void _goPage(int i) => setState(() {
        _page = i;
        _r = _c = null;
      });

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text('${_page + 1}/${_pages.length}'),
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
            tooltip: 'صفحة جديدة',
            icon: const Icon(Icons.note_add),
            onPressed: () => _change(() {
              _pages.add(_newPage(3, 3));
              _page = _pages.length - 1;
              _r = _c = null;
            }),
          ),
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'prev' && _page > 0) _goPage(_page - 1);
              if (v == 'next' && _page < _pages.length - 1) _goPage(_page + 1);
              if (v == 'remove' && _pages.length > 1) {
                _change(() {
                  _pages.removeAt(_page);
                  if (_page >= _pages.length) _page--;
                  _r = _c = null;
                });
              }
              if (v == 'new') {
                _change(() {
                  _doc = _newDoc();
                  _page = 0;
                  _r = _c = null;
                });
              }
              if (v == 'png' || v == 'pdf') _export(v);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'prev', child: Text('الصفحة السابقة')),
              PopupMenuItem(value: 'next', child: Text('الصفحة التالية')),
              PopupMenuItem(value: 'remove', child: Text('حذف الصفحة')),
              PopupMenuItem(value: 'new', child: Text('عدد جديد')),
              PopupMenuItem(value: 'png', child: Text('تصدير الصفحة PNG')),
              PopupMenuItem(value: 'pdf', child: Text('تصدير العدد PDF')),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: InteractiveViewer(
                maxScale: 6,
                child: Center(
                  child: FittedBox(
                    child: RepaintBoundary(key: _canvas, child: _sheet()),
                  ),
                ),
              ),
            ),
            _colors(),
            _tools(),
          ],
        ),
      ),
    );
  }
}
