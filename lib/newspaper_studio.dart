import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show DeviceGestureSettings;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_backgrounds.dart';
import 'color_sheet.dart';
import 'compact_ui.dart';
import 'element_library.dart';
import 'eyedropper.dart';
import 'fade.dart';
import 'shadow.dart';
import 'stock_elements.dart';
import 'wrap_icon.dart';
import 'background_manager.dart';
import 'clippings/library.dart';
import 'clippings/catalog.dart';
import 'clippings/painter.dart';
import 'contour.dart';
import 'emoji_keyboard.dart';
import 'export_sheet.dart';
import 'press/dock.dart';
import 'press/layers.dart';
import 'press/masks.dart';
import 'press/cut_editor.dart';
import 'press/fx.dart';
import 'press/header_studio.dart';
import 'press/page_header.dart';
import 'press/paths.dart';
import 'collage/studio.dart';
import 'collage/view.dart';
import 'press/output.dart';
import 'press/perspective.dart';
import 'press/straighten.dart';
import 'press/text_shapes.dart';
import 'press/effects.dart';
import 'font_manager.dart';
import 'newspaper_arrange.dart';
import 'newspaper_flow.dart';
import 'newspaper_hub.dart';
import 'newspaper_info.dart';
import 'newspaper_layout.dart';
import 'newspaper_model.dart';
import 'newspaper_painters.dart';
import 'quote_marks.dart';
import 'photo_studio.dart';
import 'project_storage.dart';
import 'shapes.dart';
import 'smart_cutout.dart';
import 'tools_data.dart';
import 'settings/store.dart';
import 'settings/theme.dart';

Color get _panel => Pal.surface;
const _blue = Color(0xFF0F52D9);
Color get _soft => Pal.soft;
Color get _navy => Pal.navy;

class NewspaperStudio extends StatefulWidget {
  const NewspaperStudio({super.key, this.template, this.name, this.clipping});
  // قصاصة اختيرت من واجهة القسم وتضاف للصفحة عند الفتح
  final int? clipping;
  // اسم المشروع المحفوظ عند فتحه من واجهة القسم
  final String? name;
  // مشروع قالب جاهز يفتح بدل المسودة
  final String? template;

  @override
  State<NewspaperStudio> createState() => _NewspaperStudioState();
}

// ألوان واجهة الاستوديو تتبع المظهر: تلقائي أو فاتح أو غامق
Color get _ink => Color(Pal.dark ? 0xFF111214 : 0xFFFFFFFF);
Color get _night => Color(Pal.dark ? 0xFF1C1E22 : 0xFFE3E9F6);
Color get _fg => Color(Pal.dark ? 0xFFFFFFFF : 0xFF0B1F5C);
Color get _accent => Color(Pal.dark ? 0xFF4D8DFF : 0xFF0F52D9);

class _NewspaperStudioState extends State<NewspaperStudio> {
  bool _full = false;
  bool _browse = false; // عرض الأقسام مع بقاء العنصر محدداً
  bool _quickColors = false; // شريط الألوان السريعة داخل القسم
  String? _touchCat; // القسم المفتوح لحظة لمس العنصر
  String? _cat;
  bool _showPanel = false;
  bool _align = false; // مربع المحاذاة داخل قسم الترتيب
  // التكبير بإصبعين
  final _fingers = <int, Offset>{};
  bool _pinching = false;
  Matrix4? _pinchStart;
  double _pinchSpan = 0;
  Offset _pinchCenter = Offset.zero;
  final _dragFrom = <Json, Offset>{};
  bool _thumbs = false;
  bool _clear = false;
  static const draftKey = 'paper_draft';
  static const prefix = 'paper_doc_';

  final _canvas = GlobalKey();
  final _zoom = TransformationController();
  final _stroke = <Offset>[];
  NewsDoc _doc = NewsDoc();
  Json? _sel;
  bool _multi = false;
  String? _dock; // أداة العنصر المفتوحة
  String? _dockTarget;
  String _maskMode = 'shapes';
  (int, int)? _node; // عقدة القناع المحددة
  final _sketch = <Offset>[]; // رسم القناع بالإصبع
  double? _insidePinch; // تكبير الصورة داخل القناع عند بدء الإصبعين
  bool _dockImage = false, _side = false;
  String _editTag = '';
  DateTime _editAt = DateTime(0);
  Json? _linkFrom; // مربع ينتظر اختيار تكملته
  final _picked = <Json>{};

