import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_backgrounds.dart';
import 'background_manager.dart';
import 'contour.dart';
import 'emoji_keyboard.dart';
import 'font_manager.dart';
import 'newspaper_model.dart';
import 'newspaper_painters.dart';
import 'photo_studio.dart';
import 'project_storage.dart';
import 'shapes.dart';
import 'tools_data.dart';

const _bg = Color(0xFF0B1020);
const _panel = Color(0xFF151C30);
const _blue = Color(0xFF1E6BFF);

Uint8List _toJpg(Uint8List png) =>
    img.encodeJpg(img.decodePng(png)!, quality: 92);

class NewspaperStudio extends StatefulWidget {
  const NewspaperStudio({super.key, this.template});
  // مشروع قالب جاهز يفتح بدل المسودة
  final String? template;

  @override
  State<NewspaperStudio> createState() => _NewspaperStudioState();
}

class _NewspaperStudioState extends State<NewspaperStudio> {
  String _group = 'إدراج';
  bool _showPanel = false;
  bool _thumbs = false;
  bool _clear = false;
  static const draftKey = 'paper_draft';
  static const prefix = 'paper_doc_';

  final _canvas = GlobalKey();
  final _zoom = TransformationController();
  final _stroke = <Offset>[];
  NewsDoc _doc = NewsDoc();
  Json? _sel;
  String? _name;
  String _tab = 'general';
  bool _drawing = false;
  bool _grid = false;
  bool _ready = false;
  int _guides = 0;
  Size _view = Size.zero;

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

  // ───── الحالة والحفظ التلقائي ─────

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      var saved = prefs.getString(draftKey);
      final template = widget.template;
      if (template != null) {
        // المسودة السابقة تُحفظ باسم حتى لا تضيع
        final old = NewsDoc();
        if (saved != null) old.load(saved);
        if (old.pages.any((page) => (page as List).isNotEmpty)) {
          final stamp = DateTime.now().toString().substring(0, 19);
          await prefs.setString('${prefix}مسودة $stamp', saved!);
        }
        saved = template;
        await prefs.setString(draftKey, template);
      }
      if (saved != null) {
        _doc.load(saved);
        _doc = NewsDoc(_doc.data);
      }
    } catch (e) {
      debugPrint('Draft load failed: $e');
    }
    if (mounted) setState(() => _ready = true);
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(draftKey, _doc.encode());
  }

  // عملية تتكفل بحفظ خطوة التراجع بنفسها
  void _apply(VoidCallback fn) {
    setState(fn);
    _persist();
  }

  // تعديل مباشر: يحفظ خطوة التراجع أولاً
  void _change(VoidCallback fn) => _apply(() {
        _doc.checkpoint();
        fn();
      });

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
        scrollable: true,
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: lines,
          maxLines: lines == 1 ? 1 : 6,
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

  Future<T?> _menu<T>(String title, List<(IconData, String, T)> options) {
    return showDialog<T>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(title),
        children: [
          for (final o in options)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, o.$3),
              child: Row(
                children: [
                  Icon(o.$1),
                  const SizedBox(width: 12),
                  Text(o.$2),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ───── إضافة العناصر ─────

  void _insert(List<Json> elements) => _apply(() {
        _doc.addAll(elements);
        _sel = elements.last;
        _drawing = false;
        _tab = elements.last['type'] == 'text' ? 'text' : 'general';
      });

  Future<void> _addText() async {
    final text = await _ask('اكتب أو الصق النص', '', 3);
    if (text == null || text.isEmpty) return;
    final element = textBox(pageMargin, _doc.h * 0.3, _doc.contentWidth,
        min(260, _doc.h * 0.5), text);
    _insert([element]);
    await _offerPour(element);
  }

  // النص أطول من المربع: نعرض توزيعه على صفحات جديدة
  Future<void> _offerPour(Json e) async {
    if (fittedWords(e, _doc.items) >= countWords(e['text'] as String)) return;
    final yes = await _menu('النص أطول من المساحة', [
      (Icons.auto_stories, 'أكمل الباقي في صفحات جديدة', true),
      (Icons.edit, 'أتركه وأعدّل بنفسي', false),
    ]);
    if (yes == true) _pour(e);
  }

  void _pour(Json e) {
    var added = 0;
    _apply(() => added = _doc.pour(e, fittedWords));
    if (added > 0) _message('أضيفت $added صفحة لبقية النص');
  }

  Future<void> _titles() async {
    final kind = await _menu('عناوين ومانشيتات', [
      (Icons.title, 'مانشيت رئيسي', 'main'),
      (Icons.short_text, 'عنوان فرعي', 'sub'),
      (Icons.newspaper, 'ترويسة الصحيفة', 'masthead'),
      (Icons.view_day, 'شريط قسم', 'section'),
      (Icons.gavel, 'إعلان محكمة', 'court'),
    ]);
    if (kind == 'masthead') return _masthead();
    if (kind == 'section') return _sectionBar();
    if (kind == 'court') return _courtNotice();
    if (kind == null) return;
    final main = kind == 'main';
    final text = await _ask(main ? 'المانشيت' : 'العنوان الفرعي');
    if (text == null || text.isEmpty) return;
    final size = main ? 34.0 : 20.0;
    _insert([
      textBox(pageMargin, _doc.h * 0.2, _doc.contentWidth, size * 2, text,
          size: size,
          font: 'Cairo',
          bold: true,
          align: 'center',
          color: main ? 0xFFC0392B : 0xFF000000),
    ]);
  }

  Future<void> _masthead() async {
    final name = await _ask('اسم الصحيفة', 'فجر السودان');
    if (name == null || name.isEmpty || !mounted) return;
    final date = await _ask(
        'اليوم والتاريخ', 'الثلاثاء 22 ديسمبر 2026م - العدد 1');
    if (date == null) return;
    final cw = _doc.contentWidth;
    const m = pageMargin;
    _insert([
      textBox(m, m, cw, 66, name,
          size: 40,
          font: 'Aref Ruqaa',
          bold: true,
          align: 'center',
          color: 0xFFC0392B),
      shapeBox('rect', m, m + 68, cw, 24, 0xFF007A3D),
      textBox(m, m + 69, cw, 22, date,
          size: 12,
          font: 'Cairo',
          bold: true,
          align: 'center',
          color: 0xFFFFFFFF),
      shapeBox('double_line', m, m + 94, cw, 12, 0xFF000000),
    ]);
  }

  Future<void> _sectionBar() async {
    final title = await _ask('عنوان القسم', 'اعلانات محاكم');
    if (title == null || title.isEmpty) return;
    final top = _doc.h * 0.16;
    _insert([
      shapeBox('rect', pageMargin, top, _doc.contentWidth, 26, 0xFF000000),
      textBox(pageMargin, top + 2, _doc.contentWidth, 24, title,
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
        5);
    if (text == null || text.isEmpty) return;
    final width = (_doc.contentWidth - 16) / 3;
    final x = _doc.w - pageMargin - width;
    _insert([
      shapeBox('rect', x, _doc.h * 0.3, width, 260, 0xFF000000,
          filled: false, thickness: 1),
      textBox(x + 5, _doc.h * 0.3 + 5, width - 10, 250, text,
          size: 11, bold: true, align: 'right'),
    ]);
  }

  Future<void> _columns() async {
    final count = await _menu('إنشاء الأعمدة', [
      (Icons.view_column, 'عمودين', 2),
      (Icons.view_week, 'ثلاثة أعمدة', 3),
      (Icons.calendar_view_week, 'أربعة أعمدة', 4),
      (Icons.view_column, 'خمسة أعمدة', 5),
      (Icons.view_week, 'ستة أعمدة', 6),
    ]);
    if (count == null) return;
    // إذا كان مربع نص محدداً يقسم على الأعمدة مباشرة
    final selected = _sel;
    if (selected != null && selected['type'] == 'text') {
      _change(() {
        selected['columns'] = count;
        selected['rule'] = true;
      });
      return _offerPour(selected);
    }
    final text = await _ask('الصق النص ليتوزع على $count أعمدة', '', 4);
    if (text == null || text.trim().isEmpty) return;
    final top = _doc.h * 0.3;
    final element = textBox(
        pageMargin, top, _doc.contentWidth, _doc.h - top - pageMargin, text,
        size: 12)
      ..['columns'] = count
      ..['rule'] = true;
    _insert([element]);
    await _offerPour(element);
  }

  Future<void> _images() async {
    final caption = await _menu('إضافة الصور', [
      (Icons.image, 'صورة', false),
      (Icons.subtitles, 'صورة بتعليق', true),
    ]);
    if (caption == null) return;
    final path = await BackgroundManager.fromGallery();
    if (path == null) return;
    final image = await decodeImageFromList(await File(path).readAsBytes());
    final w = _doc.w * 0.45;
    final h = min(w * image.height / image.width, _doc.h * 0.6);
    image.dispose();
    if (!mounted) return;
    final text = caption ? await _ask('تعليق الصورة') : null;
    final x = (_doc.w - w) / 2;
    final y = (_doc.h - h) / 2;
    _insert([
      if (text != null && text.isNotEmpty)
        textBox(x, y + h + 2, w, 22, text,
            size: 11, bold: true, align: 'center'),
      box('image', x, y, w, h, {'path': path, 'fit': 'cover'}),
    ]);
  }

  Future<void> _crop() async {
    final e = _sel;
    if (e == null || e['type'] != 'image') {
      _message('حدد صورة أولاً');
      return;
    }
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
      e['h'] = num_(e, 'w') * result.h / result.w;
    });
  }

  Future<void> _addShape(String shape) async {
    final line = isLineShape(shape);
    final w = line ? _doc.contentWidth : 120.0;
    final h = line ? 24.0 : 120.0;
    _insert([
      shapeBox(shape, (_doc.w - w) / 2, (_doc.h - h) / 2, w, h, 0xFF000000,
          thickness: line ? 3 : 2),
    ]);
  }

  Future<void> _shapes() async {
    final shape = await pickShape(context);
    if (shape != null) await _addShape(shape);
  }

  Future<void> _lines() async {
    final shape = await _menu('الخطوط والفواصل', [
      for (final e in shapeGroups['الخطوط']!.entries)
        (Icons.horizontal_rule, e.value, e.key),
    ]);
    if (shape != null) await _addShape(shape);
  }

  Future<void> _frames() async {
    final frame = await pickFrame(context);
    if (frame == null) return;
    _insert([
      box('frame', pageMargin, pageMargin, _doc.contentWidth,
          _doc.h - pageMargin * 2, {'frame': frame, 'thickness': 6.0}),
    ]);
  }

  Future<void> _backdrops() async {
    final design = await pickAdBackground(context);
    if (design == null || !mounted) return;
    final full = await _menu('استخدام الخلفية', [
      (Icons.crop_square, 'مساحة إعلان أحركها', false),
      (Icons.fit_screen, 'خلفية للصفحة كاملة', true),
    ]);
    if (full == null) return;
    final w = full ? _doc.w : _doc.contentWidth * 0.6;
    final h = full ? _doc.h : w * 0.75;
    final element = box(
        'backdrop', full ? 0 : (_doc.w - w) / 2, full ? 0 : (_doc.h - h) / 2, w, h, {
      'design': design,
      'color': adBackgrounds[design].$2,
      'color2': adBackgrounds[design].$3,
      // خلفية الصفحة مقفولة حتى لا تتحرك بالخطأ
      'locked': full,
    });
    _apply(() {
      _doc.addAll([element]);
      // خلفية الصفحة توضع تحت كل العناصر
      if (full) _doc.items.insert(0, _doc.items.removeLast());
      _sel = element;
      _tab = 'general';
      _drawing = false;
    });
  }

  Future<void> _emoji() async {
    final emoji = await pickEmoji(context);
    if (emoji == null) return;
    _insert([
      textBox((_doc.w - 60) / 2, _doc.h / 2, 60, 64, emoji,
          size: 40, align: 'center'),
    ]);
  }

  // ───── أوامر العنصر ─────

  void _delete(Json e) => _apply(() {
        _doc.remove(e);
        _sel = null;
      });

  void _order(int Function(int) to) {
    final e = _sel;
    if (e == null) {
      _message('حدد عنصراً أولاً');
      return;
    }
    _apply(() => _doc.order(e, to(_doc.items.indexOf(e))));
  }

  Future<void> _arrange() async {
    final e = _sel;
    if (e == null) {
      _message('حدد عنصراً أولاً');
      return;
    }
    final a = await _menu('ترتيب العناصر', [
      (Icons.flip_to_front, 'إلى المقدمة', 'front'),
      (Icons.arrow_upward, 'للأمام', 'up'),
      (Icons.arrow_downward, 'للخلف', 'down'),
      (Icons.flip_to_back, 'إلى الآخر', 'back'),
      (Icons.align_horizontal_right, 'محاذاة يمين', 'right'),
      (Icons.align_horizontal_center, 'توسيط أفقي', 'center'),
      (Icons.align_horizontal_left, 'محاذاة يسار', 'left'),
      (Icons.align_vertical_top, 'محاذاة أعلى', 'top'),
      (Icons.align_vertical_center, 'توسيط رأسي', 'middle'),
      (Icons.align_vertical_bottom, 'محاذاة أسفل', 'bottom'),
      (Icons.swap_horiz, 'عرض كامل', 'full'),
      (Icons.rotate_right, 'تدوير 15°', 'cw'),
      (Icons.rotate_left, 'تدوير عكسي 15°', 'ccw'),
    ]);
    if (a == null) return;
    switch (a) {
      case 'front':
        _order((_) => _doc.items.length - 1);
      case 'up':
        _order((i) => i + 1);
      case 'down':
        _order((i) => i - 1);
      case 'back':
        _order((_) => 0);
      default:
        _change(() {
          final w = num_(e, 'w');
          final h = num_(e, 'h');
          if (a == 'cw') e['angle'] = (num_(e, 'angle') + 15) % 360;
          if (a == 'ccw') e['angle'] = (num_(e, 'angle') - 15) % 360;
          if (a == 'right') e['x'] = _doc.w - pageMargin - w;
          if (a == 'center') e['x'] = (_doc.w - w) / 2;
          if (a == 'left') e['x'] = pageMargin;
          if (a == 'top') e['y'] = pageMargin;
          if (a == 'middle') e['y'] = (_doc.h - h) / 2;
          if (a == 'bottom') e['y'] = _doc.h - pageMargin - h;
          if (a == 'full') {
            e['x'] = pageMargin;
            e['w'] = _doc.contentWidth;
          }
        });
    }
  }

  void _lock() {
    final e = _sel;
    if (e == null) {
      _message('حدد عنصراً أولاً');
      return;
    }
    _change(() => e['locked'] = e['locked'] != true);
  }

  Future<int?> _pickColor() => showDialog<int>(
        context: context,
        builder: (ctx) => AlertDialog(
          scrollable: true,
          content: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in palette)
                InkWell(
                  onTap: () => Navigator.pop(ctx, c),
                  child: CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.white38,
                    child: CircleAvatar(radius: 16, backgroundColor: Color(c)),
                  ),
                ),
            ],
          ),
        ),
      );

  Future<void> _colors() async {
    final e = _sel;
    final target = await _menu('ألوان وخلفيات', [
      if (e != null && e['type'] != 'image')
        (Icons.palette, 'لون العنصر', 'color'),
      if (e != null && e['type'] == 'text')
        (Icons.format_color_fill, 'خلفية النص', 'bg'),
      (Icons.wallpaper, 'خلفية الصفحات', 'page'),
    ]);
    if (target == null) return;
    final color = await _pickColor();
    if (color == null) return;
    _change(() {
      if (target == 'page') {
        _doc.data['bg'] = color;
      } else {
        e![target] = color;
      }
    });
  }

  // ───── التكبير ─────

  void _zoomTo(double scale) {
    final s = scale.clamp(1.0, 6.0).toDouble();
    _zoom.value = Matrix4.identity()
      ..translate(_view.width / 2 * (1 - s), _view.height / 2 * (1 - s))
      ..scale(s);
  }

  void _zoomBy(double factor) =>
      _zoomTo(_zoom.value.getMaxScaleOnAxis() * factor);

  Future<void> _zoomMenu() async {
    final z = await _menu('تكبير وتصغير', [
      (Icons.zoom_in, 'تكبير', 1.4),
      (Icons.zoom_out, 'تصغير', 1 / 1.4),
      (Icons.fit_screen, 'مناسب للشاشة', 0.0),
    ]);
    if (z == null) return;
    z == 0 ? _zoomTo(1) : _zoomBy(z);
  }

  // ───── الملفات والتصدير ─────

  void _newProject() => _apply(() {
        _doc.load(NewsDoc().encode());
        _name = null;
        _sel = null;
      });

  Future<void> _save() async {
    _name ??= await _ask('اسم المشروع', 'جريدتي');
    if (_name == null || _name!.isEmpty) {
      _name = null;
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$prefix$_name', _doc.encode());
    _message('تم الحفظ: $_name');
  }

  Future<void> _open() async {
    final prefs = await SharedPreferences.getInstance();
    final keys =
        prefs.getKeys().where((k) => k.startsWith(prefix)).toList()..sort();
    if (keys.isEmpty) {
      _message('لا توجد مشاريع محفوظة');
      return;
    }
    if (!mounted) return;
    final key = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('فتح مشروع'),
        children: [
          for (final k in keys)
            ListTile(
              leading: const Icon(Icons.description),
              title: Text(k.substring(prefix.length)),
              onTap: () => Navigator.pop(ctx, k),
              trailing: IconButton(
                tooltip: 'حذف المشروع',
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
    _apply(() {
      _doc.load(prefs.getString(key)!);
      _name = key.substring(prefix.length);
      _sel = null;
    });
  }

  Future<Uint8List> _capture() async {
    for (final item in _doc.items) {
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

  // الصفحة بدون لون الخلفية
  Future<Uint8List> _captureClear() async {
    setState(() => _clear = true);
    try {
      return await _capture();
    } finally {
      if (mounted) setState(() => _clear = false);
    }
  }

  Future<Uint8List> _pdf() async {
    final current = _doc.page;
    final pdf = pw.Document();
    for (var i = 0; i < _doc.pages.length; i++) {
      setState(() {
        _doc.page = i;
        _sel = null;
      });
      final png = await _capture();
      pdf.addPage(pw.Page(
        pageFormat: PdfPageFormat(_doc.w, _doc.h),
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.fill),
      ));
    }
    if (mounted) setState(() => _doc.page = current);
    return pdf.save();
  }

  Future<void> _output(String kind) async {
    setState(() => _sel = null);
    try {
      if (kind == 'print') {
        final bytes = await _pdf();
        await Printing.layoutPdf(
            format: PdfPageFormat(_doc.w, _doc.h),
            onLayout: (_) async => bytes);
      } else if (kind == 'share') {
        await Printing.sharePdf(bytes: await _pdf(), filename: 'newspaper.pdf');
      } else if (kind == 'preview') {
        final bytes = await _pdf();
        if (!mounted) return;
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => Scaffold(
              appBar: AppBar(title: const Text('معاينة المستند')),
              body: PdfPreview(
                build: (_) async => bytes,
                canChangePageFormat: false,
                canChangeOrientation: false,
                canDebug: false,
              ),
            ),
          ),
        );
      } else {
        final bytes = kind == 'png0'
            ? await _captureClear()
            : kind == 'pdf'
            ? await _pdf()
            : kind == 'jpg'
                ? await compute(_toJpg, await _capture())
                : await _capture();
        final path = await FilePicker.platform
            .saveFile(
                fileName: 'newspaper.${kind == 'png0' ? 'png' : kind}',
                bytes: bytes);
        if (path != null) _message('تم حفظ الملف');
      }
    } catch (e) {
      _message('فشل: $e');
    }
  }

  Future<void> _export() async {
    final kind = await _menu('تصدير', [
      (Icons.picture_as_pdf, 'PDF كل الصفحات', 'pdf'),
      (Icons.image, 'PNG الصفحة الحالية', 'png'),
      (Icons.blur_on, 'PNG بخلفية شفافة', 'png0'),
      (Icons.photo, 'JPG الصفحة الحالية', 'jpg'),
    ]);
    if (kind != null) await _output(kind);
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
    _apply(() => _doc.setSize('مخصص', w, h));
  }

  Future<void> _pageSize() async {
    final name = await _menu('مقاس الصفحة', [
      for (final s in paperSizes.entries)
        (
          Icons.description,
          '${s.key}  (${s.value.$1.toInt()}×${s.value.$2.toInt()})',
          s.key
        ),
      (Icons.straighten, 'مخصص', 'custom'),
    ]);
    if (name == null) return;
    if (name == 'custom') return _customSize();
    _apply(() =>
        _doc.setSize(name, paperSizes[name]!.$1, paperSizes[name]!.$2));
  }

  void _cycleGuides() => setState(
      () => _guides = _guides == 0 ? 2 : (_guides == 6 ? 0 : _guides + 1));

  Future<void> _settings() async {
    final s = await _menu('إعدادات', [
      (Icons.aspect_ratio, 'مقاس الصفحة', 'size'),
      (Icons.grid_on, _grid ? 'إخفاء الشبكة' : 'إظهار الشبكة', 'grid'),
      (Icons.view_column, 'أدلة الأعمدة: $_guides', 'guides'),
    ]);
    if (s == 'size') await _pageSize();
    if (s == 'grid') setState(() => _grid = !_grid);
    if (s == 'guides') _cycleGuides();
  }

  // ───── مساحة التصميم ─────

  Widget _element(Json e) {
    final selected = identical(_sel, e);
    final locked = e['locked'] == true;
    double snap(double v) => _grid ? (v / 10).round() * 10.0 : v;
    void select() => setState(() => _sel = e);
    return Positioned(
      key: ObjectKey(e),
      left: snap(num_(e, 'x')),
      top: snap(num_(e, 'y')),
      width: max(1.0, num_(e, 'w')),
      height: max(1.0, num_(e, 'h')),
      child: GestureDetector(
        behavior: e['type'] == 'frame'
            ? HitTestBehavior.deferToChild
            : HitTestBehavior.opaque,
        onTap: select,
        onDoubleTap: e['type'] == 'text' ? () => _editText(e) : null,
        onPanStart: locked
            ? null
            : (_) {
                _doc.checkpoint();
                select();
              },
        onPanUpdate: locked
            ? null
            : (d) => setState(() {
                  e['x'] = num_(e, 'x') + d.delta.dx;
                  e['y'] = num_(e, 'y') + d.delta.dy;
                }),
        onPanEnd: locked ? null : (_) => _persist(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            elementContent(e, _doc.items, selected: selected),
          ],
        ),
      ),
    );
  }

  // مقياس عرض الصفحة على الشاشة ليبقى حجم المقابض مريحاً
  double get _viewScale {
    if (_view.isEmpty) return 1;
    return min((_view.width - 8) / (_doc.w + 16),
            (_view.height - 8) / (_doc.h + 16)) *
        _zoom.value.getMaxScaleOnAxis();
  }

  void _rotateTo(Json e, Offset finger) {
    final page = _canvas.currentContext!.findRenderObject()! as RenderBox;
    final center = page.localToGlobal(Offset(
        num_(e, 'x') + num_(e, 'w') / 2, num_(e, 'y') + num_(e, 'h') / 2));
    final v = finger - center;
    var angle = atan2(v.dy, v.dx) * 180 / pi + 90;
    if (angle > 180) angle -= 360;
    final snap = (angle / 45).round() * 45.0;
    setState(() => e['angle'] = (angle - snap).abs() < 4 ? snap : angle);
  }

  Widget _overlay(Json e) {
    return ValueListenableBuilder<Matrix4>(
      valueListenable: _zoom,
      builder: (context, _, __) {
        final hs = (24 / _viewScale).clamp(10.0, 70.0).toDouble();
        final pad = hs * 1.8;
        final w = max(1.0, num_(e, 'w'));
        final h = max(1.0, num_(e, 'h'));
        final locked = e['locked'] == true;
        final text = e['type'] == 'text';
        double snap(double v) => _grid ? (v / 10).round() * 10.0 : v;

        Widget handle(double cx, double cy, IconData icon, Color color,
                {VoidCallback? onTap,
                void Function(DragUpdateDetails)? onDrag}) =>
            Positioned(
              left: pad + cx - hs / 2,
              top: pad + cy - hs / 2,
              width: hs,
              height: hs,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                onPanStart: onDrag == null ? null : (_) => _doc.checkpoint(),
                onPanUpdate: onDrag,
                onPanEnd: onDrag == null ? null : (_) => _persist(),
                child: DecoratedBox(
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle),
                  child: Icon(icon, size: hs * 0.65, color: Colors.white),
                ),
              ),
            );

        void Function(DragUpdateDetails) resize(int sx, int sy,
                {bool scaleText = false}) =>
            (d) => setState(() =>
                resizeElement(e, sx, sy, d.delta, scaleText: scaleText));

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 16 + snap(num_(e, 'x')) - pad,
              top: 16 + snap(num_(e, 'y')) - pad,
              width: w + pad * 2,
              height: h + pad * 2,
              child: Transform.rotate(
                angle: num_(e, 'angle') * pi / 180,
                child: Stack(
                  children: [
                    Positioned(
                      left: pad,
                      top: pad,
                      width: w,
                      height: h,
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.all(
                                color: locked ? Colors.orange : _blue,
                                width: hs / 12),
                          ),
                        ),
                      ),
                    ),
                    if (!locked) ...[
                      handle(0, 0, Icons.close, Colors.red,
                          onTap: () => _delete(e)),
                      // قرب أعلى الصفحة ينزل مقبض التدوير تحت العنصر
                      handle(
                          w / 2,
                          num_(e, 'y') < hs * 1.5 ? h + hs * 1.2 : -hs * 1.2,
                          Icons.rotate_right,
                          Colors.green,
                          onDrag: (d) => _rotateTo(e, d.globalPosition)),
                      handle(0, h / 2, Icons.swap_horiz, _blue,
                          onDrag: resize(-1, 0)),
                      handle(w, h / 2, Icons.swap_horiz, _blue,
                          onDrag: resize(1, 0)),
                      handle(w / 2, h, Icons.swap_vert, _blue,
                          onDrag: resize(0, 1)),
                      handle(w, h, Icons.open_in_full, const Color(0xFF7B2FF7),
                          onDrag: text
                              ? resize(1, 1, scaleText: true)
                              : resize(1, 1)),
                    ],
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editText(Json e) async {
    final text = await _ask('تعديل النص', e['text'] as String, 4);
    if (text != null) _change(() => e['text'] = text);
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
    _apply(() {
      _doc.addAll([
        box('draw', left, top, w, h, {'thickness': 2.0, 'points': points}),
      ]);
      _stroke.clear();
    });
  }

  Widget _pageView() {
    final w = _doc.w;
    final h = _doc.h;
    return SizedBox(
      width: w + 16,
      height: h + 16,
      child: Stack(
        children: [
          Positioned(
            left: 16,
            top: 0,
            width: w,
            height: 16,
            child: CustomPaint(painter: RulerPainter(vertical: false)),
          ),
          Positioned(
            left: 0,
            top: 16,
            width: 16,
            height: h,
            child: CustomPaint(painter: RulerPainter(vertical: true)),
          ),
          Positioned(
            left: 16,
            top: 16,
            width: w,
            height: h,
            child: RepaintBoundary(
              key: _canvas,
              child: GestureDetector(
                onTap: () => setState(() => _sel = null),
                child: ColoredBox(
                  color: _clear ? Colors.transparent : Color(_doc.background),
                  child: Stack(
                    children: [
                      for (final e in _doc.items) _element(e as Json),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            top: 16,
            width: w,
            height: h,
            child: IgnorePointer(
              child: CustomPaint(painter: GuidePainter(_grid, _guides)),
            ),
          ),
          if (!_drawing && _sel != null && _doc.items.contains(_sel))
            Positioned.fill(child: _overlay(_sel!)),
          if (_drawing)
            Positioned(
              left: 16,
              top: 16,
              width: w,
              height: h,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanStart: (d) =>
                    setState(() => _stroke.add(d.localPosition)),
                onPanUpdate: (d) =>
                    setState(() => _stroke.add(d.localPosition)),
                onPanEnd: (_) => _finishStroke(),
                child: CustomPaint(painter: LivePainter(List.of(_stroke))),
              ),
            ),
        ],
      ),
    );
  }

  // ───── الأشرطة ─────

  BoxDecoration get _card => BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF29345A)),
      );

  Widget _top(IconData icon, String label, VoidCallback? onTap) {
    final color = onTap == null ? Colors.white30 : Colors.white;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 66,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: color),
            Text(label,
                maxLines: 1, style: TextStyle(fontSize: 9, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    void history(VoidCallback fn) => _apply(() {
          fn();
          _sel = null;
        });
    return Container(
      height: 46,
      margin: const EdgeInsets.all(3),
      decoration: _card,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _top(Icons.arrow_back, 'رجوع', () => Navigator.pop(context)),
          _top(Icons.create_new_folder, 'مشروع جديد', _newProject),
          _top(Icons.folder_open, 'فتح', _open),
          _top(Icons.save, 'حفظ', _save),
          _top(Icons.file_download, 'تصدير', _export),
          _top(Icons.undo, 'تراجع',
              _doc.canUndo ? () => history(_doc.undo) : null),
          _top(Icons.redo, 'إعادة',
              _doc.canRedo ? () => history(_doc.redo) : null),
          _top(Icons.preview, 'معاينة', () => _output('preview')),
          _top(Icons.print, 'طباعة', () => _output('print')),
          _top(Icons.share, 'مشاركة', () => _output('share')),
          _top(Icons.settings, 'إعدادات', _settings),
        ],
      ),
    );
  }

  static const _groups = <String, List<String>>{
    'إدراج': [
      'أداة النص',
      'عناوين ومانشيتات',
      'إضافة الصور',
      'إنشاء الأعمدة'
    ],
    'أشكال وزخرفة': [
      'الأشكال الهندسية',
      'الخطوط والفواصل',
      'الإطارات والحدود',
      'خلفيات الإعلانات',
      'إيموجي',
      'رسم حر'
    ],
    'صور وألوان': ['قص الصورة', 'ألوان وخلفيات'],
    'ترتيب وعرض': [
      'تحديد وتحريك',
      'ترتيب العناصر',
      'قفل / فتح',
      'تكبير وتصغير'
    ],
  };

  Widget _chip(String label, bool active, VoidCallback onTap,
          [IconData? icon]) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Material(
          color: active ? _blue : const Color(0xFF1D2540),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 15),
                    const SizedBox(width: 4),
                  ],
                  Text(label, style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _tools(bool portrait) {
    final all = <(IconData, String, VoidCallback, bool)>[
      (
        Icons.near_me,
        'تحديد وتحريك',
        () => setState(() => _drawing = false),
        !_drawing
      ),
      (Icons.title, 'أداة النص', _addText, false),
      (Icons.format_size, 'عناوين ومانشيتات', _titles, false),
      (Icons.image, 'إضافة الصور', _images, false),
      (Icons.crop, 'قص الصورة', _crop, false),
      (Icons.category, 'الأشكال الهندسية', _shapes, false),
      (Icons.horizontal_rule, 'الخطوط والفواصل', _lines, false),
      (Icons.view_column, 'إنشاء الأعمدة', _columns, false),
      (Icons.filter_frames, 'الإطارات والحدود', _frames, false),
      (Icons.wallpaper, 'خلفيات الإعلانات', _backdrops, false),
      (Icons.format_paint, 'ألوان وخلفيات', _colors, false),
      (Icons.zoom_in, 'تكبير وتصغير', _zoomMenu, false),
      (Icons.layers, 'ترتيب العناصر', _arrange, false),
      (Icons.lock, 'قفل / فتح', _lock, _sel?['locked'] == true),
      (
        Icons.brush,
        'رسم حر',
        () => setState(() {
              _drawing = !_drawing;
              _sel = null;
            }),
        _drawing
      ),
      (Icons.emoji_emotions, 'إيموجي', _emoji, false),
    ];
    final shown = [
      for (final name in _groups[_group]!)
        all.firstWhere((t) => t.$2 == name),
    ];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 3),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: _card,
      child: Column(
        children: [
          SizedBox(
            height: 30,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              children: [
                if (portrait)
                  _chip('الخصائص', _showPanel,
                      () => setState(() => _showPanel = !_showPanel), Icons.tune),
                for (final g in _groups.keys)
                  _chip(g, g == _group, () => setState(() => _group = g)),
              ],
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 62,
            child: Center(
              child: ListView(
                shrinkWrap: true,
                scrollDirection: Axis.horizontal,
                children: [
                  for (final t in shown)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Material(
                        color: t.$4 ? _blue : const Color(0xFF1D2540),
                        borderRadius: BorderRadius.circular(12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: t.$3,
                          child: SizedBox(
                            width: 76,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(t.$1,
                                    size: 22,
                                    color: t.$4
                                        ? Colors.white
                                        : const Color(0xFF8FB8FF)),
                                const SizedBox(height: 3),
                                Text(t.$2,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 9.5, height: 1.2)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ───── لوحة الخصائص ─────

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 2),
        child: Text(text,
            style:
                const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
      );

  Widget _icon(IconData icon, String tip, VoidCallback onTap,
          [bool active = false]) =>
      Tooltip(
        message: tip,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 34,
            height: 32,
            decoration: BoxDecoration(
              color: active ? _blue : const Color(0xFF1D2540),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, size: 18),
          ),
        ),
      );

  Widget _field(String label, String value, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 3),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFF34406B)),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            children: [
              Text(label, style: const TextStyle(fontSize: 10)),
              const Spacer(),
              Flexible(
                child: Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11)),
              ),
            ],
          ),
        ),
      );

  Widget _number(Json e, String key, String label) => _field(
        label,
        num_(e, key).round().toString(),
        () async {
          final v = await _ask(label, num_(e, key).round().toString());
          final n = double.tryParse(v ?? '');
          if (n == null || !n.isFinite) return;
          final limited = key == 'w' || key == 'h'
              ? n.clamp(5, 3000).toDouble()
              : n.clamp(-2000, 3000).toDouble();
          _change(() => e[key] = limited);
        },
      );

  Widget _slider(Json e, String key, String label, double min_, double max_,
      double fallback) {
    final value = num_(e, key, fallback).clamp(min_, max_).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _heading('$label: ${value.toStringAsFixed(max_ <= 1 ? 2 : 0)}'),
        SizedBox(
          height: 28,
          child: Slider(
            min: min_,
            max: max_,
            value: value,
            onChangeStart: (_) => _doc.checkpoint(),
            onChanged: (v) => setState(() => e[key] = v),
            onChangeEnd: (_) => _persist(),
          ),
        ),
      ],
    );
  }

  Widget _swatches(Json e, String key) => Wrap(
        spacing: 3,
        runSpacing: 3,
        children: [
          for (final c in palette)
            InkWell(
              onTap: () => _change(() => e[key] = c),
              child: CircleAvatar(
                radius: 11,
                backgroundColor:
                    e[key] == c ? Colors.greenAccent : Colors.white38,
                child: CircleAvatar(radius: 9, backgroundColor: Color(c)),
              ),
            ),
        ],
      );

  Widget _toggle(Json e, String key, IconData icon, String tip) => _icon(
      icon, tip, () => _change(() => e[key] = e[key] != true), e[key] == true);

  List<Widget> _gradientSection(Json e) => [
        _heading('تدرج الألوان'),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: _toggle(e, 'gradient', Icons.gradient, 'تدرج لونين'),
        ),
        if (e['gradient'] == true) ...[
          _heading('اللون الثاني'),
          _swatches(e, 'color2'),
          _slider(e, 'gradAngle', 'اتجاه التدرج', 0, 360, 90),
        ],
      ];

  List<Widget> _fadeSection(Json e) => [
        _slider(e, 'fade', 'تدرج واختفاء', 0, 1, 0),
        if (num_(e, 'fade') > 0)
          _slider(e, 'fadeAngle', 'اتجاه الاختفاء', 0, 360, 90),
      ];

  List<Widget> _wrapSection(Json e) {
    final pushes = (e['push'] ?? e['type'] == 'image') == true;
    return [
      _heading('التفاف النص حول العنصر'),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: _icon(Icons.wrap_text, 'يلتف النص حوله',
            () => _change(() => e['push'] = !pushes), pushes),
      ),
      if (pushes && e['type'] == 'image')
        _field(
            'شكل الالتفاف',
            e['tight'] != false ? 'حول الصورة' : 'حول المربع',
            () => _change(() => e['tight'] = e['tight'] == false)),
      if (pushes) _slider(e, 'wrapGap', 'المسافة عن النص', 0, 30, 6),
    ];
  }

  // تعرف شكل كل صورة شفافة ليلتف النص حوله
  void _loadContours() {
    for (final page in _doc.pages) {
      for (final e in page) {
        if (e['type'] != 'image') continue;
        loadContour(e['path'] as String).then((found) {
          if (found && mounted) setState(() {});
        });
      }
    }
  }

  Future<void> _removeWhite(Json e) async {
    _message('جاري إزالة الخلفية...');
    try {
      final png = await compute(
          removeWhiteBackground, await File(e['path'] as String).readAsBytes());
      if (png == null) throw Exception('تعذر قراءة الصورة');
      final path = await ProjectStorage.saveFile(
          'images', 'cut_${DateTime.now().microsecondsSinceEpoch}.png', png);
      if (!mounted) return;
      _change(() {
        e['original'] ??= e['path'];
        e['path'] = path;
      });
      _message('أزيلت الخلفية البيضاء');
    } catch (error) {
      if (mounted) _message('فشلت إزالة الخلفية: $error');
    }
  }

  List<Widget> _columnSection(Json e) {
    final columns = num_(e, 'columns', 1).toInt();
    final overflow =
        fittedWords(e, _doc.items) < countWords(e['text'] as String);
    return [
      _heading('الأعمدة'),
      Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (var n = 1; n <= 6; n++)
            InkWell(
              onTap: () => _change(() => e['columns'] = n),
              child: CircleAvatar(
                radius: 14,
                backgroundColor:
                    columns == n ? _blue : const Color(0xFF1D2540),
                child: Text('$n', style: const TextStyle(color: Colors.white)),
              ),
            ),
          _toggle(e, 'rule', Icons.vertical_distribute, 'خط بين الأعمدة'),
        ],
      ),
      if (columns > 1) _slider(e, 'colGap', 'المسافة بين الأعمدة', 4, 40, 12),
      if (overflow)
        _field('⚠ النص أطول من المساحة', 'أكمل في صفحات', () => _pour(e)),
    ];
  }

  List<Widget> _general(Json e) => [
        _heading('موقع وحجم'),
        _number(e, 'x', 'X'),
        _number(e, 'y', 'Y'),
        _number(e, 'w', 'العرض'),
        _number(e, 'h', 'الارتفاع'),
        _slider(e, 'angle', 'التدوير', -180, 360, 0),
        _slider(e, 'opacity', 'الشفافية', 0.05, 1, 1),
        _slider(e, 'border', 'سمك الحدود', 0, 12, 0),
        if (num_(e, 'border') > 0) _swatches(e, 'borderColor'),
        _heading('الظل والأوامر'),
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            _toggle(e, 'shadow', Icons.blur_on, 'ظل'),
            _toggle(e, 'locked', Icons.lock, 'قفل'),
            _icon(Icons.copy, 'نسخ',
                () => _apply(() => _sel = _doc.duplicate(e))),
            _icon(Icons.delete, 'حذف', () => _delete(e)),
          ],
        ),
        ..._fadeSection(e),
        if (e['type'] == 'image' ||
            e['type'] == 'shape' ||
            e['type'] == 'backdrop')
          ..._wrapSection(e),
        if (e['type'] == 'backdrop') ...[
          _heading('اللون الأساسي'),
          _swatches(e, 'color'),
          _heading('اللون الثاني'),
          _swatches(e, 'color2'),
        ],
        if (e['type'] != 'text' &&
            e['type'] != 'image' &&
            e['type'] != 'backdrop') ...[
          _heading('اللون'),
          _swatches(e, 'color'),
          if (e['filled'] != null)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _toggle(e, 'filled', Icons.format_color_fill, 'تعبئة'),
            ),
          _slider(e, 'thickness', 'سمك الخط', 0.5, 30, 2),
          ..._gradientSection(e),
        ],
      ];

  Future<void> _pickFont(Json e) async {
    final font = await showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        child: SizedBox(
          width: 360,
          child: ListView.builder(
            itemCount: FontManager.all.length,
            itemBuilder: (ctx, i) {
              final name = FontManager.all[i];
              return ListTile(
                title: Text('فجر السودان',
                    style: FontManager.style(
                        name, const TextStyle(fontSize: 20))),
                subtitle: Text(name),
                trailing: name == e['font']
                    ? const Icon(Icons.check_circle, color: Colors.green)
                    : null,
                onTap: () => Navigator.pop(ctx, name),
              );
            },
          ),
        ),
      ),
    );
    if (font != null) _change(() => e['font'] = font);
  }

  List<Widget> _textTab(Json e) {
    void step(String key, double by, double low, double high) => _change(
        () => e[key] = (num_(e, key) + by).clamp(low, high).toDouble());
    Widget align(String v, IconData icon, String tip) => _icon(
        icon, tip, () => _change(() => e['align'] = v), e['align'] == v);
    return [
      _heading('التحكم في النص'),
      _field('النص', 'تعديل', () => _editText(e)),
      _field('الخط', e['font'] as String, () => _pickFont(e)),
      ..._columnSection(e),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _icon(Icons.text_decrease, 'تصغير', () => step('size', -1, 6, 150)),
          Text('${num_(e, 'size').round()} pt'),
          _icon(Icons.text_increase, 'تكبير', () => step('size', 1, 6, 150)),
        ],
      ),
      _heading('سمك الخط'),
      Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final w in const [
            (300, 'رفيع'),
            (500, 'وسط'),
            (700, 'سميك'),
            (900, 'أسمك')
          ])
            ChoiceChip(
              visualDensity: VisualDensity.compact,
              label: Text(w.$2, style: const TextStyle(fontSize: 11)),
              selected: e['bold'] != true && e['weight'] == w.$1,
              onSelected: (_) => _change(() {
                e['weight'] = w.$1;
                e['bold'] = false;
              }),
            ),
        ],
      ),
      _heading('النمط'),
      Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          _toggle(e, 'bold', Icons.format_bold, 'عريض'),
          _toggle(e, 'italic', Icons.format_italic, 'مائل'),
          _toggle(e, 'underline', Icons.format_underline, 'تسطير'),
          _toggle(e, 'strike', Icons.strikethrough_s, 'يتوسطه خط'),
          align('right', Icons.format_align_right, 'يمين'),
          align('center', Icons.format_align_center, 'وسط'),
          align('left', Icons.format_align_left, 'يسار'),
          align('justify', Icons.format_align_justify, 'ضبط'),
          _icon(Icons.density_small, 'تقارب الأسطر',
              () => step('spacing', -0.1, 1, 3)),
          _icon(Icons.density_large, 'تباعد الأسطر',
              () => step('spacing', 0.1, 1, 3)),
          _toggle(e, 'wrap', Icons.wrap_text, 'التفاف حول الصور'),
        ],
      ),
      _slider(e, 'size', 'حجم الخط', 4, 300, 14),
      _slider(e, 'w', 'عرض المربع', 20, _doc.w, 200),
      _slider(e, 'h', 'ارتفاع المربع', 12, _doc.h, 100),
      _slider(e, 'stretch', 'عرض الحروف', 0.5, 2.5, 1),
      _slider(e, 'spacing', 'تباعد الأسطر', 0.8, 3, 1.5),
      _heading('الاتجاه'),
      _slider(e, 'angle', 'زاوية الدوران', -180, 360, 0),
      Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          _icon(Icons.stay_primary_landscape, 'أفقي',
              () => _change(() => e['angle'] = 0.0)),
          _icon(Icons.rotate_90_degrees_cw, 'رأسي لأسفل',
              () => _change(() => e['angle'] = 90.0)),
          _icon(Icons.rotate_90_degrees_ccw, 'رأسي لأعلى',
              () => _change(() => e['angle'] = -90.0)),
          _icon(Icons.format_textdirection_r_to_l, 'من اليمين',
              () => _change(() => e['dir'] = 'rtl'), e['dir'] != 'ltr'),
          _icon(Icons.format_textdirection_l_to_r, 'من اليسار',
              () => _change(() => e['dir'] = 'ltr'), e['dir'] == 'ltr'),
        ],
      ),
      _heading('لون النص'),
      _swatches(e, 'color'),
      ..._gradientSection(e),
      ..._fadeSection(e),
      _slider(e, 'outline', 'حدود الحروف', 0, 8, 0),
      if (num_(e, 'outline') > 0) _swatches(e, 'outlineColor'),
      _heading('خلفية النص'),
      Wrap(children: [
        _icon(Icons.format_color_reset, 'بدون خلفية',
            () => _change(() => e['bg'] = 0)),
      ]),
      _swatches(e, 'bg'),
    ];
  }

  List<Widget> _imageTab(Json e) => [
        _heading('الصورة'),
        _field('استبدال', 'من المعرض', () async {
          final path = await BackgroundManager.fromGallery();
          if (path != null) _change(() => e['path'] = path);
        }),
        _field('قص وفلاتر', 'فتح', _crop),
        _field('الخلفية البيضاء', 'إزالة', () => _removeWhite(e)),
        ..._wrapSection(e),
        _field(
            'العرض',
            e['fit'] == 'contain' ? 'احتواء' : 'ملء',
            () => _change(
                () => e['fit'] = e['fit'] == 'contain' ? 'cover' : 'contain')),
        ..._fadeSection(e),
      ];

  List<Widget> _layers() {
    const names = {
      'image': 'صورة',
      'shape': 'شكل',
      'frame': 'إطار',
      'draw': 'رسم',
      'backdrop': 'خلفية',
    };
    return [
      for (final item in _doc.items.reversed)
        Row(
          children: [
            Expanded(
              child: _field(
                identical(item, _sel) ? '●' : '',
                (item as Json)['type'] == 'text'
                    ? item['text'] as String
                    : names[item['type']] ?? 'شكل',
                () => setState(() => _sel = item),
              ),
            ),
            _icon(Icons.delete, 'حذف العنصر', () => _delete(item)),
          ],
        ),
    ];
  }

  Widget _properties({double? width, double? height}) {
    final e = _sel;
    final type = e?['type'];
    final tabs = <String, String>{
      'general': 'عام',
      if (type == 'text') 'text': 'نص',
      if (type == 'image') 'image': 'صورة',
      'layers': 'طبقات',
    };
    final tab = tabs.containsKey(_tab) ? _tab : 'general';
    final List<Widget> body;
    if (tab == 'layers') {
      body = _layers();
    } else if (e == null) {
      body = [
        _heading('خصائص الصفحة'),
        _field('المقاس', _doc.data['size'] as String, _pageSize),
        _field('الخلفية', 'اختيار لون', _colors),
        _field('الشبكة', _grid ? 'ظاهرة' : 'مخفية',
            () => setState(() => _grid = !_grid)),
        _field('أدلة الأعمدة', '$_guides', _cycleGuides),
      ];
    } else if (tab == 'text') {
      body = _textTab(e);
    } else if (tab == 'image') {
      body = _imageTab(e);
    } else {
      body = _general(e);
    }
    return Container(
      width: width,
      height: height,
      margin: EdgeInsets.only(right: 3, left: height == null ? 0 : 3),
      decoration: _card,
      child: Column(
        children: [
          Row(
            children: [
              for (final t in tabs.entries)
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _tab = t.key),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      color: tab == t.key ? _blue : null,
                      child: Text(t.value,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 11)),
                    ),
                  ),
                ),
            ],
          ),
          Expanded(
            key: const ValueKey('props'),
            child: ListView(
              key: ValueKey('$tab-${identityHashCode(e)}'),
              padding: const EdgeInsets.all(6),
              children: body,
            ),
          ),
        ],
      ),
    );
  }

  // ───── شريط الصفحات ─────

  void _goPage(int page) => setState(() {
        _doc.page = page;
        _sel = null;
      });

  Widget _thumbnail(int i) {
    final items = _doc.pages[i] as List<dynamic>;
    return GestureDetector(
      key: ObjectKey(items),
      onTap: () => _goPage(i),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(
                      color: i == _doc.page ? _blue : Colors.transparent,
                      width: 2),
                ),
                child: AspectRatio(
                  aspectRatio: _doc.w / _doc.h,
                  child: FittedBox(
                    child: Container(
                      width: _doc.w,
                      height: _doc.h,
                      color: Color(_doc.background),
                      child: IgnorePointer(
                        child: Stack(
                          children: [
                            for (final item in items)
                              Positioned(
                                left: num_(item as Json, 'x'),
                                top: num_(item, 'y'),
                                width: max(1.0, num_(item, 'w')),
                                height: max(1.0, num_(item, 'h')),
                                child: elementContent(item, items),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Text('صفحة ${i + 1}', style: const TextStyle(fontSize: 9)),
          ],
        ),
      ),
    );
  }

  Widget _pagesBar(bool portrait) {
    void pages(VoidCallback fn) => _apply(() {
          fn();
          _sel = null;
        });
    final extra = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _icon(Icons.copy_all, 'نسخ الصفحة', () => pages(_doc.duplicatePage)),
        const SizedBox(width: 3),
        _icon(Icons.delete_forever, 'حذف الصفحة', () {
          if (_doc.pages.length == 1) {
            _message('لا يمكن حذف الصفحة الوحيدة');
          } else {
            pages(_doc.removePage);
          }
        }),
        const SizedBox(width: 12),
        _icon(Icons.zoom_out, 'تصغير', () => _zoomBy(1 / 1.25)),
        ValueListenableBuilder<Matrix4>(
          valueListenable: _zoom,
          builder: (_, m, __) => SizedBox(
            width: 40,
            child: Text('${(m.getMaxScaleOnAxis() * 100).round()}%',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 10)),
          ),
        ),
        _icon(Icons.zoom_in, 'تكبير', () => _zoomBy(1.25)),
        const SizedBox(width: 3),
        _icon(Icons.fit_screen, 'مناسب للشاشة', () => _zoomTo(1)),
      ],
    );
    final navigation = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _icon(Icons.chevron_right, 'السابقة', () {
          if (_doc.page > 0) _goPage(_doc.page - 1);
        }),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text('${_doc.page + 1} / ${_doc.pages.length}',
              textDirection: TextDirection.ltr),
        ),
        _icon(Icons.chevron_left, 'التالية', () {
          if (_doc.page < _doc.pages.length - 1) _goPage(_doc.page + 1);
        }),
      ],
    );
    return Container(
      margin: const EdgeInsets.all(3),
      decoration: _card,
      padding: const EdgeInsets.all(3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_thumbs) ...[
            SizedBox(
              height: portrait ? 80 : 56,
              child: ReorderableListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _doc.pages.length,
                itemBuilder: (_, i) => _thumbnail(i),
                onReorder: (from, to) =>
                    pages(() => _doc.movePage(from, to > from ? to - 1 : to)),
              ),
            ),
            SizedBox(
              height: 34,
              child: FittedBox(fit: BoxFit.scaleDown, child: extra),
            ),
          ],
          SizedBox(
            height: 32,
            child: Row(
              children: [
                _chip('إضافة صفحة', false, () => pages(_doc.addPage),
                    Icons.add),
                _chip('الصفحات', _thumbs,
                    () => setState(() => _thumbs = !_thumbs)),
                Expanded(
                  child: FittedBox(fit: BoxFit.scaleDown, child: navigation),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _loadContours();
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final size = MediaQuery.of(context).size;
    final portrait = size.height > size.width;
    final canvas = LayoutBuilder(
                      builder: (context, constraints) {
                        _view = constraints.biggest;
                        return InteractiveViewer(
                          transformationController: _zoom,
                          maxScale: 6,
                          panEnabled: !_drawing,
                          scaleEnabled: !_drawing,
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: FittedBox(child: _pageView()),
                            ),
                          ),
                        );
                      },
                    );
    return Scaffold(
      backgroundColor: _bg,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            Expanded(
              child: Row(
                textDirection: TextDirection.ltr,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: canvas),
                  if (!portrait)
                    _properties(width: min(210, size.width * 0.25)),
                ],
              ),
            ),
            if (portrait && _showPanel) ...[
              _properties(height: min(240, size.height * 0.28)),
              const SizedBox(height: 3),
            ],
            _tools(portrait),
            _pagesBar(portrait),
          ],
        ),
      ),
    );
  }
}