  // المحدد فعلاً في الصفحة الحالية (التراجع وتغيير الصفحة يبدلان العناصر)
  List<Json> get _chosen =>
      [for (final e in _doc.items.cast<Json>()) if (_picked.contains(e)) e];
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
        final stored = prefs
            .getKeys()
            .any((k) => k.startsWith(prefix) && prefs.getString(k) == saved);
        if (!stored &&
            saved != template &&
            old.pages.any((page) => (page as List).isNotEmpty)) {
          final stamp = DateTime.now().toString().substring(0, 19);
          await prefs.setString('${prefix}مسودة $stamp', saved!);
        }
        saved = template;
        await prefs.setString(draftKey, template);
        _name = widget.name;
      }
      if (saved != null) {
        _doc.load(saved);
        _doc = NewsDoc(_doc.data);
      }
    } catch (e) {
      debugPrint('Draft load failed: $e');
    }
    if (!mounted) return;
    setState(() => _ready = true);
    final clipping = widget.clipping;
    if (clipping != null) _insertClipping(clipping);
  }

  Future<void> _persist() async {
    // النص ذو الاحتواء التلقائي يضبط قبل الحفظ
    if (fitTexts(_doc.items, _doc.h) && mounted) setState(() {});
    // النص المرتبط يعاد توزيعه بعد كل تغيير في المربعات
    if (reflowChains(_doc, fittedWords) && mounted) setState(() {});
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

  Future<T?> _menu<T>(String title, List<(IconData, String, T)> options) =>
      showIconMenu(context, title, options);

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
    final info = _doc.data['info'] as Map?;
    final name =
        await _ask('اسم الصحيفة', info?['name'] as String? ?? '');
    if (name == null || name.isEmpty || !mounted) return;
    final date = await _ask(
        'اليوم والتاريخ',
        '${gregorianDate(DateTime.now())} - العدد ${info?['number'] ?? 1}');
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
      (Icons.undo, 'الوضع الطبيعي (عمود واحد)', 1),
      (Icons.view_column, 'عمودين', 2),
      (Icons.view_week, 'ثلاثة أعمدة', 3),
      (Icons.calendar_view_week, 'أربعة أعمدة', 4),
      (Icons.view_column, 'خمسة أعمدة', 5),
      (Icons.view_week, 'ستة أعمدة', 6),
    ]);
    if (count == null) return;
    // إذا كان مربع نص محدداً يقسم على الأعمدة مباشرة
    final selected = _sel;
    if (count == 1) {
      // المحدد فقط، وإلا كل نصوص الصفحة، مع إخفاء أدلة الأعمدة
      final targets = selected != null && selected['type'] == 'text'
          ? [selected]
          : [
              for (final j in _doc.items.cast<Json>())
                if (j['type'] == 'text' && num_(j, 'columns', 1) > 1) j,
            ];
      setState(() => _guides = 0);
      if (targets.isNotEmpty) {
        _change(() {
          for (final t in targets) {
            t
              ..['columns'] = 1
              ..['rule'] = false;
          }
        });
      }
      return;
    }
    if (selected != null && selected['type'] == 'text') {
      _change(() {
        selected['columns'] = count;
        selected['rule'] = true;
      });
      return _fitColumns(selected);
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
    await _fitColumns(element);
  }

  // النص كله في الأعمدة: يطول المربع بقدره، وإن ضاقت الصفحة نسأل
  Future<void> _fitColumns(Json e) async {
    if (textFits(e, _doc.items, h: max(40.0, _doc.h - num_(e, 'y') - 4))) {
      _autoFit(e, 'height');
      return;
    }
    final choice = await _menu('النص أطول من الصفحة', [
      (Icons.text_decrease, 'صغّر الخط ليظهر كله هنا', 'size'),
      (Icons.auto_stories, 'أكمل الباقي في صفحات جديدة', 'pour'),
    ]);
    if (choice == 'pour') {
      _change(() => e.remove('auto'));
      _pour(e);
    } else if (choice == 'size') {
      _autoFit(e, 'height');
    }
  }

  void _autoFit(Json e, String? mode) {
    _change(() {
      for (final k in ['fitBox', 'fitSize', 'fitKey']) {
        e.remove(k);
      }
      mode == null ? e.remove('auto') : e['auto'] = mode;
    });
  }

  // حوار أو مقال في ثلاثة أعمدة يظهر كله
  Future<void> _interview() async {
    final selected = _sel?['type'] == 'text' ? _sel! : null;
    if (selected != null) {
      _change(() => selected
        ..['columns'] = 3
        ..['rule'] = true
        ..['align'] = 'justify');
      return _fitColumns(selected);
    }
    final text = await _ask('الصق نص الحوار: يتوزع كله على ٣ أعمدة', '', 6);
    if (text == null || text.trim().isEmpty || !mounted) return;
    final top = _doc.h * 0.2;
    final element = textBox(pageMargin, top, _doc.contentWidth, 200, text,
        size: 11)
      ..['columns'] = 3
      ..['rule'] = true
      ..['align'] = 'justify';
    _insert([element]);
    await _fitColumns(element);
  }

  // النص كتلة واحدة داخل دائرة أو أي شكل
  Future<void> _shapedText() async {
    final selected = _sel?['type'] == 'text' ? _sel! : null;
    final name = await _menu('شكل كتلة النص', [
      (Icons.circle_outlined, 'دائرة', 'دائرة'),
      (Icons.egg_outlined, 'بيضاوي', 'بيضاوي'),
      (Icons.favorite_border, 'قلب', 'قلب'),
      (Icons.diamond_outlined, 'معين', 'معين'),
      (Icons.hexagon_outlined, 'سداسي', 'سداسي'),
      (Icons.change_history, 'مثلث', 'مثلث'),
      (Icons.looks, 'نصف دائرة', 'نصف علوي'),
      (Icons.cloud_outlined, 'شكل حر', 'شكل حر ١'),
    ]);
    if (name == null || !mounted) return;
    String? text;
    if (selected == null) {
      text = await _ask('اكتب أو الصق النص', '', 5);
      if (text == null || text.trim().isEmpty || !mounted) return;
    }
    final side = _doc.contentWidth * 0.75;
    final e = selected ??
        textBox((_doc.w - side) / 2, (_doc.h - side) / 2, side, side, text!,
            size: 12);
    void shape() {
      final cx = num_(e, 'x') + num_(e, 'w') / 2;
      final cy = num_(e, 'y') + num_(e, 'h') / 2;
      // مربع متساوي الأضلاع حتى تظهر الدائرة دائرة
      final s = min(side, max(num_(e, 'w'), num_(e, 'h')));
      e
        ..['w'] = s
        ..['h'] = s
        ..['x'] = cx - s / 2
        ..['y'] = max(0.0, cy - s / 2)
        ..['mask'] = namedMask(name)
        ..['columns'] = 1
        ..['rule'] = false
        ..['align'] = 'justify'
        ..['auto'] = 'size';
      for (final k in ['fitBox', 'fitSize', 'fitKey']) {
        e.remove(k);
      }
    }

    if (selected == null) {
      shape();
      _insert([e]);
      _persist();
    } else {
      _change(shape);
    }
  }

  // أعمدة أو شكل للنص المحدد من الشريط، والخط يتكيف ليظهر النص كله
  void _setTextShape(Json e, {int columns = 1, String? shape}) => _change(() {
        e
          ..remove('mask')
          ..remove('fitBox')
          ..remove('fitSize')
          ..remove('fitKey')
          ..['columns'] = columns
          ..['rule'] = columns > 1;
        if (columns == 1 && shape == null) {
          e.remove('auto');
          return;
        }
        e['auto'] = 'size';
        if (shape == null) return;
        // مربع متساوي الأضلاع حتى تظهر الدائرة دائرة
        final cx = num_(e, 'x') + num_(e, 'w') / 2;
        final cy = num_(e, 'y') + num_(e, 'h') / 2;
        final s = min(
            _doc.contentWidth * 0.75, max(num_(e, 'w'), num_(e, 'h')));
        e
          ..['w'] = s
          ..['h'] = s
          ..['x'] = cx - s / 2
          ..['y'] = max(0.0, cy - s / 2)
          ..['mask'] = namedMask(shape)
          ..['align'] = 'justify';
      });

  Widget _textShapes(Json e) {
    final shape = (e['mask'] as Map?)?['name'] as String?;
    final columns = num_(e, 'columns', 1).toInt();
    return Material(
      child: TextShapePanel(
        free: shape == null && columns == 1,
        columns: columns,
        shape: shape,
        note: 'يتغير حجم الخط تلقائياً ليظهر النص كله: كبّر المربع أو صغّره.',
        onFree: () => _setTextShape(e),
        onColumns: (n) => _setTextShape(e, columns: n),
        onShape: (name) => _setTextShape(e, shape: name),
      ),
    );
  }

  Future<void> _fitMenu(Json e) async {
    final mode = await _menu('احتواء النص كله', [
      (Icons.format_size, 'الخط يتكيف مع المربع', 'size'),
      (Icons.height, 'المربع يتكيف مع الخط', 'height'),
      (Icons.block, 'بدون احتواء تلقائي', 'off'),
    ]);
    if (mode != null) _autoFit(e, mode == 'off' ? null : mode);
  }

  Future<void> _images() async {
    final caption = await _menu('إضافة الصور', [
      (Icons.image, 'صورة', false),
      (Icons.subtitles, 'صورة بتعليق', true),
    ]);
    if (caption == null) return;
    final path = await BackgroundManager.fromGallery();
    if (path != null) await _placeImage(path, caption: caption);
  }

  Future<void> _placeImage(String path, {bool caption = false}) async {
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

  Future<void> _elements([String? category]) async {
    final path = await pickElement(context, category);
    if (path == null || !mounted) return;
    final image = await decodeImageFromList(await File(path).readAsBytes());
    final w = _doc.w * 0.35;
    final h = min(w * image.height / image.width, _doc.h * 0.6);
    image.dispose();
    if (!mounted) return;
    _insert([
      box('image', (_doc.w - w) / 2, (_doc.h - h) / 2, w, h,
          {'path': path, 'fit': 'contain'}),
    ]);
  }

  // صورة مكان أخرى بنفس الموضع والمقاس
  Future<void> _replaceImage() async {
    final e = _sel;
    if (e == null) {
      _message('حدد عنصراً أولاً');
      return;
    }
    if (e['type'] != 'image' && e['type'] != 'scene') {
      // صورة داخل شكل العنصر، وبعدها تظهر أدوات التحكم فيها
      final key = e['type'] == 'clipping' ? 'paperImage' : 'fillImage';
      final path = await BackgroundManager.fromGallery();
      if (path == null || !mounted) return;
      _change(() => e[key] = path);
      _showColor(e['type'] == 'clipping' ? 'paper' : 'color', image: true);
      return;
    }
    final path = await BackgroundManager.fromGallery();
    if (path == null || !mounted) return;
    _change(() => forgetSize(e)
      ..['type'] = 'image'
      ..['path'] = path
      ..['fit'] = 'cover'
      ..remove('scene')
      ..remove('seed'));
  }

  void _showColor(String? target, {bool image = false}) => setState(() {
        _dock = 'color';
        _dockTarget = target;
        _dockImage = image;
        _cat = null;
        _showPanel = false;
        _side = false;
      });

  // ───── القصاصات الصحفية ─────

  void _insertClipping(int design) {
    final category = clipDesigns[design].category;
    if (category.page) {
      // الخلفية تملأ الصفحة، تحت كل العناصر، ومثبتة حتى لا تتحرك باللمس
      final back = clippingElement(design, 0, 0, _doc.w)
        ..['h'] = _doc.h
        ..['locked'] = true;
      _change(() {
        _doc.items.insert(0, back);
        _sel = back;
        _drawing = false;
        _tab = 'general';
      });
      _message('وضعت الخلفية تحت العناصر وهي مثبتة');
      return;
    }
    if (category.strip) {
      _insert([
        clippingElement(design, pageMargin, pageMargin, _doc.contentWidth)
      ]);
      return;
    }
    final d = clippingElement(design, 0, 0, _doc.w * 0.6);
    // القصاصة الطويلة تُصغَّر لتدخل في الصفحة
    final k = min(1.0, _doc.h * 0.75 / num_(d, 'h'));
    d['w'] = num_(d, 'w') * k;
    d['h'] = num_(d, 'h') * k;
    d['x'] = (_doc.w - num_(d, 'w')) / 2;
    d['y'] = (_doc.h - num_(d, 'h')) / 2;
    _insert([d]);
  }

  Future<void> _clippings() async {
    final design = await pickClipping(context);
    if (design != null && mounted) _insertClipping(design);
  }

  Future<void> _editClipping(Json e) async {
    final next = await Navigator.push<Json>(
        context, MaterialPageRoute(builder: (_) => ClippingEditor(e)));
    if (next == null || !mounted) return;
    _change(() => e
      ..clear()
      ..addAll(next));
  }

  // ───── علامات الاقتباس ─────

  Future<void> _quotes() async {
    final choice = await pickQuote(context);
    if (choice == null || !mounted) return;
    final d = choice.design;
    final w = _doc.w *
        switch (d.kind) {
          QuoteKind.frame => 0.7,
          QuoteKind.ornament => 0.3,
          _ => 0.18,
        };
    final e = quoteElement(
        d, choice.color, (_doc.w - w) / 2, (_doc.h - w / d.aspect) / 2, w);
    if (d.kind == QuoteKind.frame) e['quoteMode'] = 'pair';
    _insert([e]);
  }

  Future<void> _quoteSheet(Json e) =>
      _liveSheet('علامة الاقتباس', (update) {
        void nudge(double dx, double dy) => update(() {
              e['x'] = num_(e, 'x') + dx;
              e['y'] = num_(e, 'y') + dy;
            });
        Widget arrow(IconData icon, String tip, double dx, double dy) =>
            IconButton(
                tooltip: tip,
                visualDensity: VisualDensity.compact,
                icon: Icon(icon, textDirection: TextDirection.ltr),
                onPressed: () => nudge(dx, dy));
        final aspect = num_(e, 'w') / num_(e, 'h');
        return [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            children: [
              for (final m in quoteModes.entries)
                ChoiceChip(
                  label: Text(m.value),
                  selected: (e['quoteMode'] ?? 'open') == m.key,
                  onSelected: (_) => update(() => e['quoteMode'] = m.key),
                ),
            ],
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final c in quoteColors)
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: InkWell(
                      key: ValueKey('mark-color-$c'),
                      onTap: () => update(() {
                        e['color'] = c;
                        e['gradient'] = false;
                      }),
                      child: Container(
                        width: 30,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: Border.all(
                              width: e['color'] == c ? 3 : 1,
                              color: e['color'] == c ? _blue : Colors.black26),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          _sheetSlider('الحجم', num_(e, 'w').clamp(20.0, _doc.w), _doc.w,
              (v) => update(() {
                    final w = max(20.0, v);
                    e['w'] = w;
                    e['h'] = w / aspect;
                  })),
          _sheetSlider('الشفافية', 1 - num_(e, 'opacity', 1), 0.95,
              (v) => update(() => e['opacity'] = 1 - v)),
          _sheetSlider('التدوير', (num_(e, 'angle') % 360), 360,
              (v) => update(() => e['angle'] = v)),
          _sheetSlider('المسافات', num_(e, 'gap', 0.2), 1,
              (v) => update(() => e['gap'] = v)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            textDirection: TextDirection.ltr,
            children: [
              const Text('الموضع'),
              arrow(Icons.arrow_back, 'تحريك لليسار', -3, 0),
              arrow(Icons.arrow_upward, 'تحريك لأعلى', 0, -3),
              arrow(Icons.arrow_downward, 'تحريك لأسفل', 0, 3),
              arrow(Icons.arrow_forward, 'تحريك لليمين', 3, 0),
            ],
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.save_alt),
            label: const Text('حفظ PNG شفاف في عناصري'),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final navigator = Navigator.of(context);
              await addElement(await renderQuote(e));
              navigator.pop();
              messenger.showSnackBar(const SnackBar(
                  content: Text('حُفظت العلامة في مكتبة العناصر: عناصري')));
            },
          ),
        ];
      });

  // ───── الزخارف ─────

  Future<void> _pageBorder() async {
    final style = await _menu('إطار الصفحة', [
      (Icons.crop_square, 'رفيع', 'thin'),
      (Icons.filter_none, 'مزدوج', 'double'),
      (Icons.workspace_premium, 'ذهبي', 'gold'),
      (Icons.local_florist, 'زخرفي', 'ornament'),
      (Icons.crop_din, 'زوايا', 'corners'),
      (Icons.newspaper, 'صحفي', 'news'),
    ]);
    if (style == null) return;
    final m = num_(_doc.data, 'margin', pageMargin) / 2;
    _insert([
      box('frame', m, m, _doc.w - m * 2, _doc.h - m * 2,
          {'frame': style, 'thickness': 4.0}),
    ]);
  }

  Future<void> _corners() async {
    final style = await _menu('زوايا زخرفية', [
      (Icons.turn_right, 'خطوط', 0),
      (Icons.scatter_plot, 'نقاط', 1),
      (Icons.wifi, 'أقواس', 2),
      (Icons.local_florist, 'انسيابية', 3),
      (Icons.workspace_premium, 'خطوط ذهبية', 4),
      (Icons.auto_awesome, 'انسيابية ذهبية', 7),
    ]);
    if (style == null) return;
    final bytes = await renderStock(stockElements['زوايا']![style]);
    final path = await ProjectStorage.saveFile('elements',
        'corner_${DateTime.now().microsecondsSinceEpoch}.png', bytes);
    if (!mounted) return;
    const size = 64.0;
    const m = 8.0;
    _insert([
      for (final (right, bottom) in const [
        (true, false),
        (false, false),
        (true, true),
        (false, true)
      ])
        box(
            'image',
            right ? _doc.w - m - size : m,
            bottom ? _doc.h - m - size : m,
            size,
            size,
            {
              'path': path,
              'fit': 'contain',
              'flipX': !right,
              'flipY': bottom,
              'push': false,
            }),
    ]);
  }

  Future<void> _watermark() async {
    final text = await _ask('نص العلامة المائية');
    if (text == null || text.trim().isEmpty || !mounted) return;
    final mark = textBox(pageMargin, _doc.h * 0.4, _doc.contentWidth, 120, text,
        size: 64, font: 'Cairo', bold: true, align: 'center')
      ..['angle'] = -30.0
      ..['opacity'] = 0.12
      ..['wrap'] = false;
    // خلف بقية العناصر
    _apply(() {
      _doc.checkpoint();
      _doc.items.insert(0, mark);
      _sel = mark;
    });
  }

  // ───── الظل ─────

  Future<void> _shadowSheet(Json e) => _liveSheet('ظل العنصر', (update) {
        final on = e['shadowOn'] == true;
        final angle = (e['shadowAngle'] as num?)?.toDouble();
        void set(String key, Object? value) => update(() {
              e['shadowOn'] = true;
              e.remove('shadow');
              e[key] = value;
            });
        return [
          Center(
            child: SizedBox(
              width: 204,
              child: Wrap(
                textDirection: TextDirection.ltr,
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final d in shadowDirections)
                    IconTile(
                      width: 64,
                      icon: d.$2 == null
                          ? const Icon(Icons.blur_on)
                          : Transform.rotate(
                              angle: d.$2! * pi / 180,
                              child: const Icon(Icons.east,
                                  textDirection: TextDirection.ltr),
                            ),
                      label: d.$1,
                      active: on && angle == d.$2,
                      onTap: () => set('shadowAngle', d.$2),
                    ),
                ],
              ),
            ),
          ),
          if (on) ...[
            _sheetSlider('امتداد الظل', num_(e, 'shadowDist', 10), 60,
                (v) => set('shadowDist', v)),
            _sheetSlider('سماكة الظل', num_(e, 'shadowSpread'), 40,
                (v) => set('shadowSpread', v)),
            _sheetSlider('نعومة الظل', num_(e, 'shadowBlur', 6), 40,
                (v) => set('shadowBlur', v)),
            _sheetSlider('درجة الظل', num_(e, 'shadowOpacity', 0.45), 1,
                (v) => set('shadowOpacity', v)),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: [
                ActionChip(
                  avatar: CircleAvatar(
                      backgroundColor:
                          Color((e['shadowColor'] ?? 0xFF000000) as int)),
                  label: const Text('لون الظل'),
                  onPressed: () async {
                    final c = await pickColors(context);
                    final color = c?.solid ?? c?.colors.first;
                    if (color != null) set('shadowColor', color);
                  },
                ),
                ActionChip(
                  avatar: const Icon(Icons.close, size: 18),
                  label: const Text('إزالة الظل'),
                  onPressed: () => update(() {
                    e.remove('shadowOn');
                    e.remove('shadow');
                  }),
                ),
              ],
            ),
          ],
        ];
      });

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
          tab: 'crop',
        ),
      ),
    );
    if (result == null || !mounted) return;
    _change(() {
      e['original'] ??= e['path'];
      e['path'] = result.path;
      e['h'] = num_(e, 'w') * result.h / result.w;
      forgetSize(e);
    });
    _loadContours();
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
        _doc.checkpoint();
        releaseBeforeDelete(_doc, e);
        _doc.items.remove(e);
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

  // عملية على العناصر المحددة مع خطوة تراجع واحدة
  void _onChosen(int least, void Function(List<Json>) action) {
    final list = _chosen;
    if (list.length < least) {
      _message(least == 1
          ? 'فعّل التحديد المتعدد واختر العناصر'
          : 'حدد $least عناصر على الأقل بالتحديد المتعدد');
      return;
    }
    _change(() => action(list));
  }

  Future<void> _check() async {
    final widths = <String, int>{};
    for (final page in _doc.pages) {
      for (final e in (page as List).cast<Json>()) {
        if (e['type'] != 'image') continue;
        try {
          final image = await decodeImageFromList(
              await File(e['path'] as String).readAsBytes());
          widths[e['path'] as String] = image.width;
          image.dispose();
        } catch (_) {
          // ملف مفقود: لا يمكن قياس دقته
        }
      }
    }
    if (!mounted) return;
    final warnings = preflight(_doc,
        pixelWidth: widths,
        overflows: (e, items) =>
            fittedWords(e, items) < countWords(e['text'] as String));
    final chosen = await showDialog<Warning>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(warnings.isEmpty
            ? 'لا توجد ملاحظات'
            : 'ملاحظات قبل الطباعة (${warnings.length})'),
        children: [
          if (warnings.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('الصفحات جاهزة حسب الفحص الآلي'),
            ),
          for (final w in warnings)
            ListTile(
              leading: const Icon(Icons.warning_amber, color: Colors.amber),
              title: Text(w.message),
              subtitle: Text('صفحة ${w.page + 1}'),
              onTap: () => Navigator.pop(ctx, w),
            ),
        ],
      ),
    );
    if (chosen == null || !mounted) return;
    setState(() {
      _multi = false;
      _doc.page = chosen.page;
      _sel = chosen.element;
    });
  }

  static const _alignments = <(IconData, String, String)>[
    (Icons.align_horizontal_right, 'يمين', 'right'),
    (Icons.align_horizontal_center, 'توسيط أفقي', 'center'),
    (Icons.align_horizontal_left, 'يسار', 'left'),
    (Icons.align_vertical_top, 'أعلى', 'top'),
    (Icons.align_vertical_center, 'توسيط رأسي', 'middle'),
    (Icons.align_vertical_bottom, 'أسفل', 'bottom'),
  ];

  static const _moves = <(IconData, String, String)>[
    (Icons.swap_horiz, 'عرض كامل', 'full'),
    (Icons.rotate_right, 'تدوير 15°', 'cw'),
    (Icons.rotate_left, 'عكسي 15°', 'ccw'),
  ];

  void _alignTo(String a) {
    if (_multi) {
      _onChosen(2, (l) => alignElements(l, a));
      return;
    }
    _needSelection((e) => _change(() {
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
        }));
  }

  void _lock() {
    final e = _sel;
    if (e == null) {
      _message('حدد عنصراً أولاً');
      return;
    }
    _change(() => e['locked'] = e['locked'] != true);
  }

  // picked: لون مأخوذ بالقطارة. blend: تفتح على الألوان المتراكبة
  Future<void> _colors({int? picked, bool blend = false}) async {
    final e = _sel;
    final target = await _menu('ألوان وخلفيات', [
      if (e != null && e['type'] != 'image' && e['type'] != 'scene')
        (Icons.palette, 'لون العنصر', 'color'),
      if (e != null && e['type'] == 'text')
        (Icons.format_color_fill, 'خلفية النص', 'bg'),
      (Icons.wallpaper, 'خلفية الصفحات', 'page'),
    ]);
    if (target == null || !mounted) return;
    final choice = picked != null
        ? ColorChoice.solid(picked)
        : await pickColors(context, blend: blend);
    if (choice == null) return;
    _change(() => _paintColors(target, choice, e));
  }

  void _paintColors(String target, ColorChoice choice, Json? e) {
    final solid = choice.solid;
    if (target == 'page' || target == 'bg') {
      final map = target == 'page' ? _doc.data : e!;
      map['bg'] = solid ?? choice.colors.first;
      if (solid != null) {
        map.remove('bgGradient');
      } else {
        map
          ..['bgGradient'] = choice.colors
          ..['bgType'] = choice.type;
      }
      return;
    }
    e!
      ..['gradient'] = solid == null
      ..['color'] = solid ?? choice.colors.first;
    if (solid != null) return;
    e
      ..['color2'] = choice.colors.last
      ..['gradType'] = choice.type
      ..['gradAngle'] = choice.angle;
    if (choice.colors.length > 2) {
      e['color3'] = choice.colors[1];
    } else {
      e.remove('color3');
    }
  }

  // ───── التفاف النص ─────

  static const _wrapModes = {
    'square': 'حول المربع',
    'tight': 'حول شكل الصورة',
    'bands': 'أعلى وأسفل فقط',
    'right': 'النص على اليمين',
    'left': 'النص على اليسار',
    'none': 'بدون التفاف',
  };

  static const _wrappable = [
    'image',
    'scene',
    'quote',
    'clipping',
    'shape',
    'backdrop',
    'draw'
  ];

  static String _wrapOf(Json e) {
    if ((e['push'] ?? (e['type'] == 'image' || e['type'] == 'scene')) !=
        true) {
      return 'none';
    }
    final mode = e['wrapMode'] as String?;
    if (mode != null) return mode;
    return e['type'] == 'image' && e['tight'] != false ? 'tight' : 'square';
  }

  static void _setWrap(Json e, String mode) {
    e
      ..['push'] = mode != 'none'
      ..['tight'] = mode == 'tight';
    if (const ['bands', 'right', 'left'].contains(mode)) {
      e['wrapMode'] = mode;
    } else {
      e.remove('wrapMode');
    }
  }

  // العناصر التي يخصها الأمر: المحدد، أو ما يغطي مربع النص المحدد
  List<Json> _wrapTargets() {
    final e = _sel;
    if (e != null && _wrappable.contains(e['type'])) return [e];
    Rect rect(Json j) => Rect.fromLTWH(
        num_(j, 'x'), num_(j, 'y'), num_(j, 'w'), num_(j, 'h'));
    final all = [
      for (final j in _doc.items.cast<Json>())
        if (_wrappable.contains(j['type'])) j,
    ];
    if (e != null) {
      return [
        for (final j in all)
          if (rect(j).overlaps(rect(e))) j,
      ];
    }
    return all.length == 1 ? all : [];
  }

  Widget _modeTile(
          String label, Widget icon, bool selected, VoidCallback onTap) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 74,
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            color: selected ? _soft : null,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: selected ? _blue : Colors.black12,
                width: selected ? 2 : 1),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              icon,
              const SizedBox(height: 4),
              Text(label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(fontSize: 10, color: _navy)),
            ],
          ),
        ),
      );

  // نافذة سفلية دون تعتيم، ليظهر أثر التغيير على الصفحة مباشرة
  Future<void> _liveSheet(String title,
      List<Widget> Function(void Function(VoidCallback) update) build) async {
    _doc.checkpoint();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Pal.surface,
      barrierColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, refresh) => ConstrainedBox(
          constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.45),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            children: [
              BackHeader(title, onBack: () => Navigator.pop(ctx)),
              const SizedBox(height: 8),
              ...build((change) {
                setState(change);
                refresh(() {});
              }),
            ],
          ),
        ),
      ),
    );
    if (mounted) await _persist();
  }

  Widget _sheetSlider(String label, double value, double max,
          ValueChanged<double> onChanged) =>
      SizedBox(
        height: 34,
        child: Row(
          children: [
            SizedBox(
                width: 88,
                child: Text(label,
                    style: TextStyle(
                        fontSize: 11,
                        color: _navy,
                        fontWeight: FontWeight.w700))),
            Expanded(
              child: Slider(
                  value: value.clamp(0, max).toDouble(),
                  max: max,
                  onChanged: onChanged),
            ),
            SizedBox(
                width: 34,
                child: Text(
                    max <= 1 ? '${(value * 100).round()}%' : '${value.round()}',
                    style: const TextStyle(fontSize: 11, color: _blue))),
          ],
        ),
      );

  Future<void> _wrapMenu() async {
    final targets = _wrapTargets();
    if (targets.isEmpty) {
      _message('ضع صورة أو شكلاً فوق النص ثم حدده');
      return;
    }
    await _liveSheet('التفاف النص', (update) => [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final m in _wrapModes.entries)
                if (m.key != 'tight' ||
                    targets.any((t) => t['type'] == 'image'))
                  _modeTile(
                      m.value,
                      WrapIcon(m.key),
                      _wrapOf(targets.first) == m.key,
                      () => update(() {
                            for (final t in targets) {
                              _setWrap(t, m.key);
                            }
                            if (_sel?['type'] == 'text') _sel!['wrap'] = true;
                          })),
            ],
          ),
          _sheetSlider(
              'المسافة عن النص',
              num_(targets.first, 'wrapGap', 4),
              30,
              (v) => update(() {
                    for (final t in targets) {
                      t['wrapGap'] = v;
                    }
                  })),
        ]);
  }

  // ───── التلاشي ─────

  Future<void> _fadeSheet(Json e) => _liveSheet('تلاشي الصورة', (update) {
        final mode = fadeModeOf(e);
        final tint = e['fadeColor'] as int?;
        return [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final m in fadeModes.entries)
                _modeTile(
                    m.value,
                    FadeIcon(m.key),
                    mode == m.key,
                    () => update(() {
                          e['fadeMode'] = m.key;
                          e.remove('fadeAngle');
                          if (m.key == 'none') {
                            e['fade'] = 0.0;
                          } else if (num_(e, 'fade') <= 0) {
                            e['fade'] = 0.5;
                          }
                        })),
            ],
          ),
          if (mode != 'none') ...[
            _sheetSlider('مقدار التلاشي', num_(e, 'fade'), 1,
                (v) => update(() => e['fade'] = v)),
            _sheetSlider('النعومة', num_(e, 'fadeSoft', 1), 1,
                (v) => update(() => e['fadeSoft'] = v)),
            _sheetSlider('ما يبقى ظاهراً', num_(e, 'fadeMin'), 1,
                (v) => update(() => e['fadeMin'] = v)),
            const Text('يتلاشى إلى:'),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('فاضي (شفاف)'),
                  selected: tint == null,
                  onSelected: (_) => update(() => e.remove('fadeColor')),
                ),
                ChoiceChip(
                  avatar: tint == null
                      ? null
                      : CircleAvatar(backgroundColor: Color(tint)),
                  label: const Text('لون من اختياري'),
                  selected: tint != null,
                  onSelected: (_) async {
                    final choice = await pickColors(context);
                    final color = choice?.solid ?? choice?.colors.first;
                    if (color != null) update(() => e['fadeColor'] = color);
                  },
                ),
              ],
            ),
          ],
        ];
      });

  Future<void> _eyedropper() async {
    final png = await _capture(1.5);
    if (!mounted) return;
    final color = await pickFromImage(context, png);
    if (color != null && mounted) await _colors(picked: color);
  }

  // ───── التكبير ─────

  // إصبعان: تكبير وتحريك معاً من أي مكان، حتى فوق العناصر
  void _fingerDown(PointerDownEvent d) {
    _fingers[d.pointer] = d.localPosition;
    if (_fingers.length != 2) return;
    final p = _fingers.values.toList();
    final inside = _insideKey;
    _insidePinch = inside == null ? null : num_(_sel!, '${inside}Zoom', 1);
    if (inside != null) _doc.checkpoint();
    _pinchStart = _zoom.value.clone();
    _pinchSpan = max(1.0, (p[0] - p[1]).distance);
    _pinchCenter = (p[0] + p[1]) / 2;
    setState(() {
      _pinching = true;
      final resizing = _resizing, start = _resizeStart;
      if (resizing != null && start != null) {
        for (final k in ['x', 'y', 'w', 'h', 'size']) {
          if (start[k] != null) resizing[k] = start[k];
        }
        _resizing = _resizeStart = null;
      }
      // العنصر الذي تحرك بالإصبع الأول يرجع مكانه
      for (final m in _dragFrom.entries) {
        m.key
          ..['x'] = m.value.dx
          ..['y'] = m.value.dy;
      }
      _stroke.clear();
    });
  }

  void _fingerMove(PointerMoveEvent d) {
    if (!_fingers.containsKey(d.pointer)) return;
    _fingers[d.pointer] = d.localPosition;
    final start = _pinchStart;
    if (start == null || _fingers.length < 2) return;
    final p = _fingers.values.toList();
    final pinch = _insidePinch, inside = _insideKey;
    if (pinch != null && inside != null) {
      setState(() => _sel!['${inside}Zoom'] =
          (pinch * (p[0] - p[1]).distance / _pinchSpan).clamp(0.5, 5.0));
      return;
    }
    final from = start.getMaxScaleOnAxis();
    final to =
        (from * (p[0] - p[1]).distance / _pinchSpan).clamp(0.5, 8.0).toDouble();
    final center = (p[0] + p[1]) / 2;
    _zoom.value = Matrix4.identity()
      ..translate(center.dx, center.dy)
      ..scale(to / from)
      ..translate(-_pinchCenter.dx, -_pinchCenter.dy)
      ..multiply(start);
  }

  void _fingerUp(PointerEvent d) {
    _fingers.remove(d.pointer);
    if (_fingers.length < 2) {
      _pinchStart = null;
      if (_insidePinch != null) {
        _insidePinch = null;
        _persist();
      }
    }
    if (_fingers.isEmpty) {
      _dragFrom.clear();
      if (_pinching) setState(() => _pinching = false);
    }
  }

  bool get _maskOpen =>
      (_dock == 'mask' || _dock == 'path') &&
      _sel != null &&
      (_dock == 'path') == (_sel!['type'] == 'path') &&
      !_multi &&
      _sel!['locked'] != true;

  // مفاتيح الصورة القابلة للتحريك الآن داخل العنصر المحدد
  String? get _insideKey {
    if (!_maskOpen || _maskMode != 'image') return null;
    final e = _sel!;
    return e['type'] == 'image'
        ? 'img'
        : e['fillImage'] != null
            ? 'fillImage'
            : e['paperImage'] != null
                ? 'paperImage'
                : null;
  }

  // طبقة التحكم بالقناع فوق العنصر: النقاط أو الرسم أو تحريك الصورة
  Widget _maskLayer(Json e) {
    return ValueListenableBuilder<Matrix4>(
      valueListenable: _zoom,
      builder: (context, _, __) {
        final hs = (24 / _viewScale).clamp(8.0, 60.0).toDouble();
        final w = max(1.0, num_(e, 'w')), h = max(1.0, num_(e, 'h'));
        final pad = hs * 2;
        final fx = e['flipX'] == true, fy = e['flipY'] == true;
        Offset place(double x, double y) =>
            Offset(pad + (fx ? 1 - x : x) * w, pad + (fy ? 1 - y : y) * h);
        final isPath = e['type'] == 'path';
        final closed = !isPath || e['closed'] == true;
        final mask = e['mask'] as Map?;
        final paths = isPath
            ? [nodesOf(e)]
            : mask == null
                ? <MaskContour>[]
                : contoursOf(mask);

        void write() => isPath
            ? e['nodes'] = paths[0]
            : e['mask'] = <String, dynamic>{...mask!, 'paths': paths};

        // part: صفر للنقطة، و2 لمقبض الدخول، و4 لمقبض الخروج
        Widget handle(int c, int i, int part) {
          final n = paths[c][i];
          final at = place(n[part], n[part + 1]);
          final anchor = part == 0;
          final picked = _node == (c, i);
          final side = anchor ? hs * 1.3 : hs;
          return Positioned(
            left: at.dx - side / 2,
            top: at.dy - side / 2,
            width: side,
            height: side,
            child: _FineDrag(
              child: GestureDetector(
                key: ValueKey('node-$c-$i-$part'),
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _node = (c, i)),
                onPanStart: (_) {
                  _doc.checkpoint();
                  setState(() => _node = (c, i));
                },
                onPanUpdate: (d) => setState(() {
                  final dx = (fx ? -1 : 1) * d.delta.dx / w;
                  final dy = (fy ? -1 : 1) * d.delta.dy / h;
                  // سحب النقطة يحمل مقبضيها معها
                  for (final k in anchor ? const [0, 2, 4] : [part]) {
                    n[k] = (n[k] + dx).clamp(-0.3, 1.3);
                    n[k + 1] = (n[k + 1] + dy).clamp(-0.3, 1.3);
                  }
                  write();
                }),
                onPanEnd: (_) => _persist(),
                child: Center(
                  child: Container(
                    width: anchor ? hs * 0.6 : hs * 0.4,
                    height: anchor ? hs * 0.6 : hs * 0.4,
                    decoration: BoxDecoration(
                        color: anchor
                            ? (picked ? const Color(0xFFFF9500) : _blue)
                            : Colors.white,
                        shape: anchor ? BoxShape.circle : BoxShape.rectangle,
                        border: Border.all(
                            color: anchor ? Colors.white : _blue,
                            width: hs * 0.08)),
                  ),
                ),
              ),
            ),
          );
        }

        final picked = _node;
        return Stack(children: [
          Positioned(
            left: 16 + num_(e, 'x') - pad,
            top: 16 + num_(e, 'y') - pad,
            width: w + pad * 2,
            height: h + pad * 2,
            child: Transform.rotate(
              angle: num_(e, 'angle') * pi / 180,
              child: Stack(children: [
                if (_maskMode == 'draw') ...[
                  Positioned(
                    left: pad,
                    top: pad,
                    width: w,
                    height: h,
                    child: _FineDrag(
                      child: GestureDetector(
                        key: const ValueKey('mask-sketch'),
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (d) => setState(() => _sketch
                          ..clear()
                          ..add(d.localPosition)),
                        onPanUpdate: (d) =>
                            setState(() => _sketch.add(d.localPosition)),
                        onPanEnd: (_) => _finishSketch(e),
                        child:
                            CustomPaint(painter: LivePainter(List.of(_sketch))),
                      ),
                    ),
                  ),
                ] else if (_maskMode == 'image') ...[
                  Positioned(
                    left: pad,
                    top: pad,
                    width: w,
                    height: h,
                    child: _FineDrag(
                      child: GestureDetector(
                        key: const ValueKey('mask-pan'),
                        behavior: HitTestBehavior.opaque,
                        onPanStart: (_) => _doc.checkpoint(),
                        onPanUpdate: (d) => setState(() {
                          final key = _insideKey;
                          if (key == null || _pinching) return;
                          e['${key}X'] = (num_(e, '${key}X') +
                                  (fx ? -1 : 1) * d.delta.dx / w)
                              .clamp(-1.5, 1.5);
                          e['${key}Y'] = (num_(e, '${key}Y') +
                                  (fy ? -1 : 1) * d.delta.dy / h)
                              .clamp(-1.5, 1.5);
                        }),
                        onPanEnd: (_) => _persist(),
                        child: DecoratedBox(
                            decoration: BoxDecoration(
                                border: Border.all(
                                    color: _blue, width: hs * 0.08))),
                      ),
                    ),
                  ),
                ] else ...[
                  Positioned(
                    left: pad,
                    top: pad,
                    width: w,
                    height: h,
                    child: IgnorePointer(
                      child: Transform.flip(
                        flipX: fx,
                        flipY: fy,
                        child: CustomPaint(
                            painter: _MaskOutline(paths, _blue, hs * 0.08,
                                picked, '${e['mask']}|${e['nodes']}|$closed',
                                closed: closed)),
                      ),
                    ),
                  ),
                  for (var c = 0; c < paths.length; c++)
                    for (var i = 0; i < paths[c].length; i++) handle(c, i, 0),
                  if (picked != null &&
                      picked.$1 < paths.length &&
                      picked.$2 < paths[picked.$1].length) ...[
                    for (final part in const [2, 4])
                      if (paths[picked.$1][picked.$2][part] !=
                              paths[picked.$1][picked.$2][0] ||
                          paths[picked.$1][picked.$2][part + 1] !=
                              paths[picked.$1][picked.$2][1])
                        handle(picked.$1, picked.$2, part),
                  ],
                ],
              ]),
            ),
          ),
        ]);
      },
    );
  }

  void _finishSketch(Json e) {
    final w = max(1.0, num_(e, 'w')), h = max(1.0, num_(e, 'h'));
    if (e['type'] == 'path') return _finishPath(e, w, h);
    final mask = freehandMask([
      for (final p in _sketch)
        Offset(
            (e['flipX'] == true ? 1 - p.dx / w : p.dx / w).clamp(0.0, 1.0),
            (e['flipY'] == true ? 1 - p.dy / h : p.dy / h).clamp(0.0, 1.0))
    ]);
    setState(_sketch.clear);
    if (mask == null) return;
    _change(() {
      e['mask'] = mask;
      e.remove('clipShape');
      e.remove('radius');
    });
    setState(() => _maskMode = 'nodes');
  }

  // الرسم بالإصبع يصير مساراً، ومربع العنصر يضيق عليه
  void _finishPath(Json e, double w, double h) {
    final drawn = freehandPath([
      for (final p in _sketch)
        Offset(e['flipX'] == true ? w - p.dx : p.dx,
            e['flipY'] == true ? h - p.dy : p.dy)
    ]);
    setState(_sketch.clear);
    if (drawn == null) return;
    _change(() {
      e['nodes'] = drawn.nodes;
      e['closed'] = drawn.closed;
      final r = drawn.bounds;
      // المركز الجديد يُدار مع العنصر حتى يبقى الرسم مكانه
      final a = num_(e, 'angle') * pi / 180;
      final d = r.center - Offset(w / 2, h / 2);
      final cx = num_(e, 'x') + w / 2 + d.dx * cos(a) - d.dy * sin(a);
      final cy = num_(e, 'y') + h / 2 + d.dx * sin(a) + d.dy * cos(a);
      e['x'] = cx - r.width / 2;
      e['y'] = cy - r.height / 2;
      e['w'] = r.width;
      e['h'] = r.height;
    });
    setState(() => _maskMode = 'nodes');
  }

  Future<void> _addPath() async {
    final choice = await pickPath(context);
    if (choice == null || !mounted) return;
    final draw = choice < 0;
    final preset = pathPresets[draw ? 0 : choice];
    final w = _doc.contentWidth * (draw ? 1 : preset.width);
    final h = draw ? w * 0.8 : w * preset.aspect;
    _insert([
      pathElement(preset, (_doc.w - w) / 2, (_doc.h - h) / 2, w, h),
    ]);
    setState(() {
      _dock = 'path';
      _maskMode = draw ? 'draw' : 'shapes';
      _node = null;
      _cat = null;
    });
  }

  // رأس صفحة داخلية: يضاف لهذه الصفحة أو لكل الصفحات بعد الأولى
  Future<void> _pageHeader([Json? old]) async {
    final result = await Navigator.push<HeaderResult>(
        context,
        MaterialPageRoute(
            builder: (_) => HeaderStudio(
                initial: old == null
                    ? (newHeader()..['number'] = '${_doc.page + 1}')
                    : (old['header'] as Map).cast<String, dynamic>())));
    if (result == null || !mounted) return;
    final data = result.data;
    final height = _doc.contentWidth * (data['ratio'] as num);
    Json make(int page) => box(
        'header',
        pageMargin,
        data['flipV'] == true ? _doc.h - pageMargin * 0.4 - height : 8,
        _doc.contentWidth,
        height,
        {
          'header': <String, dynamic>{...data, 'number': '${page + 1}'},
        });

    if (result.allPages && _doc.pages.length > 1) {
      _apply(() {
        _doc.checkpoint();
        for (var i = 1; i < _doc.pages.length; i++) {
          final items = _doc.pages[i] as List<dynamic>;
          // الرأس السابق في نفس الموضع (أعلى أو أسفل) يُستبدل
          items.removeWhere((x) =>
              x['type'] == 'header' &&
              (x['header']['flipV'] == true) == (data['flipV'] == true));
          items.add(make(i));
        }
        _sel = null;
      });
      _message('أضيف الرأس إلى ${_doc.pages.length - 1} صفحة داخلية');
      return;
    }
    if (old != null) {
      _apply(() {
        _doc.checkpoint();
        if (data['ratio'] != old['header']['ratio']) {
          old['h'] = num_(old, 'w') * (data['ratio'] as num);
        }
        old['header'] = data;
      });
    } else {
      final added = make(_doc.page);
      added['header']['number'] = data['number'];
      _insert([added]);
    }
    if (result.allPages) {
      _message('لا توجد صفحات داخلية بعد. أضيف الرأس لهذه الصفحة');
    }
  }

  // إطار صور منحني: يفتح استديوه ثم يوضع في الصفحة عنصراً كغيره
  Future<void> _collage([Json? old]) async {
    final data = await Navigator.push<CollageData>(
        context,
        MaterialPageRoute(
            builder: (_) => CollageStudio(
                initial: old == null
                    ? newCollage()
                    : (old['collage'] as Map).cast<String, dynamic>())));
    if (data == null || !mounted) return;
    if (old != null) {
      _apply(() => old['collage'] = data);
      return;
    }
    final side = _doc.contentWidth * 0.9;
    _insert([
      box('collage', (_doc.w - side) / 2, max(0, (_doc.h - side) / 2), side,
          side, {'collage': data, 'tight': false}),
    ]);
  }

  // قص صورة بشكل المسار. الصورة تأخذ مربع المسار وزاويته
  Future<void> _clipToPath(Json path, bool fresh) async {
    final area = Rect.fromLTWH(num_(path, 'x'), num_(path, 'y'),
        num_(path, 'w'), num_(path, 'h'));
    Json? target;
    var most = 0.0;
    if (!fresh) {
      for (final e in _doc.items.cast<Json>()) {
        if (e['type'] != 'image' || e['locked'] == true) continue;
        final over = area.intersect(Rect.fromLTWH(
            num_(e, 'x'), num_(e, 'y'), num_(e, 'w'), num_(e, 'h')));
        final size = max(0.0, over.width) * max(0.0, over.height);
        if (size > most) {
          most = size;
          target = e;
        }
      }
      if (target == null) {
        _message('لا توجد صورة تحت المسار، اختر «صورة جديدة»');
        return;
      }
    }
    String? file;
    if (fresh) {
      file = await BackgroundManager.fromGallery();
      if (file == null || !mounted) return;
    }
    _apply(() {
      final image = target ??
          box('image', 0, 0, 1, 1,
              {'path': file, 'fit': 'cover', 'tight': false});
      image
        ..['x'] = path['x']
        ..['y'] = path['y']
        ..['w'] = path['w']
        ..['h'] = path['h']
        ..['angle'] = num_(path, 'angle')
        ..['flipX'] = path['flipX'] == true
        ..['flipY'] = path['flipY'] == true
        ..['mask'] = maskOf('مسار', [nodesOf(path)])
        ..remove('clipShape')
        ..remove('radius')
        ..remove('base');
      if (target == null) {
        _doc.addAll([image]);
      }
      // الصورة تحت الخط مباشرة
      _doc.items.remove(image);
      _doc.items.insert(_doc.items.indexOf(path), image);
    });
    _message('قُصت الصورة على شكل المسار');
  }

  // صورة من الاستديو داخل قناع مباشرة
  Future<void> _maskedImage() async {
    final path = await BackgroundManager.fromGallery();
    if (path == null || !mounted) return;
    final side = _doc.w * 0.6;
    _insert([
      box('image', (_doc.w - side) / 2, (_doc.h - side) / 2, side, side, {
        'path': path,
        'fit': 'cover',
        'tight': false,
        'mask': namedMask('دائرة'),
      })
    ]);
    setState(() {
      _dock = 'mask';
      _maskMode = 'shapes';
      _cat = null;
    });
  }

  void _zoomTo(double scale) {
    final s = scale.clamp(0.5, 8.0).toDouble();
    _zoom.value = Matrix4.identity()
      ..translate(_view.width / 2 * (1 - s), _view.height / 2 * (1 - s))
      ..scale(s);
  }

  void _zoomBy(double factor) =>
      _zoomTo(_zoom.value.getMaxScaleOnAxis() * factor);

  // ───── الملفات والتصدير ─────

  void _newProject() => _apply(() {
        _doc.load(NewsDoc().encode());
        _name = null;
        _sel = null;
      });

  Future<void> _save() async {
    final info = _doc.data['info'] as Map?;
    _name ??= await _ask(
        'اسم المشروع',
        info == null
            ? 'جريدتي'
            : '${info['name']} ${info['number'] ?? ''}'.trim());
    if (_name == null || _name!.isEmpty) {
      _name = null;
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$prefix$_name', _doc.encode());
    await prefs.setInt(
        'paper_time_$_name', DateTime.now().millisecondsSinceEpoch);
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
                  if (!await confirmDelete(ctx, k.substring(prefix.length))) {
                    return;
                  }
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

  Future<Uint8List> _capture([double pixelRatio = 3]) async {
    for (final item in _doc.items) {
      final e = item as Json;
      if (e['type'] == 'image') {
        await precacheImage(FileImage(File(e['path'] as String)), context);
        final second = fxImage(e);
        if (second != null && mounted && File(second).existsSync()) {
          await precacheImage(FileImage(File(second)), context);
        }
      } else if (e['type'] == 'collage') {
        for (final path in collagePhotos(e['collage'] as Map)) {
          if (mounted && File(path).existsSync()) {
            await precacheImage(FileImage(File(path)), context);
          }
        }
      } else if (e['type'] == 'clipping') {
        for (final path in clippingImages(e)) {
          await ClipPhotos.instance.load(path);
        }
      }
      if (e['fillImage'] != null) {
        await ClipPhotos.instance.load(e['fillImage'] as String);
      }
    }
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        _canvas.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data!.buffer.asUint8List();
  }

  // الصفحة بدون لون الخلفية
  Future<Uint8List> _captureClear([double pixelRatio = 3]) async {
    setState(() => _clear = true);
    try {
      return await _capture(pixelRatio);
    } finally {
      if (mounted) setState(() => _clear = false);
    }
  }

  // يلتقط الصفحات المطلوبة واحدة واحدة ثم يعود للصفحة الحالية
  Future<List<Uint8List>> _render(List<int> pages,
      {double pixelRatio = 3, bool clear = false}) async {
    final current = _doc.page;
    // حد أقصى للضلع حتى لا تنفد الذاكرة في المقاسات الكبيرة
    final ratio = min(pixelRatio, exportLimit / max(_doc.w, _doc.h));
    final out = <Uint8List>[];
    try {
      for (final i in pages) {
        setState(() {
          _doc.page = i;
          _sel = null;
        });
        final png =
            clear ? await _captureClear(ratio) : await _capture(ratio);
        out.add(png);
      }
    } finally {
      if (mounted) setState(() => _doc.page = current);
    }
    return out;
  }

  // الصفحات المتقابلة تلتقط معاً، وغيرها صفحة صفحة
  List<List<int>> _groups(ExportOptions o) =>
      o.spreads ? spreadGroups(o.pages) : [for (final p in o.pages) [p]];

  Future<List<Uint8List>> _files(ExportOptions o, List<List<int>> groups) async {
    final out = <Uint8List>[];
    for (final group in groups) {
      final captured = await _render(group,
          pixelRatio: o.dpi / 72, clear: o.clear);
      out.add(await encodeOutput(captured, o));
    }
    return out;
  }

  Future<Uint8List> _pdf({ExportOptions? o, double pixelRatio = 3}) async {
    final groups = o == null
        ? [for (var i = 0; i < _doc.pages.length; i++) [i]]
        : _groups(o);
    final pdf = pw.Document(
        title: o == null || o.title.isEmpty ? null : o.title,
        author: o == null || o.author.isEmpty ? null : o.author);
    for (final group in groups) {
      var images = await _render(group,
          pixelRatio: o == null ? pixelRatio : o.dpi / 72);
      // الجودة العالية تبقى PNG داخل PDF، وما دونها JPG لتصغير الملف
      final compressed = o != null && o.quality < 92;
      if (compressed || images.length > 1) {
        images = [
          await encodeOutput(
              images,
              ExportOptions(
                  format: compressed ? 'jpg' : 'png',
                  pages: group,
                  dpi: o!.dpi,
                  quality: o.quality,
                  sampling: o.sampling,
                  clear: false,
                  action: o.action))
        ];
      }
      pdf.addPage(pw.Page(
        pageFormat: PdfPageFormat(_doc.w * group.length, _doc.h),
        margin: pw.EdgeInsets.zero,
        build: (_) =>
            pw.Image(pw.MemoryImage(images.single), fit: pw.BoxFit.fill),
      ));
    }
    return pdf.save();
  }

  // حجم الملفات الناتجة بالبايت دون حفظها
  Future<int> _measure(ExportOptions o) async {
    if (o.format == 'pdf') return (await _pdf(o: o)).length;
    final files = await _files(o, _groups(o));
    return files.fold<int>(0, (sum, f) => sum + f.length);
  }

  Future<void> _showPdf(Uint8List bytes) async {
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
        await _showPdf(await _pdf());
      }
    } catch (e) {
      _message('فشل: $e');
    }
  }

  Future<void> _export() async {
    setState(() => _sel = null);
    final o = await showExportSheet(context, _doc.pages.length, _doc.page,
        width: _doc.w,
        height: _doc.h,
        title: _name ?? '',
        estimate: _measure);
    if (o == null || !mounted) return;
    try {
      if (o.action == 'preview' || o.format == 'pdf') {
        final bytes = await _pdf(o: o);
        if (o.action == 'preview') {
          await _showPdf(bytes);
        } else if (o.action == 'share') {
          await Printing.sharePdf(bytes: bytes, filename: 'newspaper.pdf');
        } else {
          final path = await FilePicker.platform
              .saveFile(fileName: 'newspaper.pdf', bytes: bytes);
          if (path != null) _message('تم حفظ الملف');
        }
        return;
      }
      final groups = _groups(o);
      final images = await _files(o, groups);
      String name(int i) =>
          'newspaper_page${groups[i].map((p) => p + 1).join('-')}.${o.format}';
      if (o.action == 'share') {
        final files = <XFile>[];
        for (var i = 0; i < images.length; i++) {
          final path =
              await ProjectStorage.saveFile('exports', name(i), images[i]);
          files.add(XFile(path,
              mimeType:
                  'image/${o.format == 'jpg' ? 'jpeg' : o.format}'));
        }
        await Share.shareXFiles(files);
      } else {
        var saved = 0;
        for (var i = 0; i < images.length; i++) {
          final path = await FilePicker.platform
              .saveFile(fileName: name(i), bytes: images[i]);
          if (path == null) break;
          saved++;
        }
        if (saved > 0) _message('حُفظ $saved من ${images.length}');
      }
    } catch (e) {
      _message('فشل التصدير: $e');
    }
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

  // ───── أدوات العنصر المحدد ─────

  // تغييرات السحب المتتالية لنفس الخاصية خطوة تراجع واحدة
  void _dockEdit(String tag, VoidCallback change) {
    final now = DateTime.now();
    final key = '$tag${identityHashCode(_sel)}';
    if (key != _editTag || now.difference(_editAt).inMilliseconds > 700) {
      _doc.checkpoint();
    }
    _editTag = key;
    _editAt = now;
    _apply(change);
  }

  void _openDock(String tool) => setState(() {
        _browse = false;
        _dock = _dock == tool ? null : tool;
        _dockTarget = null;
        _dockImage = false;
        _side = false;
        _maskMode = 'shapes';
        _node = null;
        _cat = null;
        _showPanel = false;
        _align = false;
      });

  void _reset(Json e) => _change(() {
        // العنصر المقصوص يرجع صورة كاملة
        if (e['cutSource'] != null) {
          e['path'] = e['cutSource'];
          for (final k in const [
            'cutSource', 'cutMask', 'cutFeather', 'cutShrink', 'fit'
          ]) {
            e.remove(k);
          }
        }
        for (final k in lookKeys) {
          e.remove(k);
        }
        e['angle'] = 0;
        resetSize(e);
      });

  Future<void> _straighten(Json e) async {
    final result =
        await Navigator.push<({String path, int w, int h})>(
            context,
            MaterialPageRoute(
                builder: (_) => StraightenScreen(e['path'] as String)));
    if (result == null || !mounted) return;
    _change(() {
      e['original'] ??= e['path'];
      e['path'] = result.path;
      e['h'] = num_(e, 'w') * result.h / result.w;
      forgetSize(e);
    });
    _loadContours();
  }

  // شريط جانبي بجوار الصفحة حتى يبقى التصميم ظاهراً
  void _openLayers() => setState(() {
        _side = !_side;
        _dock = null;
        _cat = null;
        _showPanel = false;
      });

  DockHost _host(Json e) => DockHost(
        doc: _doc,
        element: e,
        edit: _dockEdit,
        close: () => setState(() => _dock = null),
        duplicate: () => _apply(() => _sel = _doc.duplicate(e)),
        delete: () => _delete(e),
        reset: () => _reset(e),
        order: (to) => _order((i) => switch (to) {
              'front' => _doc.items.length - 1,
              'back' => 0,
              'up' => i + 1,
              _ => i - 1,
            }),
        zoomView: (k) => k == 0 ? _zoomTo(1) : _zoomBy(k),
        cropImage: _crop,
        pickImage: BackgroundManager.fromGallery,
        maskMode: _maskMode,
        setMaskMode: (m) => setState(() {
          _maskMode = m;
          _node = null;
          _sketch.clear();
        }),
        node: _node,
        pickNode: (n) => setState(() => _node = n),
        clipToPath: (fresh) => _clipToPath(e, fresh),
        straighten: () => _straighten(e),
        cutout: () => _cutout(e),
        eyedropper: () async {
          final png = await _capture(1.5);
          if (!mounted) return null;
          return pickFromImage(context, png);
        },
      );

  // أدوات العنصر المحدد: فروع في صف واحد
  Widget _dockBar(Json e, bool single) {
    final actions = <String, (IconData, String, VoidCallback)>{
      if (e['type'] == 'text')
        'shapes': (Icons.view_column, 'أعمدة/شكل', () => _openDock('shapes')),
      for (final (key, label, icon) in dockTools)
        // المسار له أدواته، وأدوات الصورة لا تنطبق عليه
        if (switch (e['type']) {
          'path' => !const ['mask', 'persp', 'stroke', 'cut', 'fx'].contains(key),
          // تلوين الإطار وقصه من استديوه
          'collage' =>
            !const ['path', 'mask', 'stroke', 'cut', 'color', 'fx']
                .contains(key),
          'header' =>
            !const ['path', 'mask', 'stroke', 'cut', 'color', 'fx']
                .contains(key),
          // التأثيرات للصور
          'image' => key != 'path',
          _ => key != 'path' && key != 'fx',
        })
          key: (icon, label, () => _openDock(key)),
      if (e['type'] == 'text')
        'type': (
          Icons.text_format,
          'تنسيق',
          () => setState(() {
                _dock = null;
                _cat = 'font';
                _quickColors = false;
              })
        ),
      if (e['type'] == 'collage')
        'frames': (Icons.filter_vintage, 'تعديل الإطار', () => _collage(e)),
      if (e['type'] == 'header')
        'header': (Icons.web_asset, 'تعديل الرأس', () => _pageHeader(e)),
      if (e['type'] == 'clipping')
        'clip': (Icons.edit_note, 'القصاصة', () => _editClipping(e)),
      'layers': (Icons.layers, 'الطبقات', _openLayers),
    };
    // كل الأدوات في شبكة واحدة بشكل الأقسام الرئيسية
    final keys = [
      for (final k in _elementOrder)
        if (actions.containsKey(k)) k
    ];
    return _navPanel(
      key: const ValueKey('dock'),
      single: single,
      leading: _leading(Icons.check, 'تم', const ValueKey('tool-done'),
          () => setState(() {
                _sel = _dock = null;
                _browse = false;
              })),
      title: 'أدوات العنصر',
      trailing: _leading(Icons.grid_view, 'الأقسام',
          const ValueKey('dock-sections'), () => setState(() {
                _browse = true;
                _dock = null;
              })),
      body: _commandGrid([
        for (final (n, k) in keys.indexed)
          _barItem(actions[k]!.$1, actions[k]!.$2, actions[k]!.$3,
              key: ValueKey('tool-$k'),
              active: _dock == k,
              color: _tileColor(n)),
      ], single: single),
    );
  }

  Widget _element(Json e) {
    final selected = identical(_sel, e) || (_multi && _picked.contains(e));
    final locked = e['locked'] == true;
    double snap(double v) => _grid ? (v / 10).round() * 10.0 : v;
    void select() => setState(() {
          // لمس عنصر آخر يعرض أدواته، إلا إذا اختار المستخدم قسماً بعد اللمسة
          if (!_multi && !identical(_sel, e) && !_align && _cat == _touchCat) {
            _cat = null;
          }
          _sel = e;
          _browse = false;
        });
    void tap() {
      final from = _linkFrom;
      if (from != null && e['type'] == 'text' && !identical(from, e)) {
        _linkFrom = null;
        _change(() {
          linkBoxes(_doc, from, e);
          _sel = from;
        });
        _message('تم الربط: النص الزائد يكمل في المربع الثاني');
        return;
      }
      if (!_multi) return select();
      final group = withGroup(_doc.items, e);
      setState(() {
        if (_picked.contains(e)) {
          _picked.removeAll(group);
        } else {
          _picked.addAll(group);
        }
      });
    }

    // ما يتحرك مع العنصر: المحدد كله، أو مجموعته
    List<Json> moving() => [
          for (final m in _multi && _picked.contains(e)
              ? _chosen
              : withGroup(_doc.items, e))
            if (m['locked'] != true) m,
        ];
    // المسار يُلمس على خطه فقط، فلا يحجب ما داخل القوس
    Widget hit(Widget child) =>
        e['type'] == 'path' ? PathHit(e, child: child) : child;
    return Positioned(
      key: ObjectKey(e),
      left: snap(num_(e, 'x')),
      top: snap(num_(e, 'y')),
      width: max(1.0, num_(e, 'w')),
      height: max(1.0, num_(e, 'h')),
      child: hit(Listener(
        onPointerDown: (_) => _touchCat = _cat,
        child: GestureDetector(
        behavior: e['type'] == 'frame'
            ? HitTestBehavior.deferToChild
            : HitTestBehavior.opaque,
        onTap: tap,
        onDoubleTap: () {
          if (e['type'] == 'header') {
            select();
            _pageHeader(e);
          } else if (e['type'] == 'collage') {
            select();
            _collage(e);
          } else if (e['type'] == 'text') {
            _editText(e);
          } else if (e['type'] == 'clipping') {
            select();
            _editClipping(e);
          } else {
            select();
            _showTab(e['type'] == 'image' ? 'image' : 'general');
          }
        },
        onPanStart: locked
            ? null
            : (_) {
                if (_pinching) return;
                _doc.checkpoint();
                if (!_multi) select();
                for (final m in moving()) {
                  _dragFrom[m] = Offset(num_(m, 'x'), num_(m, 'y'));
                }
              },
        onPanUpdate: locked
            ? null
            : (d) => setState(() {
                  if (_pinching) return;
                  for (final m in moving()) {
                    m['x'] = num_(m, 'x') + d.delta.dx;
                    m['y'] = num_(m, 'y') + d.delta.dy;
                  }
                }),
        onPanEnd: locked ? null : (_) => _persist(),
        child: Stack(
          fit: StackFit.expand,
          children: [
            elementContent(e, _doc.items, selected: selected),
            if (_multi && selected)
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0x220F52D9),
                    border: Border.all(color: _blue, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
      ),
      )),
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

  // حالة العنصر وموضع الإصبع عند بدء سحب مقبض
  Json? _resizing, _resizeStart;
  Offset _resizeFrom = Offset.zero;

  Offset _onPage(Offset global) =>
      (_canvas.currentContext!.findRenderObject()! as RenderBox)
          .globalToLocal(global);

  void _resizeDown(Json e, Offset global) {
    _resizeStart = Map<String, dynamic>.of(e);
    _resizeFrom = _onPage(global);
  }

  void _resizeBegin(Json e) {
    _doc.checkpoint();
    beginTransform(e);
    setState(() => _resizing = e);
  }

  void _resizeMove(Json e, int sx, int sy, Offset global) {
    final start = _resizeStart;
    if (start == null || _pinching) return;
    final d = _onPage(global) - _resizeFrom;
    // المسافة بإحداثيات العنصر المدور
    final a = -num_(start, 'angle') * pi / 180;
    setState(() => transformElement(
        e,
        start,
        sx,
        sy,
        Offset(d.dx * cos(a) - d.dy * sin(a),
            d.dx * sin(a) + d.dy * cos(a))));
  }

  void _resizeEnd() {
    setState(() => _resizing = _resizeStart = null);
    _persist();
  }

  void _toggleRatio(Json e) => _change(
      () => e['lockRatio'] = e['lockRatio'] != true);

  // ───── لوحة الحجم ─────

  Future<void> _sizeSheet(Json e) => _liveSheet('الحجم', (update) {
        Widget side(String key, String label) => OutlinedButton(
              key: ValueKey('size-$key'),
              onPressed: () async {
                final v = await _ask(label, num_(e, key).round().toString());
                final n = double.tryParse(v ?? '');
                if (n == null || !n.isFinite || !mounted) return;
                update(() => setSide(e,
                    width: key == 'w' ? n : null,
                    height: key == 'h' ? n : null));
              },
              child: Text('$label: ${num_(e, key).round()}'),
            );
        return [
          SwitchListTile(
            dense: true,
            title: const Text('قفل تناسب الأبعاد'),
            subtitle: Text(e['lockRatio'] == true
                ? 'العرض والارتفاع يتغيران معاً'
                : 'تحجيم حر: كل بعد وحده'),
            value: e['lockRatio'] == true,
            onChanged: (v) => update(() => e['lockRatio'] = v),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              side('w', 'العرض'),
              side('h', 'الارتفاع'),
              OutlinedButton.icon(
                icon: const Icon(Icons.restart_alt, size: 18),
                label: const Text('الحجم الأصلي'),
                onPressed: () => update(() => resetSize(e)),
              ),
            ],
          ),
          _sheetSlider('التدوير', num_(e, 'angle') % 360, 360,
              (v) => update(() => e['angle'] = v)),
        ];
      });

  // زاوية المنظور i. مع القلب تظهر في الجهة المقابلة
  Widget _corner(Json e, int i, Offset at, double pad, double hs, double w,
      double h) {
    final fx = e['flipX'] == true, fy = e['flipY'] == true;
    final shown = Offset(fx ? w - at.dx : at.dx, fy ? h - at.dy : at.dy);
    return Positioned(
      left: pad + shown.dx - hs * 0.7,
      top: pad + shown.dy - hs * 0.7,
      width: hs * 1.4,
      height: hs * 1.4,
      child: _FineDrag(
        child: GestureDetector(
          key: ValueKey('persp-$i'),
          behavior: HitTestBehavior.opaque,
          onPanStart: (_) => _doc.checkpoint(),
          onPanUpdate: (d) => setState(() {
            final p = perspectiveOf(e);
            p[i * 2] = (p[i * 2] + (fx ? -1 : 1) * d.delta.dx / w)
                .clamp(-0.45, 0.45);
            p[i * 2 + 1] = (p[i * 2 + 1] + (fy ? -1 : 1) * d.delta.dy / h)
                .clamp(-0.45, 0.45);
            e..remove('tiltX')..remove('tiltY');
            e['persp'] = p;
          }),
          onPanEnd: (_) => _persist(),
          child: Center(
            child: Container(
              width: hs * 0.95,
              height: hs * 0.95,
              decoration: BoxDecoration(
                  color: const Color(0x66FFFFFF),
                  shape: BoxShape.circle,
                  border: Border.all(color: _blue, width: hs * 0.1)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _overlay(Json e) {
    return ValueListenableBuilder<Matrix4>(
      valueListenable: _zoom,
      builder: (context, _, __) {
        final hs = (24 / _viewScale).clamp(10.0, 70.0).toDouble();
        final pad = hs * 3;
        final w = max(1.0, num_(e, 'w'));
        final h = max(1.0, num_(e, 'h'));
        final locked = e['locked'] == true;
        final ratio = e['lockRatio'] == true;
        double snap(double v) => _grid ? (v / 10).round() * 10.0 : v;
        // العنصر الصغير: تتباعد المقابض حوله حتى لا تتراكب
        final ex = max(0.0, (hs * 3 - w) / 2);
        final ey = max(0.0, (hs * 3 - h) / 2);
        // الأوامر فوق العنصر، وقرب أعلى الصفحة تنزل تحته
        final barY =
            num_(e, 'y') - ey < hs * 2.4 ? h + ey + hs * 1.7 : -ey - hs * 1.7;

        Widget dot(double cx, double cy, Widget child, {double area = 1.3}) =>
            Positioned(
              left: pad + cx - hs * area / 2,
              top: pad + cy - hs * area / 2,
              width: hs * area,
              height: hs * area,
              child: child,
            );

        Widget round(Color color, IconData icon, double size) => Center(
              child: Container(
                width: size,
                height: size,
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(icon, size: size * 0.65, color: Colors.white),
              ),
            );

        Widget button(String key, double cx, IconData icon, Color color,
                {VoidCallback? onTap,
                void Function(DragUpdateDetails)? onDrag}) =>
            dot(
              cx,
              barY,
              GestureDetector(
                key: ValueKey(key),
                behavior: HitTestBehavior.opaque,
                onTap: onTap,
                onPanStart: onDrag == null ? null : (_) => _doc.checkpoint(),
                onPanUpdate: onDrag,
                onPanEnd: onDrag == null ? null : (_) => _persist(),
                child: round(color, icon, hs),
              ),
            );

        // مقبض تحجيم: sx و sy اتجاهه
        Widget size(int sx, int sy) {
          final corner = sx != 0 && sy != 0;
          return dot(
            w / 2 + sx * (w / 2 + ex),
            h / 2 + sy * (h / 2 + ey),
            _FineDrag(child: GestureDetector(
              key: ValueKey('handle-$sx-$sy'),
              behavior: HitTestBehavior.opaque,
              onPanDown: (d) => _resizeDown(e, d.globalPosition),
              onPanStart: (d) {
                _resizeBegin(e);
                _resizeMove(e, sx, sy, d.globalPosition);
              },
              onPanUpdate: (d) => _resizeMove(e, sx, sy, d.globalPosition),
              onPanEnd: (_) => _resizeEnd(),
              onPanCancel: () => _resizeStart = null,
              child: Center(
                child: Container(
                  width: corner || sy == 0 ? hs * 0.55 : hs * 0.9,
                  height: corner || sx == 0 ? hs * 0.55 : hs * 0.9,
                  decoration: BoxDecoration(
                    color: corner ? _blue : Colors.white,
                    borderRadius: BorderRadius.circular(hs * 0.3),
                    border: Border.all(
                        color: corner ? Colors.white : _blue,
                        width: hs * 0.08),
                  ),
                ),
              ),
            )),
          );
        }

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
                    if (!locked && _dock == 'persp')
                      for (final (i, c)
                          in quadOf(perspectiveOf(e), w, h).indexed)
                        _corner(e, i, c, pad, hs, w, h),
                    if (!locked && _dock != 'persp') ...[
                      for (final (sx, sy) in const [
                        (-1, 0),
                        (1, 0),
                        (0, -1),
                        (0, 1),
                        (-1, -1),
                        (1, -1),
                        (-1, 1),
                        (1, 1),
                      ])
                        size(sx, sy),
                      button('el-delete', w / 2 - hs * 1.6, Icons.close,
                          Colors.red,
                          onTap: () => _delete(e)),
                      button('el-rotate', w / 2, Icons.rotate_right,
                          Colors.green,
                          onDrag: (d) => _rotateTo(e, d.globalPosition)),
                      button(
                          'el-ratio',
                          w / 2 + hs * 1.6,
                          ratio ? Icons.link : Icons.link_off,
                          ratio ? const Color(0xFF7B2FF7) : Colors.blueGrey,
                          onTap: () => _toggleRatio(e)),
                    ],
                    // الأبعاد أثناء السحب
                    if (identical(_resizing, e))
                      Positioned(
                        left: pad + w / 2 - hs * 3,
                        top: pad + h / 2 - hs * 0.6,
                        width: hs * 6,
                        height: hs * 1.2,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                                color: const Color(0xDD101828),
                                borderRadius: BorderRadius.circular(hs * 0.3)),
                            child: Padding(
                              padding: EdgeInsets.all(hs * 0.15),
                              child: FittedBox(
                                child: Text(
                                  '${w.round()} × ${h.round()}',
                                  key: const ValueKey('size-badge'),
                                  textDirection: TextDirection.ltr,
                                  style: const TextStyle(color: Colors.white),
                                ),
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

  // سطر أسفل الصفحة: اسم الصحيفة والتاريخ ورقم الصفحة، يتحدث تلقائياً
  Widget _folio() {
    final info = _doc.data['info'] as Map?;
    final date = DateTime.tryParse(info?['date'] as String? ?? '');
    final text = [
      if (info != null) '${info['name']}',
      if (date != null) gregorianDate(date),
      'صفحة ${_doc.page + 1}',
    ].join('  •  ');
    return Text(text,
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        maxLines: 1,
        style: FontManager.style('Cairo',
            const TextStyle(fontSize: 9, color: Color(0xFF444444))));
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
            child: DesignSurface(child: RepaintBoundary(
              key: _canvas,
              child: GestureDetector(
                onTap: () => setState(() => _sel = null),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color:
                        _clear ? Colors.transparent : Color(_doc.background),
                    gradient: _clear || _doc.backgroundBlend == null
                        ? null
                        : blendGradient(_doc.backgroundBlend!,
                            (_doc.data['bgType'] ?? 'linear') as String),
                  ),
                  child: Stack(
                    children: [
                      for (final e in _doc.items)
                        if ((e as Json)['hidden'] != true) _element(e),
                      if (_doc.data['numbering'] == true)
                        Positioned(
                          left: pageMargin,
                          right: pageMargin,
                          bottom: 5,
                          child: IgnorePointer(child: _folio()),
                        ),
                    ],
                  ),
                ),
              ),
            )),
          ),
          Positioned(
            left: 16,
            top: 16,
            width: w,
            height: h,
            child: IgnorePointer(
              child: CustomPaint(painter: GuidePainter(_grid, _guides,
                  margin: num_(_doc.data, 'margin'),
                  safe: num_(_doc.data, 'safe'))),
            ),
          ),
          if (!_drawing &&
              !_multi &&
              _sel != null &&
              _sel!['hidden'] != true &&
              _doc.items.contains(_sel))
            Positioned.fill(
                child: _maskOpen &&
                        const ['nodes', 'draw', 'image'].contains(_maskMode)
                    ? _maskLayer(_sel!)
                    : _overlay(_sel!)),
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
        boxShadow: const [
          BoxShadow(color: Color(0x1F0B2A6F), blurRadius: 6, offset: Offset(0, 2))
        ],
      );

  void _needSelection(void Function(Json) action, [String? type]) {
    final e = _sel;
    if (e == null || (type != null && e['type'] != type)) {
      _message(type == 'text'
          ? 'حدد نصاً أولاً'
          : type == 'image'
              ? 'حدد صورة أولاً'
              : 'حدد عنصراً أولاً');
      return;
    }
    action(e);
  }

  Future<void> _subtitle(String question, double size, int color,
      {bool caption = false}) async {
    final text = await _ask(question);
    if (text == null || text.isEmpty) return;
    final e = textBox(pageMargin, _doc.h * (caption ? 0.6 : 0.2),
        _doc.contentWidth, size * 2, text,
        size: size,
        font: 'Cairo',
        bold: !caption,
        align: 'center',
        color: color);
    if (caption) e['italic'] = true;
    _insert([e]);
  }

  Future<void> _camera() async {
    try {
      final path = await BackgroundManager.fromCamera();
      if (path != null) await _placeImage(path);
    } catch (e) {
      _message('تعذر فتح الكاميرا: $e');
    }
  }

  Future<void> _gradient() async {
    if (_sel?['type'] == 'image') {
      _message('التدرج للنصوص والأشكال والخلفيات');
      return;
    }
    await _colors(blend: true);
  }

  Future<void> _opacity() async {
    final value = await _menu('الشفافية', [
      for (final v in const [100, 80, 60, 40, 20])
        (Icons.opacity, '$v%', v / 100),
    ]);
    if (value != null) _needSelection((e) => _change(() => e['opacity'] = value));
  }

  void _showTab(String tab) => setState(() {
        _showPanel = true;
        _cat = null;
        _tab = tab;
      });

  // ───── الشريط العلوي ─────

  Future<void> _more() async {
    final a = await _menu('المزيد', [
      (Icons.folder_open, 'فتح مشروع', 'open'),
      (Icons.create_new_folder, 'مشروع جديد', 'new'),
      (Icons.badge, 'بيانات الصحيفة والترويسة', 'info'),
      (Icons.bookmark_add, 'حفظ كقالب', 'template'),
      (Icons.print, 'طباعة', 'print'),
      (Icons.share, 'مشاركة', 'share'),
      (Icons.settings, 'إعدادات الصفحة', 'settings'),
      (Icons.brightness_6, 'المظهر', 'theme'),
    ]);
    if (a == 'theme') await _chooseTheme();
    if (a == 'open') await _open();
    if (a == 'new') _newProject();
    if (a == 'info') await _editInfo();
    if (a == 'template') await _saveTemplate();
    if (a == 'print') await _output('print');
    if (a == 'share') await _output('share');
    if (a == 'settings') await _settings();
  }

  Future<void> _chooseTheme() async {
    final settings = AppSettings.instance;
    String mark(String mode, String label) =>
        settings.themeMode == mode ? '✓ $label' : label;
    final mode = await _menu('المظهر', [
      (Icons.brightness_auto, mark('system', 'تلقائي'), 'system'),
      (Icons.light_mode, mark('light', 'فاتح'), 'light'),
      (Icons.dark_mode, mark('dark', 'غامق'), 'dark'),
    ]);
    if (mode == null) return;
    // الخلفية البيضاء أو السوداء تفرض المظهر، فتعود للافتراضية
    if (settings.background == 'white' || settings.background == 'black') {
      await settings.set('background', 'default');
    }
    await settings.set('themeMode', mode);
    if (mounted) setState(() {});
  }

  Future<void> _saveTemplate() async {
    final name = await _ask('اسم القالب', 'قالبي');
    if (name == null || name.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final key = 'paper_tpl_${name.trim()}';
    if (prefs.containsKey(key)) {
      _message('يوجد قالب بهذا الاسم، اختر اسماً آخر');
      return;
    }
    await prefs.setString(key, _doc.encode());
    _message('حُفظ القالب، ستجده في القوالب الجاهزة ثم قوالبي');
  }

  Future<void> _planNews() async {
    final plan = await showNewsPlanner(context);
    if (plan == null || !mounted) return;
    var replace = false;
    if (_doc.items.any((e) => (e as Json)['masthead'] != true)) {
      final choice = await _menu('الصفحة فيها عناصر', [
        (Icons.note_add, 'وزّع في صفحة جديدة', false),
        (Icons.refresh, 'استبدل محتوى هذه الصفحة', true),
      ]);
      if (choice == null) return;
      replace = choice;
      if (!replace) _apply(_doc.addPage);
    }
    _apply(() {
      _doc.checkpoint();
      if (replace) {
        for (final e in List.of(_doc.items.cast<Json>())) {
          if (e['masthead'] == true) continue;
          releaseBeforeDelete(_doc, e);
          _doc.items.remove(e);
        }
      }
      _doc.items.addAll(layoutNews(_doc, plan.$1, plan.$2));
      _sel = null;
    });
  }

  // يقترح شكلاً للعنوان دون تغيير كلماته
  Future<void> _headlineHelper(Json e) async {
    final style = await _menu('مساعد المانشيت', [
      (Icons.title, 'أسود على أبيض', 0),
      (Icons.warning, 'عاجل: أبيض على أحمر', 1),
      (Icons.flag, 'أزرق رسمي', 2),
      (Icons.brush, 'رقعة فاخرة', 3),
    ]);
    if (style == null) return;
    const colors = [0xFF000000, 0xFFFFFFFF, 0xFF0B2A6F, 0xFF8B0000];
    const backgrounds = [0, 0xFFC0392B, 0, 0];
    const fonts = ['Cairo', 'Cairo', 'Tajawal', 'Aref Ruqaa'];
    _change(() {
      final m = num_(_doc.data, 'margin', pageMargin);
      final width = _doc.w - m * 2;
      final length = max(1, (e['text'] as String).length);
      // يملأ العرض في سطر، أو سطرين إن طال النص
      var size = width / (length * 0.55);
      final lines = size < 26 ? 2 : 1;
      size = (size * lines).clamp(18.0, 60.0).toDouble();
      e
        ..['x'] = m
        ..['w'] = width
        ..['size'] = size
        ..['h'] = size * 1.7 * lines
        ..['bold'] = true
        ..['align'] = 'center'
        ..['columns'] = 1
        ..['color'] = colors[style]
        ..['bg'] = backgrounds[style]
        ..['font'] = fonts[style];
    });
  }

  // صفحة جديدة بمربع مرتبط يستقبل بقية النص
  void _continueOnPage(Json e) {
    _apply(() {
      _doc.checkpoint();
      final from = _doc.page;
      final m = num_(_doc.data, 'margin', pageMargin);
      final next = textBox(m, m, _doc.w - m * 2, _doc.h - m * 2, '',
          size: num_(e, 'size', 11), font: e['font'] as String);
      next['columns'] = e['columns'] ?? 1;
      _doc.pages.insert(from + 1, <dynamic>[next]);
      linkBoxes(_doc, e, next);
    });
    _message('أضيفت صفحة التكملة بعد هذه الصفحة');
  }

  Future<void> _editInfo() async {
    final info = await Navigator.push<Json>(
      context,
      MaterialPageRoute(
        builder: (_) => IssueForm(
          initial: (_doc.data['info'] as Json?) ?? <String, dynamic>{},
          magazine: (_doc.data['info'] as Json?)?['magazine'] == true,
        ),
      ),
    );
    if (info == null || !mounted) return;
    _apply(() {
      applyMasthead(_doc, info);
      _sel = null;
    });
    _message('حُدّثت ترويسة الصفحة الأولى');
  }

  // زر صغير في الشريط العلوي
  // زر في الشريط العلوي: أيقونة تحتها اسم صغير، بلا صندوق
  Widget _action(IconData icon, String label, VoidCallback? onTap,
      {Color? tint}) {
    final color = onTap == null ? _fg.withOpacity(0.3) : tint ?? _fg;
    return Expanded(
      child: InkResponse(
        onTap: onTap,
        radius: 26,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 23, color: color, textDirection: TextDirection.ltr),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: 10,
                      height: 1.4,
                      fontWeight: FontWeight.w700,
                      color: color)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actions() {
    void history(VoidCallback fn) => _apply(() {
          fn();
          _sel = null;
        });
    return Container(
      height: 56,
      color: _ink,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          _action(Icons.arrow_back, 'رجوع', () => Navigator.pop(context)),
          _action(Icons.undo, 'تراجع',
              _doc.canUndo ? () => history(_doc.undo) : null),
          _action(Icons.redo, 'إعادة',
              _doc.canRedo ? () => history(_doc.redo) : null),
          _action(Icons.save_outlined, 'حفظ', _save),
          _action(Icons.folder_open, 'فتح', _open),
          _action(Icons.file_download_outlined, 'تصدير', _export,
              tint: _accent),
          _action(Icons.more_vert, 'المزيد', _more),
          _action(Icons.visibility_outlined, 'معاينة',
              () => _output('preview'),
              tint: _accent),
        ],
      ),
    );
  }

  // ───── أقسام الأدوات السفلية ─────

  static const _categories = <(String, String, IconData, int)>[
    ('text', 'النصوص', Icons.title, 0xFF0F52D9),
    ('font', 'الخط', Icons.font_download, 0xFF0B2A6F),
    ('images', 'الصور', Icons.image, 0xFF6A1FD0),
    ('shapes', 'الأشكال', Icons.category, 0xFF13803A),
    ('decor', 'الزخارف', Icons.auto_awesome, 0xFFC26E00),
    ('colors', 'الألوان', Icons.palette, 0xFF0F7C8C),
    ('order', 'الترتيب', Icons.layers, 0xFF6A1FD0),
    ('item', 'تعديل', Icons.settings, 0xFF13803A),
    ('view', 'العرض', Icons.zoom_out_map, 0xFF0F52D9),
    ('pages', 'الصفحات', Icons.auto_stories, 0xFFC26E00),
  ];

  Widget _tool(IconData icon, String label, VoidCallback onTap,
          {bool active = false, Color color = _blue}) =>
      IconTile(
          icon: Icon(icon),
          label: label,
          onTap: onTap,
          active: active,
          color: color);

  void _text(void Function(Json) change) =>
      _needSelection((t) => _change(() => change(t)), 'text');

  List<Widget> _fontTools() {
    final e = _sel?['type'] == 'text' ? _sel : null;
    Widget style(IconData icon, String label, String key) => _tool(
        icon, label, () => _text((t) => t[key] = t[key] != true),
        active: e?[key] == true);
    Widget align(IconData icon, String label, String value) => _tool(
        icon, label, () => _text((t) => t['align'] = value),
        active: e?['align'] == value);
    void size(double step) => _text((t) =>
        t['size'] = (num_(t, 'size', 14) + step).clamp(6.0, 150.0).toDouble());
    void spacing(double step) => _text((t) => t['spacing'] =
        (num_(t, 'spacing', 1.5) + step).clamp(1.0, 3.0).toDouble());
    return [
      _tool(Icons.expand_more, e?['font'] as String? ?? 'نوع الخط',
          () => _needSelection(_pickFont, 'text')),
      _tool(Icons.text_increase, 'خط أكبر', () => size(1)),
      _tool(Icons.text_decrease,
          e == null ? 'خط أصغر' : 'أصغر (${num_(e, 'size').round()})',
          () => size(-1)),
      style(Icons.format_bold, 'غامق', 'bold'),
      style(Icons.format_italic, 'مائل', 'italic'),
      style(Icons.format_underline, 'تحته خط', 'underline'),
      _tool(Icons.palette, 'لون النص',
          () => _needSelection((_) => _colors(), 'text')),
      align(Icons.format_align_right, 'يمين', 'right'),
      align(Icons.format_align_center, 'وسط', 'center'),
      align(Icons.format_align_left, 'يسار', 'left'),
      align(Icons.format_align_justify, 'ضبط', 'justify'),
      _tool(Icons.density_small, 'سطور أقرب', () => spacing(-0.1)),
      _tool(Icons.density_large, 'سطور أبعد', () => spacing(0.1)),
    ];
  }

  List<Widget> _tools(String category) {
    void zoom(double factor) => _zoomBy(factor);
    void pages(VoidCallback fn) => _apply(() {
          fn();
          _sel = null;
        });
    void go(int page) {
      if (page >= 0 && page < _doc.pages.length) _goPage(page);
    }

    return switch (category) {
      'text' => [
          _tool(Icons.notes, 'فقرة', _addText),
          _tool(Icons.short_text, 'عنوان',
              () => _subtitle('العنوان', 20, 0xFF000000)),
          _tool(Icons.title, 'مانشيت',
              () => _subtitle('المانشيت', 34, 0xFFC0392B)),
          _tool(Icons.chat_bubble_outline, 'تعليق',
              () => _subtitle('التعليق', 10, 0xFF444444, caption: true)),
          _tool(Icons.edit, 'تعديل النص',
              () => _needSelection(_editText, 'text')),
          _tool(Icons.view_column, 'أعمدة', _columns),
          _tool(Icons.record_voice_over, 'حوار ٣ أعمدة', _interview),
          _tool(Icons.circle_outlined, 'نص في شكل', _shapedText),
          _tool(Icons.fit_screen, 'احتواء النص',
              () => _needSelection(_fitMenu, 'text')),
          _tool(Icons.wrap_text, 'التفاف النص', _wrapMenu),
          _tool(Icons.newspaper, 'قوالب نصية', _titles),
          _tool(Icons.content_cut, 'قصاصات صحفية', _clippings),
          if (_sel?['type'] == 'clipping')
            _tool(Icons.edit_note, 'تعديل القصاصة',
                () => _editClipping(_sel!)),
          _tool(Icons.format_quote, 'علامات الاقتباس', _quotes),
          if (_sel?['type'] == 'quote')
            _tool(Icons.format_quote_outlined, 'خيارات الاقتباس',
                () => _quoteSheet(_sel!)),
          _tool(Icons.badge, 'الترويسة', _editInfo),
          _tool(Icons.web_asset, 'رؤوس الصفحات', _pageHeader),
          _tool(Icons.auto_awesome_mosaic, 'توزيع الأخبار', _planNews),
          _tool(Icons.campaign, 'مساعد المانشيت',
              () => _needSelection(_headlineHelper, 'text')),
          _tool(
              Icons.link,
              'ربط بمربع',
              () => _needSelection((e) {
                    setState(() => _linkFrom = e);
                    _message('المس المربع الذي يكمل فيه النص');
                  }, 'text'),
              active: _linkFrom != null),
          _tool(Icons.post_add, 'تكملة بصفحة',
              () => _needSelection(_continueOnPage, 'text')),
          _tool(
              Icons.link_off,
              'فك الربط',
              () => _needSelection(
                  (e) => _change(() => unlinkBox(_doc, e)), 'text')),
        ],
      'font' => _fontTools(),
      'images' => [
          _tool(Icons.add_photo_alternate, 'إضافة صورة', _images),
          _tool(Icons.interests, 'صورة بقناع', _maskedImage),
          _tool(Icons.photo_camera, 'الكاميرا', _camera),
          _tool(Icons.swap_horiz, 'استبدال الصورة', _replaceImage),
          _tool(Icons.content_cut, 'قص العنصر',
              () => _needSelection(_cutout, 'image')),
          _tool(Icons.auto_awesome, 'تأثيرات',
              () => _needSelection((_) => _openDock('fx'), 'image')),
          _tool(Icons.palette, 'تلوين العنصر',
              () => _needSelection((_) => _showColor(null))),
          _tool(Icons.wrap_text, 'التفاف النص', _wrapMenu),
          _tool(Icons.gradient, 'تلاشي',
              () => _needSelection(_fadeSheet, 'image')),
          _tool(Icons.collections_bookmark, 'عناصر PNG', () => _elements()),
          _tool(Icons.filter_vintage, 'إطارات منحنية', _collage),
          _tool(Icons.crop, 'قص الصورة', _crop),
          _tool(Icons.filter_drama, 'ظل',
              () => _needSelection(_shadowSheet)),
          _tool(Icons.auto_fix_high, 'إزالة الخلفية',
              () => _needSelection(_removeBackground, 'image')),
        ],
      'shapes' => [
          _tool(Icons.gesture, 'مسار منحني', _addPath),
          _tool(Icons.crop_square, 'مستطيل', () => _addShape('rect')),
          _tool(Icons.horizontal_rule, 'خطوط', _lines),
          _tool(Icons.interests, 'كل الأشكال', _shapes),
        ],
      'decor' => [
          _tool(Icons.web_asset, 'رؤوس الصفحات', _pageHeader),
          _tool(Icons.content_cut, 'قصاصات صحفية', _clippings),
          if (_sel?['type'] == 'clipping')
            _tool(Icons.edit_note, 'تعديل القصاصة',
                () => _editClipping(_sel!)),
          _tool(Icons.filter_frames, 'إطارات', _frames),
          _tool(Icons.format_quote, 'علامات الاقتباس', _quotes),
          _tool(Icons.border_outer, 'إطار الصفحة', _pageBorder),
          _tool(Icons.rounded_corner, 'زوايا زخرفية', _corners),
          _tool(Icons.horizontal_rule, 'فواصل', () => _elements('فواصل')),
          _tool(Icons.verified, 'شارات', () => _elements('شارات الأخبار')),
          _tool(Icons.approval, 'أختام', () => _elements('أختام')),
          _tool(Icons.branding_watermark, 'علامة مائية', _watermark),
          _tool(Icons.wallpaper, 'خلفيات', _backdrops),
          _tool(Icons.emoji_emotions, 'إيموجي', _emoji),
          _tool(
              Icons.brush,
              'رسم حر',
              () => setState(() {
                    _drawing = !_drawing;
                    _sel = null;
                  }),
              active: _drawing),
        ],
      'colors' => [
          _tool(Icons.format_paint, 'ألوان وخلفية', _colors),
          _tool(Icons.colorize, 'قطارة اللون', _eyedropper),
          _tool(Icons.gradient, 'تدرج لوني', _gradient),
        ],
      'order' => [
          _tool(Icons.library_add_check, 'تحديد متعدد (${_chosen.length})', () {
            setState(() {
              _multi = !_multi;
              _picked.clear();
              _sel = null;
              _drawing = false;
            });
          }, active: _multi),
          _tool(Icons.select_all, 'تحديد الكل', () {
            setState(() {
              _multi = true;
              _sel = null;
              _picked
                ..clear()
                ..addAll(_doc.items.cast<Json>());
            });
          }),
          _tool(Icons.join_full, 'تجميع',
              () => _onChosen(2, groupElements)),
          _tool(Icons.join_inner, 'فك التجميع',
              () => _onChosen(1, ungroupElements)),
          _tool(Icons.horizontal_distribute, 'توزيع أفقي',
              () => _onChosen(3, (l) => distributeElements(l, horizontal: true))),
          _tool(Icons.vertical_distribute, 'توزيع رأسي',
              () => _onChosen(
                  3, (l) => distributeElements(l, horizontal: false))),
          _tool(Icons.arrow_upward, 'للأمام', () => _order((i) => i + 1)),
          _tool(Icons.arrow_downward, 'للخلف', () => _order((i) => i - 1)),
          _tool(Icons.flip_to_front, 'إلى المقدمة',
              () => _order((_) => _doc.items.length - 1)),
          _tool(Icons.flip_to_back, 'إلى الآخر', () => _order((_) => 0)),
          _tool(Icons.align_horizontal_center, 'محاذاة',
              () => setState(() => _align = true)),
          _tool(Icons.near_me, 'تحديد', () => setState(() => _drawing = false),
              active: !_drawing),
          _tool(Icons.layers_outlined, 'طبقات العناصر',
              () => _showTab('layers')),
        ],
      'item' => [
          _tool(Icons.aspect_ratio, 'الحجم',
              () => _needSelection(_sizeSheet)),
          _tool(Icons.opacity, 'شفافية',
              () => _needSelection((_) => _opacity())),
          _tool(
              Icons.crop_rotate,
              'تدوير',
              () => _needSelection((e) => _change(
                  () => e['angle'] = (num_(e, 'angle') + 90) % 360))),
          _tool(
              Icons.flip,
              'قلب أفقي',
              () => _needSelection(
                  (e) => _change(() => e['flipX'] = e['flipX'] != true))),
          _tool(
              Icons.swap_vert,
              'قلب عمودي',
              () => _needSelection(
                  (e) => _change(() => e['flipY'] = e['flipY'] != true))),
          _tool(Icons.lock, 'قفل / فتح', () {
            if (!_multi) return _lock();
            _onChosen(1, (l) {
              final lock = l.any((e) => e['locked'] != true);
              for (final e in l) {
                e['locked'] = lock;
              }
            });
          }, active: _sel?['locked'] == true),
          _tool(
              Icons.copy,
              'نسخ',
              () {
                if (!_multi) {
                  return _needSelection(
                      (e) => _apply(() => _sel = _doc.duplicate(e)));
                }
                _onChosen(1, (l) {
                  final copies = _doc.copies(l);
                  _picked
                    ..clear()
                    ..addAll(copies);
                });
              }),
          _tool(Icons.delete, 'حذف', () {
            if (!_multi) return _needSelection(_delete);
            _onChosen(1, (l) {
              for (final e in l) {
                releaseBeforeDelete(_doc, e);
                _doc.items.remove(e);
              }
              _picked.clear();
            });
          },
              color: const Color(0xFFD92D20)),
          _tool(Icons.crop, 'قص الصورة', _crop),
          _tool(Icons.filter_drama, 'ظل',
              () => _needSelection(_shadowSheet)),
          if (_sel?['type'] == 'quote')
            _tool(Icons.format_quote, 'خيارات الاقتباس',
                () => _quoteSheet(_sel!)),
          if (_sel?['type'] == 'clipping')
            _tool(Icons.edit_note, 'تعديل القصاصة',
                () => _editClipping(_sel!)),
          _tool(Icons.tune, 'كل الخصائص', () => _showTab('general')),
        ],
      'view' => [
          _tool(Icons.zoom_in, 'تكبير', () => zoom(1.25)),
          _tool(Icons.zoom_out, 'تصغير', () => zoom(1 / 1.25)),
          _tool(Icons.fit_screen, 'ملاءمة الشاشة', () => _zoomTo(1)),
          _tool(Icons.width_full, 'ملاءمة العرض', _fitWidth),
          _tool(Icons.fullscreen, 'ملء الشاشة', _toggleFull),
          _tool(Icons.grid_on, 'شبكة', () => setState(() => _grid = !_grid),
              active: _grid),
          _tool(Icons.view_week, 'أدلة الأعمدة', _cycleGuides,
              active: _guides > 0),
          _tool(Icons.aspect_ratio, 'مقاس الصفحة', _pageSize),
          _tool(Icons.visibility, 'معاينة', () => _output('preview')),
          _tool(Icons.fact_check, 'فحص الطباعة', _check),
        ],
      _ => [
          _tool(
              Icons.format_list_numbered,
              'ترقيم الصفحات',
              () => _change(() =>
                  _doc.data['numbering'] = _doc.data['numbering'] != true),
              active: _doc.data['numbering'] == true),
          _tool(Icons.add, 'صفحة جديدة', () => pages(_doc.addPage)),
          _tool(Icons.copy_all, 'نسخ الصفحة',
              () => pages(_doc.duplicatePage)),
          _tool(Icons.delete_outline, 'حذف الصفحة', () {
            if (_doc.pages.length == 1) {
              _message('لا يمكن حذف الصفحة الوحيدة');
            } else {
              pages(_doc.removePage);
            }
          }, color: const Color(0xFFD92D20)),
          _tool(Icons.first_page, 'الأولى', () => go(0)),
          _tool(Icons.last_page, 'الأخيرة', () => go(_doc.pages.length - 1)),
          _tool(Icons.view_carousel, 'عرض المصغرات',
              () => setState(() => _thumbs = !_thumbs),
              active: _thumbs),
        ],
    };
  }

  void _fitWidth() {
    final fit = min((_view.width - 8) / (_doc.w + 16),
        (_view.height - 8) / (_doc.h + 16));
    if (fit > 0) _zoomTo((_view.width - 8) / (_doc.w + 16) / fit);
  }

  void _toggleFull() {
    setState(() {
      _full = !_full;
      _cat = null;
      _showPanel = false;
    });
    _zoomTo(1);
  }

  Widget _small(String tip, IconData icon, VoidCallback onTap) => IconButton(
      tooltip: tip,
      onPressed: onTap,
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 30, minHeight: 32),
      style: const ButtonStyle(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
      icon: Icon(icon, color: _fg, size: 20));

  // التكبير والتصغير والصفحات وملء الشاشة والخصائص
  List<Widget> _viewControls() {
    void go(int page) {
      if (page >= 0 && page < _doc.pages.length) _goPage(page);
    }

    Widget nav(IconData icon, String tip, int page) => Directionality(
          textDirection: TextDirection.ltr,
          child: _small(tip, icon, () => go(page)),
        );
    return [
      _small('تصغير', Icons.remove, () => _zoomBy(0.8)),
      _small('تكبير', Icons.add, () => _zoomBy(1.25)),
      nav(Icons.chevron_right, 'السابقة', _doc.page - 1),
      Text('${_doc.page + 1} / ${_doc.pages.length}',
          textDirection: TextDirection.ltr,
          style: TextStyle(
              color: _fg, fontSize: 12, fontWeight: FontWeight.w800)),
      nav(Icons.chevron_left, 'التالية', _doc.page + 1),
      _small('ملء الشاشة', _full ? Icons.fullscreen_exit : Icons.fullscreen,
          _toggleFull),
      _small(
          'الخصائص',
          Icons.tune,
          () {
        if (_full) _toggleFull();
        setState(() {
          _showPanel = !_showPanel;
          _cat = null;
        });
      }),
    ];
  }

  void _closePanel() => setState(() {
        if (_align) {
          _align = false;
          return;
        }
        if (_quickColors) {
          _quickColors = false;
          return;
        }
        _cat = null;
        _showPanel = false;
        _browse = true;
      });

  // ألوان النص السريعة على يمين أيقونات القسم
  Widget _colorStrip() {
    void paint(ColorChoice choice) => _needSelection(
        (e) => _change(() => _paintColors('color', choice, e)), 'text');
    Widget dot(String tip, ColorChoice choice) => Tooltip(
          message: tip,
          child: InkWell(
            onTap: () => paint(choice),
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: choice.solid == null ? null : Color(choice.solid!),
                gradient: choice.solid == null
                    ? blendGradient(choice.colors, 'linear')
                    : null,
                border: Border.all(color: Colors.black26),
              ),
            ),
          ),
        );
    return SingleChildScrollView(
      key: const ValueKey('colorStrip'),
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          for (final w in [
            for (final c in const [
              0xFF000000, 0xFFFFFFFF, 0xFFD92D20, 0xFF800020, 0xFF0F52D9,
              0xFF0B2A6F, 0xFF13803A, 0xFF556B2F, 0xFF0F7C8C, 0xFF6A1FD0,
              0xFFE91E63, 0xFFE67E22, 0xFFD4AF37, 0xFF795548,
            ])
              dot('لون', ColorChoice.solid(c)),
            for (final b in colorBlends.entries)
              dot(b.key, ColorChoice.blend(b.value)),
          ])
            Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4), child: w),
          IconButton(
            tooltip: 'المزيد من الألوان',
            icon: Icon(Icons.add_circle, color: _accent),
            onPressed: () async {
              final c = await pickColors(context);
              if (c != null && mounted) paint(c);
            },
          ),
        ],
      ),
    );
  }

  // ترتيب أوامر كل قسم
  static const _toolGroups = <String, List<List<String>>>{
    'text': [
      ['فقرة', 'عنوان', 'مانشيت', 'تعليق', 'تعديل النص'],
      ['أعمدة', 'حوار ٣ أعمدة', 'نص في شكل', 'احتواء النص', 'التفاف النص', 'توزيع الأخبار'],
      ['قوالب نصية', 'قصاصات صحفية', 'تعديل القصاصة', 'علامات الاقتباس', 'خيارات الاقتباس', 'الترويسة', 'رؤوس الصفحات', 'مساعد المانشيت'],
      ['ربط بمربع', 'تكملة بصفحة', 'فك الربط'],
    ],
    'font': [
      ['غامق', 'مائل', 'تحته خط'],
      ['يمين', 'وسط', 'يسار', 'ضبط'],
      ['سطور أقرب', 'سطور أبعد'],
    ],
    'images': [
      ['إضافة صورة', 'صورة بقناع', 'الكاميرا', 'استبدال الصورة', 'عناصر PNG'],
      ['قص الصورة', 'إزالة الخلفية', 'التفاف النص'],
      ['تلوين العنصر', 'تلاشي', 'ظل'],
    ],
    'decor': [
      ['رؤوس الصفحات', 'إطارات', 'إطار الصفحة', 'زوايا زخرفية'],
      ['فواصل', 'شارات', 'أختام', 'إيموجي', 'خلفيات'],
      ['قصاصات صحفية', 'تعديل القصاصة', 'علامات الاقتباس'],
      ['علامة مائية', 'رسم حر'],
    ],
    'order': [
      ['تحديد متعدد', 'تحديد الكل', 'تحديد', 'تجميع', 'فك التجميع'],
      ['للأمام', 'للخلف', 'إلى المقدمة', 'إلى الآخر', 'طبقات العناصر'],
      ['محاذاة', 'توزيع أفقي', 'توزيع رأسي'],
    ],
    'item': [
      ['الحجم', 'تدوير', 'قلب أفقي', 'قلب عمودي', 'قص الصورة'],
      ['شفافية', 'ظل', 'خيارات الاقتباس', 'تعديل القصاصة'],
      ['قفل / فتح', 'نسخ', 'حذف', 'كل الخصائص'],
    ],
    'view': [
      ['تكبير', 'تصغير', 'ملاءمة الشاشة', 'ملاءمة العرض', 'ملء الشاشة'],
      ['شبكة', 'أدلة الأعمدة'],
      ['مقاس الصفحة', 'معاينة', 'فحص الطباعة'],
    ],
  };

  // ترتيب أدوات العنصر المحدد
  static const _elementOrder = [
    'header', 'frames', 'path', 'shapes', 'fx', 'mask', 'cut', 'persp', 'clip',
    'opacity', 'color', 'stroke', 'type',
    'position', 'layers',
  ];

  Widget _barItem(IconData icon, String label, VoidCallback onTap,
          {Key? key, bool active = false, Color? color}) =>
      IconTile(
          key: key,
          icon: Icon(icon),
          label: label,
          onTap: onTap,
          active: active,
          color: color ?? _blue);

  // زر ثابت في أول شريط التبويبات
  Widget _leading(IconData icon, String label, Key key, VoidCallback onTap) =>
      InkWell(
        key: key,
        onTap: onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 18, color: _accent),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: _accent)),
          ]),
        ),
      );

  // لوحة القسم أو العنصر: سطر رجوع باسم القسم ثم الأوامر
  Widget _navPanel(
          {Key? key,
          required bool single,
          required Widget leading,
          required String title,
          Widget? trailing,
          required Widget body}) =>
      Column(key: key, children: [
        SizedBox(
          height: 32,
          child: Row(children: [
            leading,
            Expanded(
              child: Text(title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: _fg)),
            ),
            trailing ?? const SizedBox(width: 64),
          ]),
        ),
        Expanded(child: body),
      ]);

  // ألوان الأوامر بنفس ألوان الأقسام
  Color _tileColor(int i) => Color(_categories[i % _categories.length].$4);

  // أوامر القسم بشكل الأقسام الرئيسية: خمس في الصف، والزائد يُسحب لأعلى.
  // وقت ضبط أداة تصير صفاً واحداً حتى تبقى مساحة التصميم
  Widget _commandGrid(List<Widget> items, {required bool single}) => single
      ? Center(child: _grid2(items, single: true))
      : _CommandGrid(items: items);

  // أيقونات في صفين، خمس في عرض الشاشة وما زاد يُسحب أفقياً.
  // وقت ضبط أداة تصير صفاً واحداً حتى تبقى مساحة التصميم
  Widget _grid2(List<Widget> items,
          {bool single = false, int? split, Key? key}) =>
      LayoutBuilder(builder: (context, constraints) {
        final cell = constraints.maxWidth / 5;
        final per =
            single ? items.length : split ?? max(5, (items.length / 2).ceil());
        Widget row(List<Widget> members) => Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final w in members)
                  SizedBox(width: cell, child: Center(child: w)),
              ],
            );
        return SingleChildScrollView(
          key: key,
          scrollDirection: Axis.horizontal,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              row(items.take(per).toList()),
              if (items.length > per) row(items.skip(per).toList()),
            ],
          ),
        );
      });

  // كل أوامر القسم المفتوح، المتقاربة متجاورة
  List<Widget> _sectionItems() {
    final cat = _cat!;
    if (_align) {
      return [
        for (final (i, a)
            in [..._alignments, if (!_multi) ..._moves].indexed)
          _tool(a.$1, a.$2, () => _alignTo(a.$3), color: _tileColor(i)),
      ];
    }
    final all = cat == 'font' ? _fontTools() : _tools(cat);
    String labelOf(Widget w) {
      final label = w is IconTile ? w.label : '';
      return label.startsWith('تحديد متعدد') ? 'تحديد متعدد' : label;
    }

    final order = [for (final g in _toolGroups[cat] ?? const []) ...g];
    int rank(Widget w) {
      final i = order.indexOf(labelOf(w));
      return i < 0 ? -1 : i;
    }

    // ما لا يُذكر في الترتيب يأتي أولاً حتى لا تضيع أداة
    final sorted = [
      for (final w in all)
        if (rank(w) < 0) w,
      ...([
        for (final w in all)
          if (rank(w) >= 0) w
      ]..sort((a, b) => rank(a).compareTo(rank(b)))),
      if (cat == 'text')
        _tool(Icons.color_lens, 'ألوان سريعة',
            () => setState(() => _quickColors = true)),
    ];
    const red = Color(0xFFD92D20);
    return [
      for (final (i, w) in sorted.indexed)
        if (w is IconTile)
          IconTile(
              key: w.key,
              icon: w.icon,
              label: w.label,
              onTap: w.onTap,
              active: w.active,
              color: w.color == red ? red : _tileColor(i))
        else
          w,
      if (cat == 'shapes')
        for (final (i, e)
            in [for (final g in shapeGroups.values) ...g.entries].indexed)
          IconTile(
            icon: CustomPaint(
              size: const Size(24, 20),
              painter: ShapePainter(
                  e.key,
                  Pal.dark
                      ? Color.lerp(_tileColor(i + sorted.length),
                          Colors.white, 0.45)!
                      : _tileColor(i + sorted.length),
                  true,
                  2),
            ),
            label: e.value,
            onTap: () => _addShape(e.key),
          ),
    ];
  }

  Widget _sectionPanel(bool single) {
    final cat = _cat!;
    final name = _categories.firstWhere((c) => c.$1 == cat).$2;
    return _navPanel(
      single: single,
      leading: Tooltip(
        message: 'رجوع للأقسام',
        child: _leading(Icons.arrow_back, 'رجوع',
            const ValueKey('section-back'), _closePanel),
      ),
      title: _align
          ? 'المحاذاة'
          : _quickColors
              ? 'ألوان سريعة'
              : name,
      body: _quickColors
          ? Center(child: _colorStrip())
          : _commandGrid(_sectionItems(), single: single),
    );
  }

  // لوحة صغيرة تظهر فوق الصف وقت ضبط أداة فقط
  Widget _sheet(double height, Widget child) => Container(
        key: const ValueKey('tool-sheet'),
        height: height,
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 0),
        decoration: BoxDecoration(
          color: _night,
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: ColoredBox(color: Pal.surface, child: child),
        ),
      );

  Widget _panelBox(Json? selected, bool portrait, Size size) {
    final Widget? sheet;
    if (_showPanel && portrait) {
      final h = (size.height * 0.36).clamp(220.0, 300.0);
      sheet = _sheet(h, _properties(height: h - 6));
    } else if (selected != null && _dock != null && _cat == null) {
      final h = portrait
          ? (size.height * 0.29).clamp(200.0, 250.0)
          : min(170.0, size.height * 0.45);
      sheet = _sheet(
          h,
          _dock == 'shapes' && selected['type'] == 'text'
              ? _textShapes(selected)
              : DockPanel(
                  key: ValueKey(
                      'panel-$_dock-$_dockTarget-$_dockImage-${identityHashCode(selected)}'),
                  target: _dockTarget,
                  imageMode: _dockImage,
                  tool: _dock!,
                  host: _host(selected)));
    } else {
      sheet = null;
    }
    final Widget bar;
    final String level;
    // صف أوامر واحد بلا شريط أقسام وقت ضبط أداة أو في الشاشة العرضية
    final single = sheet != null || !portrait;
    if (_cat != null) {
      level = 'cat-$_cat-$_quickColors-$_align';
      bar = KeyedSubtree(
          key: const ValueKey('tools'), child: _sectionPanel(single));
    } else if (selected != null && !_browse) {
      level = 'item';
      bar = _dockBar(selected, single);
    } else if (selected != null) {
      level = 'sections';
      bar = _navPanel(
        single: single,
        leading: _leading(
            Icons.arrow_back,
            'أدوات العنصر',
            const ValueKey('sections-back'),
            () => setState(() => _browse = false)),
        title: 'الأقسام',
        body: Center(child: _grid2(_categoryItems(), single: single)),
      );
    } else {
      level = 'home';
      bar = Center(child: _grid2(_categoryItems(), single: single));
    }
    // ارتفاع ثابت في كل الحالات حتى لا تقفز الصفحة عند التنقل
    final height = single
        ? (_cat == null && selected == null ? 62.0 : 92.0)
        : 184.0;
    return Column(
      key: const ValueKey('bottom-panel'),
      mainAxisSize: MainAxisSize.min,
      children: [
        if (sheet != null) sheet,
        Container(
          height: height,
          color: sheet == null ? _ink : _night,
          child: StudioChrome(
            // بلا انتقال متحرك: اللوحة السابقة لا تسعها المساحة الجديدة
            child: KeyedSubtree(
              key: ValueKey(level),
              child: SizedBox.expand(child: bar),
            ),
          ),
        ),
      ],
    );
  }

  Widget _thumbStrip(bool portrait) => Container(
        height: portrait ? 80 : 56,
        margin: const EdgeInsets.fromLTRB(6, 0, 6, 6),
        padding: const EdgeInsets.all(3),
        decoration: _card,
        child: ReorderableListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: _doc.pages.length,
          itemBuilder: (_, i) => _thumbnail(i),
          onReorder: (from, to) => _apply(() {
            _doc.movePage(from, to > from ? to - 1 : to);
            _sel = null;
          }),
        ),
      );

  void _openSection(String id) => setState(() {
        _cat = id;
        _quickColors = false;
        _browse = false;
        _dock = null;
        _align = false;
        _showPanel = false;
      });

  List<Widget> _categoryItems() => [
        for (final c in _categories)
          _barItem(c.$3, c.$2, () => _openSection(c.$1), color: Color(c.$4)),
      ];

  // ───── لوحة الخصائص ─────

  Widget _heading(String text) => _Head(text);

  // كل عنوان يبدأ بطاقة جديدة
  List<Widget> _cards(List<Widget> body) {
    final groups = <List<Widget>>[];
    for (final w in body) {
      if (w is _Head || groups.isEmpty) groups.add([]);
      groups.last.add(w);
    }
    return [
      for (final g in groups)
        Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Pal.surface,
            border: Border.all(color: const Color(0xFFDDE5F6)),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: g,
          ),
        ),
    ];
  }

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
              color: active ? _blue : _soft,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon,
                size: 18, color: active ? Colors.white : _navy),
          ),
        ),
      );

  Widget _field(String label, String value, VoidCallback onTap) => InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 4),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: _soft,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(label,
                    maxLines: 2,
                    style: TextStyle(
                        fontSize: 12,
                        color: _navy,
                        fontWeight: FontWeight.w700)),
              ),
              Flexible(
                child: Text(value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: _blue)),
              ),
              const Icon(Icons.chevron_left, size: 16, color: _blue),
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
          _change(() {
            if (key == 'w') {
              setSide(e, width: limited);
            } else if (key == 'h') {
              setSide(e, height: limited);
            } else {
              e[key] = limited;
            }
          });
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
                    e[key] == c ? Colors.greenAccent : Pal.line,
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
          child: _toggle(e, 'gradient', Icons.gradient, 'تدرج لوني'),
        ),
        if (e['gradient'] == true) ...[
          Wrap(
            spacing: 6,
            children: [
              for (final t in const {
                'linear': 'خطي',
                'radial': 'دائري',
                'sweep': 'زاوي',
              }.entries)
                ChoiceChip(
                  label: Text(t.value),
                  selected: (e['gradType'] ?? 'linear') == t.key,
                  onSelected: (_) => _change(() => e['gradType'] = t.key),
                ),
              FilterChip(
                label: const Text('لون ثالث'),
                selected: e['color3'] != null,
                onSelected: (on) => _change(() =>
                    on ? e['color3'] = 0xFFFFC107 : e.remove('color3')),
              ),
            ],
          ),
          if (e['color3'] != null) ...[
            _heading('اللون الأوسط'),
            _swatches(e, 'color3'),
          ],
          _heading('اللون الثاني'),
          _swatches(e, 'color2'),
          _slider(e, 'gradAngle', 'اتجاه التدرج', 0, 360, 90),
        ],
      ];

  List<Widget> _fadeSection(Json e) => [
        _field('التلاشي', fadeModes[fadeModeOf(e)]!, () => _fadeSheet(e)),
      ];

  List<Widget> _wrapSection(Json e) {
    final current = _wrapOf(e);
    return [
      _heading('التفاف النص حول العنصر'),
      Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final m in _wrapModes.entries)
            if (m.key != 'tight' || e['type'] == 'image')
              ChoiceChip(
                avatar: WrapIcon(m.key, size: 22),
                showCheckmark: false,
                label: Text(m.value),
                selected: current == m.key,
                onSelected: (_) => _change(() => _setWrap(e, m.key)),
              ),
        ],
      ),
      if (current != 'none')
        _slider(e, 'wrapGap', 'المسافة عن النص', 0, 30, 4),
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

  // قص العنصر يدوياً أو ذكياً. يبقى قابلاً للتعديل من الصورة الأصلية
  Future<void> _cutout(Json e) async {
    final source = (e['cutSource'] ?? e['original'] ?? e['path']) as String;
    final result = await Navigator.push<CutResult>(
        context,
        MaterialPageRoute(
            builder: (_) => CutEditor(
                source: source,
                mask: e['cutMask'] as String?,
                feather: num_(e, 'cutFeather', 1).toInt(),
                shrink: num_(e, 'cutShrink').toInt())));
    if (result == null || !mounted) return;
    _change(() {
      // المربع يأخذ نسبة العنصر المقصوص فلا يُقص منه شيء
      var w = num_(e, 'w'), h = w * result.height / result.width;
      if (h > _doc.h) {
        h = _doc.h;
        w = h * result.width / result.height;
      }
      for (final k in const ['base', 'imgZoom', 'imgX', 'imgY', 'imgAngle']) {
        e.remove(k);
      }
      e
        ..['cutSource'] = source
        ..['original'] ??= source
        ..['cutMask'] = result.mask
        ..['cutFeather'] = result.feather
        ..['cutShrink'] = result.shrink
        ..['path'] = result.path
        ..['fit'] = 'contain'
        ..['push'] = true
        ..['w'] = w
        ..['h'] = h;
    });
    _loadContours();
  }

  Future<void> _removeBackground(Json e) async {
    final how = await _menu('إزالة الخلفية', [
      (Icons.auto_awesome, 'ذكية (أشخاص ومنتجات)', 'smart'),
      (Icons.format_color_reset, 'خلفية بيضاء فقط', 'white'),
      (Icons.gesture, 'يدوي: تحديد وممحاة واسترجاع', 'manual'),
    ]);
    if (how == null || !mounted) return;
    if (how == 'white') return _removeWhite(e);
    if (how == 'manual') return _cutout(e);
    _message('جاري إزالة الخلفية...');
    try {
      final png =
          await smartCutout(await File(e['path'] as String).readAsBytes());
      final path = await ProjectStorage.saveFile(
          'images', 'cut_${DateTime.now().microsecondsSinceEpoch}.png', png);
      if (!mounted) return;
      _change(() {
        e['original'] ??= e['path'];
        e['path'] = path;
        e['push'] = true;
      });
      _loadContours();
      _message('أزيلت الخلفية');
    } catch (error) {
      if (mounted) _message('$error');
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
                    columns == n ? _blue : _soft,
                child: Text('$n',
                    style: TextStyle(
                        color: columns == n ? Colors.white : _navy)),
              ),
            ),
          _toggle(e, 'rule', Icons.vertical_distribute, 'خط بين الأعمدة'),
        ],
      ),
      if (columns > 1)
        _field(
            'الوضع الطبيعي',
            'عمود واحد',
            () => _change(() => e
              ..['columns'] = 1
              ..['rule'] = false)),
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
        Wrap(
          spacing: 4,
          runSpacing: 4,
          children: [
            _toggle(e, 'lockRatio', Icons.link, 'قفل التناسب'),
            _icon(Icons.restart_alt, 'الحجم الأصلي',
                () => _change(() => resetSize(e))),
          ],
        ),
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
            e['type'] == 'scene' ||
            e['type'] == 'quote' ||
            e['type'] == 'clipping' ||
            e['type'] == 'shape' ||
            e['type'] == 'backdrop')
          ..._wrapSection(e),
        if (e['type'] == 'backdrop') ...[
          _heading('اللون الأساسي'),
          _swatches(e, 'color'),
          _heading('اللون الثاني'),
          _swatches(e, 'color2'),
        ],
        if (e['type'] == 'clipping')
          _field('تعديل القصاصة', 'فتح', () => _editClipping(e)),
        if (e['type'] == 'quote') ...[
          _heading('لون العلامة'),
          _swatches(e, 'color'),
          _field('خيارات الاقتباس', 'فتح', () => _quoteSheet(e)),
        ],
        if (e['type'] != 'text' &&
            e['type'] != 'quote' &&
            e['type'] != 'clipping' &&
            e['type'] != 'scene' &&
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
      _slider(e, 'wordSpace', 'تباعد الكلمات (أضعاف)', 0.5, 3, 1),
      _slider(e, 'paraGap', 'تباعد الفقرات', 0, 40, 0),
      _slider(e, 'pad', 'الهامش الداخلي', 0, 40, 0),
      if (!RegExp('[\u0600-\u06FF]').hasMatch(e['text'] as String))
        _slider(e, 'letterSpacing', 'تباعد الحروف', -2, 20, 0),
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
            () => _change(() => e
              ..['bg'] = 0
              ..remove('bgGradient'))),
      ]),
      _swatches(e, 'bg'),
    ];
  }

  List<Widget> _imageTab(Json e) => [
        _heading('الصورة'),
        _field('استبدال', 'من المعرض', () async {
          final path = await BackgroundManager.fromGallery();
          if (path != null) {
            _change(() => forgetSize(e)..['path'] = path);
          }
        }),
        _field('قص وفلاتر', 'فتح', _crop),
        _field('الخلفية', 'إزالة', () => _removeBackground(e)),
        _field('القص', 'قص العنصر يدوياً أو ذكياً', () => _cutout(e)),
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
      'scene': 'صورة توضيحية',
      'quote': 'علامة اقتباس',
      'clipping': 'قصاصة صحفية',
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
              if (height != null)
                IconButton(
                  tooltip: 'رجوع للأقسام',
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints(minWidth: 40, minHeight: 32),
                  icon: const Icon(Icons.arrow_back, color: _blue),
                  onPressed: _closePanel,
                ),
              for (final t in tabs.entries)
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _tab = t.key),
                    child: Container(
                      margin: const EdgeInsets.all(3),
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      decoration: BoxDecoration(
                        color: tab == t.key ? _blue : _soft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(t.value,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: tab == t.key ? Colors.white : _navy)),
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
              children: _cards(body),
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

  @override
  Widget build(BuildContext context) {
    _loadContours();
    if (_ready) fitTexts(_doc.items, _doc.h);
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final size = MediaQuery.of(context).size;
    final portrait = size.height > size.width;
    final canvas = LayoutBuilder(
                      builder: (context, constraints) {
                        _view = constraints.biggest;
                        return Listener(
                          onPointerDown: _fingerDown,
                          onPointerMove: _fingerMove,
                          onPointerUp: _fingerUp,
                          onPointerCancel: _fingerUp,
                          child: InteractiveViewer(
                            transformationController: _zoom,
                            minScale: 0.5,
                            maxScale: 8,
                            boundaryMargin: const EdgeInsets.all(300),
                            panEnabled: !_drawing && !_pinching,
                            scaleEnabled: false,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: FittedBox(child: _pageView()),
                              ),
                            ),
                          ),
                        );
                      },
                    );
    final selected =
        !_multi && _sel != null && _doc.items.contains(_sel) ? _sel : null;
    if (selected == null) _dock = null;
    return Theme(
      data: appTheme(Pal.dark ? Brightness.dark : Brightness.light, seed: _blue),
      child: PopScope(
      canPop: _dock == null &&
          _cat == null &&
          !_showPanel &&
          !_side &&
          (selected == null),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          setState(() {
            if (_dock == null && _cat == null && !_browse) _sel = null;
            _browse = false;
            _dock = null;
            _cat = null;
            _showPanel = false;
            _side = false;
          });
        }
      },
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: (Pal.dark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark)
              .copyWith(
                  systemNavigationBarColor: _ink,
                  systemNavigationBarIconBrightness:
                      Pal.dark ? Brightness.light : Brightness.dark),
          child: SafeArea(
          child: Column(
            children: [
              if (!_full) _actions(),
              Expanded(
                child: Row(
                  textDirection: TextDirection.ltr,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ColoredBox(
                        // الخلفية الهادئة حول الصفحة
                        color: Colors.transparent,
                        child: Stack(children: [
                          Positioned.fill(child: canvas),
                          // أزرار العرض عائمة أسفل مساحة العمل
                          if (_dock == null && !_showPanel)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 6,
                              child: Center(
                                // يصغر إن ضاقت المساحة بلوحة الطبقات
                                child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Material(
                                  color: _ink.withOpacity(0.92),
                                  borderRadius: BorderRadius.circular(20),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: _viewControls()),
                                  ),
                                ),
                              ),
                              ),
                            ),
                        ]),
                      ),
                    ),
                    if (_side && !_full)
                      SizedBox(
                        width: min(170, size.width * 0.45),
                        child: Directionality(
                          textDirection: TextDirection.rtl,
                          child: LayersManager(
                            items: _doc.items.cast<Json>(),
                            selected: selected,
                            edit: _change,
                            select: (e) => setState(() {
                              _multi = false;
                              _sel = e;
                            }),
                            delete: _delete,
                            close: () => setState(() => _side = false),
                          ),
                        ),
                      ),
                    if (!portrait && !_full)
                      _properties(width: min(200, size.width * 0.23)),
                  ],
                ),
              ),
              if (_thumbs && !_full) _thumbStrip(portrait),
              if (!_full) _panelBox(selected, portrait, size),
            ],
          ),
        ),
        ),
      ),
    ));
  }
}

// عنوان بطاقة في لوحة الخصائص
class _Head extends StatelessWidget {
  const _Head(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 6),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 14,
              decoration: BoxDecoration(
                  color: const Color(0xFF0F52D9),
                  borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF0B2A6F),
                      fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      );
}

// المقبض يستجيب لأصغر حركة: مهلة السحب المعتادة تضيع الضبط الدقيق
// حدود القناع أثناء تعديل نقاطه، وأذرع مقبضي النقطة المحددة
class _MaskOutline extends CustomPainter {
  _MaskOutline(this.paths, this.color, this.width, this.picked, this.key,
      {this.closed = true});
  final bool closed;
  final List<MaskContour> paths;
  final Color color;
  final double width;
  final (int, int)? picked;
  final String key;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color;
    canvas.drawPath(
        closed ? contourPath(paths, size) : bezierPath(paths[0], false, size),
        line);
    final at = picked;
    if (at == null || at.$1 >= paths.length || at.$2 >= paths[at.$1].length) {
      return;
    }
    final n = paths[at.$1][at.$2];
    Offset p(int k) => Offset(n[k] * size.width, n[k + 1] * size.height);
    canvas.drawLine(p(2), p(0), line);
    canvas.drawLine(p(0), p(4), line);
  }

  @override
  bool shouldRepaint(_MaskOutline old) =>
      old.key != key || old.picked != picked || old.width != width;
}

class _FineDrag extends StatelessWidget {
  const _FineDrag({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
            gestureSettings: const DeviceGestureSettings(touchSlop: 3)),
        child: Builder(builder: (context) => child),
      );
}

// شبكة أوامر القسم: صفان ظاهران، وطرف الثالث يدل على وجود المزيد
class _CommandGrid extends StatefulWidget {
  const _CommandGrid({required this.items});
  final List<Widget> items;

  @override
  State<_CommandGrid> createState() => _CommandGridState();
}

class _CommandGridState extends State<_CommandGrid> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final items = widget.items;
        final cell = box.maxWidth / 5;
        return Scrollbar(
          controller: _scroll,
          thumbVisibility: items.length > 10,
          child: Center(
            child: SingleChildScrollView(
              key: const ValueKey('command-grid'),
              controller: _scroll,
              child: SizedBox(
                width: box.maxWidth,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < items.length; i += 5)
                      SizedBox(
                        height: 66,
                        child: Row(children: [
                          for (final w in items.skip(i).take(5))
                            SizedBox(width: cell, child: Center(child: w)),
                        ]),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      });
}
