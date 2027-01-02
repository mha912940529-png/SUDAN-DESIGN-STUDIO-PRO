import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'background_manager.dart';
import 'card_sheet.dart';
import 'collage/studio.dart';
import 'collage/view.dart';
import 'clippings/painter.dart' show ClipPhotos, blendShader, imageShader;
import 'element_library.dart';
import 'contour.dart';
import 'shadow.dart';
import 'story/controls.dart';
import 'story/cutout.dart';
import 'story/sizes.dart';
import 'emoji_keyboard.dart';
import 'font_manager.dart';
import 'newspaper_model.dart' show Json;
import 'newspaper_painters.dart'
    show FlowPainter, elementContent, placedImage, textFits;
import 'press/effects.dart' show decorate;
import 'press/layers.dart';
import 'press/encoders.dart';
import 'press/output.dart' show Raw, decodeRaw;
import 'press/masks.dart';
import 'press/text_shapes.dart';
import 'photo_studio.dart';
import 'project_storage.dart';
import 'shapes.dart';
import 'tool_bar.dart';
import 'tools_data.dart';
import 'settings/store.dart';
import 'settings/theme.dart';

Uint8List _jpg(Raw raw) =>
    encodeJpeg(raw.rgba, raw.width, raw.height, quality: 92);

class Layer {
  Layer(this.data);
  final Map<String, dynamic> data;

  factory Layer.create(String type, String value, double x, double y,
      {double w = 200, double h = 200}) {
    return Layer({
      'id': DateTime.now().microsecondsSinceEpoch,
      'type': type,
      'value': value,
      'x': x,
      'y': y,
      'w': w,
      'h': h,
      'scale': 1.0,
      'rotation': 0.0,
      'opacity': 1.0,
      'color': type == 'frame' ? 0xFFD4AF37 : 0xFF2D7FF9,
      'font': 'Cairo',
      'weight': 500,
      'thickness': type == 'frame' ? 18.0 : 8.0,
      'filled': true,
      'stroke': false,
      'shadow': false,
      'bg': false,
      'gradient': false,
      'threeD': false,
    });
  }

  int get id => data['id'] as int;
  String get type => data['type'] as String;
  String get value => data['value'] as String;
  int get color => data['color'] as int;
  String get font => data['font'] as String;
  int get weight => (data['weight'] ?? 500) as int;
  double number(String k) => (data[k] as num).toDouble();
  bool flag(String k) => (data[k] ?? false) as bool;
}

class Project {
  Project({
    required this.id,
    required this.name,
    required this.w,
    required this.h,
    required this.layers,
    required this.updated,
    this.color = 0xFFFFFFFF,
    this.gradient = -1,
    this.pattern = 'none',
    this.image,
    this.thumb,
    this.px,
    this.blur = 0,
    this.dim = 0,
    this.blend,
    this.blendType = 'linear',
    this.blendAngle = 45,
    this.intensity = 1,
  });

  factory Project.blank(String studio, CanvasSize s) {
    final now = DateTime.now();
    return Project(
      id: '${now.microsecondsSinceEpoch}',
      name: '$studio - ${s.name}',
      w: s.w,
      h: s.h,
      layers: [],
      updated: now,
    );
  }

  factory Project.fromJson(Map<String, dynamic> j) {
    final project = Project._fields(j);
    if (j['pages'] != null) {
      project.pages = [
        for (final m in j['pages'] as List) Map<String, dynamic>.from(m as Map)
      ];
      project.page = j['page'] as int;
    }
    return project;
  }

  factory Project._fields(Map<String, dynamic> j) => Project(
        id: j['id'] as String,
        name: j['name'] as String,
        w: (j['w'] as num).toDouble(),
        h: (j['h'] as num).toDouble(),
        layers: [
          for (final l in j['layers'] as List)
            Layer(Map<String, dynamic>.from(l as Map)),
        ],
        updated: DateTime.parse(j['updated'] as String),
        color: j['color'] as int,
        gradient: j['gradient'] as int,
        pattern: j['pattern'] as String,
        image: j['image'] as String?,
        thumb: j['thumb'] as String?,
        px: j['px'] as int?,
        blur: ((j['blur'] ?? 0) as num).toDouble(),
        dim: ((j['dim'] ?? 0) as num).toDouble(),
        blend: (j['blend'] as List?)?.cast<int>(),
        blendType: (j['blendType'] ?? 'linear') as String,
        blendAngle: ((j['blendAngle'] ?? 45) as num).toDouble(),
        intensity: ((j['intensity'] ?? 1) as num).toDouble(),
      );

  final String id;
  String name;
  double w;
  double h;
  final List<Layer> layers;
  DateTime updated;
  int color;
  int gradient;
  String pattern;
  String? image;
  String? thumb;
  // طول الضلع الأكبر بالبكسل عند التصدير
  int? px;
  double blur, dim;
  // الألوان المتراكبة للخلفية ودرجة لونها
  List<int>? blend;
  String blendType;
  double blendAngle, intensity;

  // الصفحات: الصفحة المفتوحة محتواها في الحقول أعلاه، والباقية محفوظة هنا.
  // تصميم بصفحة واحدة تبقى قائمته فارغة كما كانت المشاريع القديمة
  List<Map<String, dynamic>> pages = [];
  int page = 0;
  int get pageCount => pages.isEmpty ? 1 : pages.length;

  Map<String, dynamic> pageData() => jsonDecode(jsonEncode({
        'layers': [for (final l in layers) l.data],
        'color': color,
        'gradient': gradient,
        'pattern': pattern,
        'image': image,
        'blur': blur,
        'dim': dim,
        'blend': blend,
        'blendType': blendType,
        'blendAngle': blendAngle,
        'intensity': intensity,
      })) as Map<String, dynamic>;

  void _show(Map<String, dynamic> j) {
    layers
      ..clear()
      ..addAll([
        for (final l in j['layers'] as List)
          Layer(Map<String, dynamic>.from(l as Map))
      ]);
    color = j['color'] as int;
    gradient = j['gradient'] as int;
    pattern = j['pattern'] as String;
    image = j['image'] as String?;
    blur = (j['blur'] as num).toDouble();
    dim = (j['dim'] as num).toDouble();
    blend = (j['blend'] as List?)?.cast<int>();
    blendType = j['blendType'] as String;
    blendAngle = (j['blendAngle'] as num).toDouble();
    intensity = (j['intensity'] as num).toDouble();
  }

  void _stash() {
    if (pages.isEmpty) pages = [pageData()];
    pages[page] = pageData();
  }

  void goToPage(int i) {
    if (i < 0 || i >= pageCount || i == page) return;
    _stash();
    page = i;
    _show(pages[i]);
  }

  // صفحة بعد الحالية: فارغة بيضاء أو نسخة منها
  void addPage({bool copy = false}) {
    _stash();
    final next = copy
        ? pageData()
        : {
            ...pageData(),
            'layers': <dynamic>[],
            'color': 0xFFFFFFFF,
            'gradient': -1,
            'pattern': 'none',
            'image': null,
            'blur': 0,
            'dim': 0,
            'blend': null,
            'intensity': 1,
          };
    pages.insert(page + 1, next);
    page++;
    _show(next);
  }

  void removePage() {
    if (pageCount < 2) return;
    pages.removeAt(page);
    page = min(page, pages.length - 1);
    _show(pages[page]);
    if (pages.length == 1) pages = [];
  }

  void movePage(int step) {
    final to = page + step;
    if (to < 0 || to >= pageCount) return;
    _stash();
    pages.insert(to, pages.removeAt(page));
    page = to;
  }

  // تغيير المقاس يشمل كل الصفحات
  void scaleOtherPages(double sx, double sy, double k) {
    for (var i = 0; i < pages.length; i++) {
      if (i == page) continue;
      for (final l in pages[i]['layers'] as List) {
        final layer = Layer(l as Map<String, dynamic>);
        l['x'] = layer.number('x') * sx;
        l['y'] = layer.number('y') * sy;
        l['scale'] = layer.number('scale') * k;
      }
    }
  }

  Map<String, dynamic> toJson() => {
        if (pages.length > 1) ...{
          'pages': [
            for (var i = 0; i < pages.length; i++)
              i == page ? pageData() : pages[i]
          ],
          'page': page,
        },
        if (blend != null) 'blend': blend,
        'blendType': blendType,
        'blendAngle': blendAngle,
        'intensity': intensity,
        'id': id,
        'name': name,
        'w': w,
        'h': h,
        'layers': [for (final l in layers) l.data],
        'updated': updated.toIso8601String(),
        'color': color,
        'gradient': gradient,
        'pattern': pattern,
        'image': image,
        'thumb': thumb,
        'px': px,
        'blur': blur,
        'dim': dim,
      };
}

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.project, this.pickImage});
  final Project project;
  // اختيار صورة التعبئة (المعرض افتراضياً)
  final Future<String?> Function()? pickImage;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen>
    with WidgetsBindingObserver {
  // حفظ تلقائي: كل بضع ثوان وعند ترك التطبيق، حتى لا يضيع العمل
  Timer? _autosave;
  late String _stored;

  @override
  void initState() {
    super.initState();
    _stored = _snapshot();
    WidgetsBinding.instance.addObserver(this);
    _autosave =
        Timer.periodic(const Duration(seconds: 3), (_) => _keep());
  }

  @override
  void dispose() {
    _autosave?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _keep();
  }

  Future<void> _keep() async {
    if (!_dirty) return;
    final now = _snapshot();
    if (now == _stored) return;
    _stored = now;
    try {
      await ProjectStorage.saveData(p);
      _stored = _snapshot();
    } catch (e) {
      _stored = '';
      debugPrint('تعذر الحفظ التلقائي: $e');
    }
  }

  final _canvasKey = GlobalKey();
  Layer? _selected;
  bool _dirty = false;
  bool _clear = false;
  double _startScale = 1;
  double _startRotation = 0;
  final _undo = <String>[];
  final _redo = <String>[];
  String? _lastTag;
  DateTime _lastTime = DateTime.now();

  Project get p => widget.project;

  bool _side = false; // قائمة الطبقات بجانب التصميم
  String _maskGroup = 'أقواس';
  final _sizes = <String, double>{}; // حجم خط النص المحتوى في مربعه

  // اللوحة المفتوحة أسفل الشاشة، و null يعني شريط الأدوات
  String? _panel;
  String _adjustTab = 'الحجم';
  bool _mixing = false; // تحكم تراكب الألوان مفتوح
  String? _effect;
  String _backgroundTab = '';
  double _step = 10;
  Offset _from = Offset.zero;
  double _fromScale = 1, _fromSize = 1, _fromAngle = 0;

  void _open(String? panel) => setState(() {
        _mixing = false;
        _panel = panel;
        _backgroundTab = '';
      });

  String _snapshot() => jsonEncode(p.toJson());

  // tag يدمج الحركة المستمرة (سحب أو منزلق) في خطوة تراجع واحدة
  void _change(VoidCallback fn, {String? tag}) => setState(() {
        final now = DateTime.now();
        final merge = tag != null &&
            tag == _lastTag &&
            now.difference(_lastTime).inMilliseconds < 600;
        if (!merge) {
          _undo.add(_snapshot());
          if (_undo.length > 40) _undo.removeAt(0);
          _redo.clear();
        }
        _lastTag = tag;
        _lastTime = now;
        fn();
        _dirty = true;
      });

  void _travel(List<String> from, List<String> to) {
    if (from.isEmpty) return;
    setState(() {
      to.add(_snapshot());
      final old = Project.fromJson(
          jsonDecode(from.removeLast()) as Map<String, dynamic>);
      p.layers
        ..clear()
        ..addAll(old.layers);
      p.color = old.color;
      p.gradient = old.gradient;
      p.pattern = old.pattern;
      p.image = old.image;
      p.w = old.w;
      p.h = old.h;
      p.px = old.px;
      p.blur = old.blur;
      p.dim = old.dim;
      p.blend = old.blend;
      p.blendType = old.blendType;
      p.blendAngle = old.blendAngle;
      p.intensity = old.intensity;
      p.pages = old.pages;
      p.page = old.page;
      _selected = null;
      _lastTag = null;
      _dirty = true;
    });
  }

  void _delete(Layer layer) => _change(() {
        p.layers.removeWhere((l) => l.id == layer.id);
        _selected = null;
      });

  void _add(String type, String value, {double w = 200, double h = 200}) {
    _change(() {
      final layer = Layer.create(type, value, p.w / 2, p.h / 2, w: w, h: h);
      p.layers.add(layer);
      _selected = layer;
    });
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  Future<String?> _ask(String title, [String initial = '']) {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller, maxLines: null, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('موافق'),
          ),
        ],
      ),
    );
  }

  Future<T?> _pick<T>(Map<String, T> options) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        children: [
          for (final e in options.entries)
            ListTile(
              title: Text(e.key),
              onTap: () => Navigator.pop(ctx, e.value),
            ),
        ],
      ),
    );
  }

  Future<Uint8List> _capture(double ratio) async {
    setState(() => _selected = null);
    for (final l in p.layers) {
      if (l.data['fill'] != null) {
        await ClipPhotos.instance.load(l.data['fill'] as String);
      }
    }
    await WidgetsBinding.instance.endOfFrame;
    final boundary = _canvasKey.currentContext!.findRenderObject()!
        as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: ratio);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return bytes!.buffer.asUint8List();
  }

  Future<void> _save() async {
    await ProjectStorage.save(p, await _capture(0.4));
    _dirty = false;
  }

  // ───── الصفحات ─────

  void _goPage(int i) => setState(() {
        p.goToPage(i);
        _selected = null;
        _panel = null;
      });

  void _pageAdd({bool copy = false}) => _change(() {
        p.addPage(copy: copy);
        _selected = null;
      });

  Future<void> _pageRemove() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('حذف الصفحة ${p.page + 1}؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('إلغاء')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('حذف')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    _change(() {
      p.removePage();
      _selected = null;
    });
  }

  // شريط صغير عائم: تنقل بين الصفحات وإضافة وخيارات
  Widget _pageBar() {
    Widget button(String tip, IconData icon, VoidCallback? onTap, String k) =>
        IconButton(
            key: ValueKey(k),
            tooltip: tip,
            visualDensity: VisualDensity.compact,
            onPressed: onTap,
            icon: Directionality(
                textDirection: TextDirection.ltr, child: Icon(icon, size: 22)));
    return Material(
      color: Pal.surface.withOpacity(0.94),
      elevation: 2,
      borderRadius: BorderRadius.circular(22),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        button('الصفحة السابقة', Icons.chevron_right,
            p.page == 0 ? null : () => _goPage(p.page - 1), 'page-prev'),
        Text('${p.page + 1} / ${p.pageCount}',
            key: const ValueKey('page-label'),
            textDirection: TextDirection.ltr,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
        button(
            'الصفحة التالية',
            Icons.chevron_left,
            p.page >= p.pageCount - 1 ? null : () => _goPage(p.page + 1),
            'page-next'),
        button('صفحة جديدة', Icons.note_add_outlined, _pageAdd, 'page-add'),
        PopupMenuButton<String>(
          key: const ValueKey('page-menu'),
          tooltip: 'خيارات الصفحة',
          icon: const Icon(Icons.more_vert, size: 20),
          onSelected: (v) {
            switch (v) {
              case 'copy':
                _pageAdd(copy: true);
              case 'delete':
                _pageRemove();
              case 'before':
                _change(() => p.movePage(-1));
              case 'after':
                _change(() => p.movePage(1));
            }
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'copy', child: Text('نسخ الصفحة')),
            PopupMenuItem(
                value: 'before',
                enabled: p.page > 0,
                child: const Text('تقديم الصفحة')),
            PopupMenuItem(
                value: 'after',
                enabled: p.page < p.pageCount - 1,
                child: const Text('تأخير الصفحة')),
            PopupMenuItem(
                value: 'delete',
                enabled: p.pageCount > 1,
                child: const Text('حذف الصفحة')),
          ],
        ),
      ]),
    );
  }

  // صور كل الصفحات بالترتيب، ثم العودة للصفحة التي كانت مفتوحة
  Future<List<Uint8List>> _allPages(double ratio) async {
    final open = p.page;
    final shots = <Uint8List>[];
    try {
      for (var i = 0; i < p.pageCount; i++) {
        setState(() => p.goToPage(i));
        final files = [
          if (p.image != null) p.image!,
          for (final l in p.layers)
            if (l.type == 'image') l.value,
          for (final l in p.layers)
            if (l.type == 'collage') ...collagePhotos(l.data['collage'] as Map),
        ];
        // الصور تُحمّل قبل الالتقاط حتى لا تخرج الصفحة ناقصة
        for (final path in files) {
          if (mounted && File(path).existsSync()) {
            await precacheImage(FileImage(File(path)), context);
          }
        }
        shots.add(await _capture(ratio));
      }
    } finally {
      if (mounted) setState(() => p.goToPage(open));
    }
    return shots;
  }

  Future<void> _export() async {
    final many = p.pageCount > 1;
    final card = isBusinessCard(p.w, p.h);
    final grid = cardGrid(p.h > p.w);
    final kind = await _pick({
      many ? 'صورة PNG للصفحة الحالية' : 'صورة PNG عالية الدقة': 'png',
      'PNG بخلفية شفافة': 'png0',
      'صورة JPG (حجم أصغر)': 'jpg',
      many ? 'ملف PDF بكل الصفحات (${p.pageCount})' : 'ملف PDF': 'pdf',
      if (card)
        'ورقة A4 للطباعة (${grid.cols * grid.rows} كروت'
            '${many ? '، وجه لكل صفحة' : ''})': 'sheet',
    });
    if (kind == null) return;
    try {
      await _save();
      if (kind == 'png0') setState(() => _clear = true);
      final List<Uint8List> shots;
      final all = kind == 'pdf' || kind == 'sheet';
      final ratio = p.px == null
          ? 3.0
          : (p.px! / max(p.w, p.h)).clamp(1, 5).toDouble();
      try {
        shots = all
            ? await _allPages(ratio)
            : [await _capture(ratio)];
      } finally {
        if (mounted) setState(() => _clear = false);
      }
      if (kind == 'sheet') {
        await Printing.sharePdf(
            bytes: await cardSheet(shots, portrait: p.h > p.w).save(),
            filename: 'cards_${p.id}.pdf');
      } else if (!all) {
        final jpg = kind == 'jpg';
        final bytes = jpg
            ? await compute(_jpg, await decodeRaw(shots.first))
            : shots.first;
        final path = await FilePicker.platform.saveFile(
            fileName: 'design_${p.id}.${jpg ? 'jpg' : 'png'}', bytes: bytes);
        if (path != null) _message('تم الحفظ');
      } else {
        final doc = pw.Document();
        final isA4 = p.w == a4.w && p.h == a4.h;
        for (final shot in shots) {
          doc.addPage(pw.Page(
            pageFormat: isA4 ? PdfPageFormat.a4 : PdfPageFormat(p.w, p.h),
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Center(
              child: pw.Image(pw.MemoryImage(shot), fit: pw.BoxFit.contain),
            ),
          ));
        }
        await Printing.sharePdf(
            bytes: await doc.save(), filename: 'design_${p.id}.pdf');
      }
    } catch (e) {
      _message('فشل التصدير: $e');
    }
  }

  Future<void> _addText() async {
    final text = await _ask('النص');
    if (text != null && text.trim().isNotEmpty) _add('text', text, w: 300);
  }

  Future<void> _addImage() async {
    final path = await BackgroundManager.fromGallery();
    if (path == null) return;
    final img = await decodeImageFromList(await File(path).readAsBytes());
    if (!mounted) return;
    _add('image', path, w: 300, h: 300 * img.height / img.width);
    img.dispose();
  }

  Future<void> _collage([Layer? old]) async {
    final data = await Navigator.push<CollageData>(
        context,
        MaterialPageRoute(
            builder: (_) => CollageStudio(
                initial: old == null
                    ? newCollage()
                    : (old.data['collage'] as Map).cast<String, dynamic>())));
    if (data == null || !mounted) return;
    if (old != null) {
      _change(() => old.data['collage'] = data);
      return;
    }
    final side = min(p.w, p.h) * 0.8;
    _change(() {
      final layer = Layer.create(
          'collage', 'collage', p.w / 2, p.h / 2, w: side, h: side);
      layer.data['collage'] = data;
      p.layers.add(layer);
      _selected = layer;
    });
  }

  Future<void> _addElement() async {
    final path = await pickElement(context);
    if (path == null) return;
    final img = await decodeImageFromList(await File(path).readAsBytes());
    if (!mounted) return;
    _add('image', path, w: 300, h: 300 * img.height / img.width);
    img.dispose();
  }

  Future<void> _editImage(Layer layer, {String tab = 'filters'}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute<({String path, int w, int h})>(
        builder: (_) => PhotoStudio(
          path: layer.value,
          original: (layer.data['original'] ?? layer.value) as String,
          tab: tab,
        ),
      ),
    );
    if (result == null || !mounted) return;
    _change(() {
      layer.data['original'] ??= layer.value;
      layer.data['value'] = result.path;
      layer.data['h'] = layer.number('w') * result.h / result.w;
      _selected = layer;
    });
  }

  Future<void> _addEmoji() async {
    final e = await pickEmoji(context);
    if (e != null) _add('emoji', e, w: 120, h: 120);
  }

  Future<void> _addShape() async {
    final s = await pickShape(context);
    if (s != null) _add('shape', s);
  }

  Future<void> _addFrame() async {
    final target = _selected;
    final f = await pickFrame(context);
    if (f == null) return;
    _change(() {
      final frame =
          Layer.create('frame', f, p.w / 2, p.h / 2, w: 320, h: 320);
      if (target != null && target.type != 'frame') {
        for (final k in ['x', 'y', 'rotation', 'scale']) {
          frame.data[k] = target.data[k];
        }
        frame.data['w'] = target.number('w') + 36;
        if (target.type != 'text') {
          frame.data['h'] = target.number('h') + 36;
        }
      }
      p.layers.add(frame);
      _selected = frame;
    });
  }

  Future<void> _font() async {
    final current = _selected?.font;
    final f = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => Column(children: [
        Row(children: [
          IconButton(
              key: const ValueKey('font-back'),
              tooltip: 'رجوع',
              onPressed: () => Navigator.pop(ctx),
              icon: const Icon(Icons.arrow_back)),
          const Text('الخط', style: TextStyle(fontWeight: FontWeight.w800)),
        ]),
        Expanded(
          child: GridView.count(
            crossAxisCount: 4,
            childAspectRatio: 2.4,
            padding: const EdgeInsets.all(8),
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            children: [
              for (final name in FontManager.all)
                OutlinedButton(
                  key: ValueKey('font-$name'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    backgroundColor: name == current
                        ? Colors.blue.withValues(alpha: 0.25)
                        : null,
                  ),
                  onPressed: () => Navigator.pop(ctx, name),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(name,
                        style: FontManager.style(
                            name, const TextStyle(fontSize: 12))),
                  ),
                ),
            ],
          ),
        ),
      ]),
    );
    if (f != null) _change(() => _selected?.data['font'] = f);
  }

  void _move(int step) {
    final i = p.layers.indexOf(_selected!);
    final j = i + step;
    if (j < 0 || j >= p.layers.length) return;
    _change(() {
      final l = p.layers.removeAt(i);
      p.layers.insert(j, l);
    });
  }

  Color? _tint(Layer l) =>
      l.data['tint'] == null ? null : Color(l.data['tint'] as int);

  static Gradient _linear(List<Color> colors, double degrees) {
    final a = degrees * pi / 180;
    return LinearGradient(
        begin: Alignment(-cos(a), -sin(a)),
        end: Alignment(cos(a), sin(a)),
        colors: colors);
  }

  // صورة تملأ العنصر، أو ألوان متراكبة بنوعها واتجاهها
  ui.Shader? _fillShader(Layer l, Rect r) {
    final path = l.data['fill'] as String?;
    final image = path == null ? null : ClipPhotos.instance[path];
    if (image != null) return imageShader(image, r);
    final colors = l.data['blend'] as List?;
    if (colors == null) return null;
    return blendShader({
      'colors': colors,
      'type': l.data['blendType'],
      'angle': l.data['blendAngle'],
      'mid': l.data['blendMid'],
    }, r);
  }

  Widget _filled(Layer l, Widget child, {Gradient? fallback}) {
    final path = l.data['fill'] as String?;
    if (path == null && l.data['blend'] == null && fallback == null) {
      return child;
    }
    if (path != null) ClipPhotos.instance.load(path);
    return ListenableBuilder(
      listenable: ClipPhotos.instance,
      builder: (context, _) => ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) =>
            _fillShader(l, r) ??
            fallback?.createShader(r) ??
            LinearGradient(colors: [Color(l.color), Color(l.color)])
                .createShader(r),
        child: child,
      ),
    );
  }

  Widget _content(Layer l) {
    final w = l.number('w');
    final h = l.number('h');
    final color = Color(l.color);
    Widget child;
    switch (l.type) {
      case 'text':
        return l.flag('box') ? _boxed(l) : _text(l, w);
      case 'emoji':
        child = SizedBox(
          width: w,
          height: h,
          child: FittedBox(child: Text(l.value)),
        );
      case 'image':
        child = Image.file(
          File(l.value),
          width: w,
          height: h,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              SizedBox(width: w, height: h, child: const Icon(Icons.broken_image)),
        );
        // الصورة داخل القناع تكبر وتتحرك دون تغيير الشكل
        if (l.data['mask'] != null) child = placedImage(l.data, child);
        final radius = ((l.data['radius'] ?? 0) as num).toDouble();
        if (radius > 0 && l.data['mask'] == null) {
          child = ClipRRect(
              borderRadius: BorderRadius.circular(min(w, h) / 2 * radius),
              child: child);
        }
      case 'frame':
        child = CustomPaint(
          size: Size(w, h),
          painter: FramePainter(l.value, color, l.number('thickness')),
        );
      case 'collage':
        child = SizedBox(
            width: w,
            height: h,
            child: CollageView(
                (l.data['collage'] as Map).cast<String, dynamic>()));
      default:
        child = CustomPaint(
          size: Size(w, h),
          painter: ShapePainter(
              l.value, color, l.flag('filled'), l.number('thickness')),
        );
    }
    if (l.type == 'shape' || l.type == 'frame') child = _filled(l, child);
    if (l.data['mask'] != null) {
      child = decorate({'mask': l.data['mask']},
          SizedBox(width: w, height: h, child: child));
    }
    final tint = _tint(l);
    if (tint != null) {
      child = ColorFiltered(
        colorFilter:
            ColorFilter.mode(tint.withOpacity(0.55), BlendMode.srcATop),
        child: child,
      );
    }
    return child;
  }

  // العنصر كما يظهر: قلبه وظله وشفافيته
  Widget _look(Layer l) {
    var child = _content(l);
    if (l.flag('flipX') || l.flag('flipY')) {
      child = Transform.flip(
          flipX: l.flag('flipX'), flipY: l.flag('flipY'), child: child);
    }
    return Opacity(
      opacity: l.number('opacity'),
      child: withShadow(l.data, child, fit: StackFit.passthrough),
    );
  }

  // مواضع الصور بإحداثيات مربع النص
  List<Rect> _wrapAround(Layer text, double width, double height) {
    final scale = text.number('scale');
    final origin = Offset(text.number('x') - width * scale / 2,
        text.number('y') - height * scale / 2);
    final result = <Rect>[];
    for (final l in p.layers) {
      if (l.type != 'image' || l.flag('hidden')) continue;
      final a = l.number('rotation');
      final w = l.number('w') * l.number('scale');
      final h = l.number('h') * l.number('scale');
      final parts = contourCache[l.value]?.rects(Size(w, h)) ??
          [Offset.zero & Size(w, h)];
      for (final part in parts) {
        final c = part.center - Offset(w / 2, h / 2);
        final r = Rect.fromCenter(
          center: Offset(l.number('x'), l.number('y')) +
              Offset(c.dx * cos(a) - c.dy * sin(a),
                  c.dx * sin(a) + c.dy * cos(a)),
          width: part.width * cos(a).abs() + part.height * sin(a).abs(),
          height: part.width * sin(a).abs() + part.height * cos(a).abs(),
        ).shift(-origin);
        result.add(Rect.fromLTRB(r.left / scale, r.top / scale,
                r.right / scale, r.bottom / scale)
            .inflate(8));
      }
    }
    return result;
  }

  Widget _wrapped(Layer l, double width, TextStyle style) {
    // التدوير يلغي الالتفاف لأن الحساب أفقي
    final straight = l.number('rotation').abs() < 0.01;
    FlowPainter painter(List<Rect> obstacles) => FlowPainter(
          text: l.value,
          style: style,
          align: 'center',
          lineHeight: 56,
          obstacles: obstacles,
          showOverflow: false,
        );
    var obstacles = <Rect>[];
    var height = painter(obstacles).layout(Size(width, double.infinity)).height;
    // ارتفاع النص يؤثر في موضعه، فنعيد الحساب حتى يستقر
    for (var i = 0; straight && i < 3; i++) {
      obstacles = _wrapAround(l, width, height);
      height = painter(obstacles).layout(Size(width, double.infinity)).height;
    }
    return SizedBox(
      width: width,
      height: max(56, height),
      child: CustomPaint(painter: painter(obstacles)),
    );
  }

  Widget _text(Layer l, double width) {
    final weight = FontWeight.values[l.weight ~/ 100 - 1];
    final leading = l.data['leading'] as num?;
    Widget line(TextStyle style) {
      final font = FontManager.style(
          l.font,
          style.copyWith(
              fontWeight: weight, height: leading?.toDouble()));
      if (l.flag('wrap')) return _wrapped(l, width, font);
      return Text(l.value, textAlign: TextAlign.center, style: font);
    }

    double number(String key, double other) =>
        ((l.data[key] ?? other) as num).toDouble();
    final color = Color(l.color);
    final glow = number('glowSize', 14);
    final glowColor = Color((l.data['glowColor'] ?? l.color) as int);
    Widget face = line(TextStyle(
      fontSize: 40,
      color: color,
      shadows: [
        if (l.flag('glow')) ...[
          Shadow(blurRadius: glow, color: glowColor),
          Shadow(blurRadius: glow * 2, color: glowColor),
        ],
        if (l.flag('shadow'))
          const Shadow(
              blurRadius: 8, offset: Offset(3, 3), color: Colors.black54),
      ],
    ));
    face = _filled(l, face,
        fallback: l.flag('gradient')
            ? _linear([
                color,
                Color((l.data['gradientColor'] ?? 0xFFFF4081) as int)
              ], number('gradientAngle', 0))
            : null);
    final depth = number('depth', 6).round();
    final angle = number('depthAngle', 45) * pi / 180;
    return Container(
      width: width,
      decoration: l.flag('bg')
          ? BoxDecoration(
              color: l.data['bgColor'] == null
                  ? Colors.black54
                  : Color(l.data['bgColor'] as int),
              borderRadius: BorderRadius.circular(number('bgRadius', 0)))
          : null,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (l.flag('threeD'))
            for (var i = depth; i > 0; i--)
              Transform.translate(
                offset: Offset(cos(angle), sin(angle)) * (i * 1.414),
                child: line(TextStyle(
                    fontSize: 40,
                    color: Color.lerp(color, Colors.black, 0.6))),
              ),
          if (l.flag('stroke'))
            line(TextStyle(
              fontSize: 40,
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeJoin = StrokeJoin.round
                ..strokeWidth = number('strokeWidth', 5)
                ..color = l.data['strokeColor'] != null
                    ? Color(l.data['strokeColor'] as int)
                    : color.computeLuminance() > 0.5
                        ? Colors.black
                        : Colors.white,
            )),
          face,
        ],
      ),
    );
  }

  // النص في مربع: أعمدة أو داخل شكل، ويتغير حجم الخط حتى يظهر كله
  Json _boxJson(Layer l) => <String, dynamic>{
        'type': 'text',
        'text': l.value,
        'font': l.font,
        'weight': l.weight,
        'color': l.color,
        'x': 0.0,
        'y': 0.0,
        'w': l.number('w'),
        'h': l.number('h'),
        'pad': 0.0,
        'spacing': ((l.data['leading'] ?? 1.5) as num).toDouble(),
        'align': 'justify',
        'columns': l.data['columns'] ?? 1,
        'colGap': 24.0,
        if (l.data['mask'] != null) 'mask': l.data['mask'],
      };

  Widget _boxed(Layer l) {
    final e = _boxJson(l);
    final key = jsonEncode(e);
    final size = _sizes[key] ??= () {
      var low = 4.0, high = 300.0;
      for (var i = 0; i < 12; i++) {
        final mid = (low + high) / 2;
        textFits(e, const [], size: mid) ? low = mid : high = mid;
      }
      return (low * 10).floor() / 10;
    }();
    if (_sizes.length > 80) _sizes.remove(_sizes.keys.first);
    final shown = {...e, 'size': size}..remove('mask');
    // القناع هنا يوجه الأسطر ولا يقص الحروف
    if (e['mask'] != null) shown['mask'] = e['mask'];
    return _filled(
      l,
      SizedBox(
        width: l.number('w'),
        height: l.number('h'),
        child: elementContent(shown, [shown]),
      ),
    );
  }

  Offset _toCanvas(Offset global) {
    final box = _canvasKey.currentContext!.findRenderObject()! as RenderBox;
    return box.globalToLocal(global);
  }

  // مقدار تصغير اللوحة على الشاشة، لتبقى المقابض بحجم الإصبع
  double get _viewScale {
    final box = _canvasKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return 0.6;
    final d = (box.localToGlobal(Offset(p.w, 0)) -
            box.localToGlobal(Offset.zero))
        .distance;
    return d > 0 ? d / p.w : 0.6;
  }

  void _dragStart(Layer l, DragStartDetails d) {
    _from = _toCanvas(d.globalPosition) -
        Offset(l.number('x'), l.number('y'));
    _fromScale = l.number('scale');
    _fromAngle = l.number('rotation');
  }

  // موضع اللمس بمحاور العنصر نفسه
  Offset _local(Offset v, double angle) => Offset(
      v.dx * cos(angle) + v.dy * sin(angle),
      -v.dx * sin(angle) + v.dy * cos(angle));

  void _handleDrag(Layer l, String kind, DragUpdateDetails d) {
    final v = _toCanvas(d.globalPosition) -
        Offset(l.number('x'), l.number('y'));
    final a = l.number('rotation');
    _change(() {
      switch (kind) {
        case 'scale':
          if (_from.distance > 1) {
            l.data['scale'] = (_fromScale * v.distance / _from.distance)
                .clamp(0.1, 10.0)
                .toDouble();
          }
        case 'rotate':
          var r = _fromAngle + v.direction - _from.direction;
          r = atan2(sin(r), cos(r));
          // التقاط الزوايا القائمة
          for (final snap in [-pi, -pi / 2, 0.0, pi / 2, pi]) {
            if ((r - snap).abs() < 0.05) r = snap;
          }
          l.data['rotation'] = r;
        case 'width':
          final change =
              (_local(v, a).dx.abs() - _local(_from, a).dx.abs()) * 2;
          l.data['w'] = (_fromSize + change / l.number('scale'))
              .clamp(30.0, p.w * 3)
              .toDouble();
        case 'height':
          final change =
              (_local(v, a).dy.abs() - _local(_from, a).dy.abs()) * 2;
          l.data['h'] = (_fromSize + change / l.number('scale'))
              .clamp(10.0, p.h * 3)
              .toDouble();
      }
    }, tag: '$kind${l.id}');
  }

  Widget _handle(Layer l, String kind, IconData icon, Color color, double size,
          {VoidCallback? onTap}) =>
      GestureDetector(
        key: ValueKey('handle-$kind'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onPanStart: onTap != null
            ? null
            : (d) {
                _dragStart(l, d);
                _fromSize = l.number(kind == 'height' ? 'h' : 'w');
              },
        onPanUpdate: onTap != null ? null : (d) => _handleDrag(l, kind, d),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: size * 0.07)),
          child: Icon(icon, size: size * 0.6, color: Colors.white),
        ),
      );

  Widget _layer(Layer l) {
    if (l.flag('hidden')) return SizedBox.shrink(key: ValueKey(l.id));
    final selected = _selected?.id == l.id;
    final locked = l.flag('locked');
    final size = selected ? 30 / _viewScale / l.number('scale') : 0.0;
    const blue = Color(0xFF1E6BFF);
    Widget body = _look(l);
    if (selected) {
      final canSize = l.type != 'emoji';
      // العنصر القصير كالنص تبتعد مقابضه خارجه حتى لا تغطيه
      final flowing = l.type == 'text' && !l.flag('box');
      final thin = flowing || l.number('h') < size * 2;
      body = Stack(
        children: [
          Padding(
            padding: EdgeInsets.all(thin ? size : size / 2),
            child: Container(
              foregroundDecoration: BoxDecoration(
                  border: Border.all(
                      color: locked ? Colors.orange : Colors.blueAccent,
                      width: max(2, size * 0.07))),
              child: body,
            ),
          ),
          if (locked)
            Positioned(
              left: 0,
              top: 0,
              child: _handle(l, 'unlock', Icons.lock, Colors.orange, size,
                  onTap: () => _change(() => l.data['locked'] = false)),
            )
          else ...[
            Positioned(
              left: 0,
              top: 0,
              child: _handle(l, 'delete', Icons.close, Colors.red, size,
                  onTap: () => _delete(l)),
            ),
            Positioned(
              right: 0,
              top: 0,
              child: _handle(l, 'copy', Icons.copy, Colors.teal, size,
                  onTap: () => _duplicate(l)),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: _handle(l, 'scale', Icons.open_in_full, blue, size),
            ),
            Positioned(
              left: 0,
              bottom: 0,
              child: _handle(l, 'rotate', Icons.rotate_right, blue, size),
            ),
            if (canSize)
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _handle(l, 'width', Icons.swap_horiz, blue, size),
                ),
              ),
            if (canSize && !flowing)
              Positioned.fill(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: _handle(l, 'height', Icons.swap_vert, blue, size),
                ),
              ),
          ],
        ],
      );
    }
    return Positioned(
      key: ValueKey(l.id),
      left: l.number('x'),
      top: l.number('y'),
      child: FractionalTranslation(
        translation: const Offset(-0.5, -0.5),
        child: Transform.rotate(
          angle: l.number('rotation'),
          child: Transform.scale(
            scale: l.number('scale'),
            child: GestureDetector(
              onTap: () => setState(() => _selected = l),
              onDoubleTap: l.type != 'text'
                  ? null
                  : () async {
                      final t = await _ask('تعديل النص', l.value);
                      if (t != null && t.isNotEmpty) {
                        _change(() => l.data['value'] = t);
                      }
                    },
              onScaleStart: (_) {
                setState(() => _selected = l);
                _startScale = l.number('scale');
                _startRotation = l.number('rotation');
              },
              onScaleUpdate: (d) {
                if (l.flag('locked')) return;
                final delta = _toCanvas(d.focalPoint) -
                    _toCanvas(d.focalPoint - d.focalPointDelta);
                _change(() {
                  // المجموعة تتحرك معاً
                  final group = l.data['group'];
                  for (final other in p.layers) {
                    if (group != null &&
                        other.data['group'] == group &&
                        other.id != l.id &&
                        !other.flag('locked')) {
                      other.data['x'] = other.number('x') + delta.dx;
                      other.data['y'] = other.number('y') + delta.dy;
                    }
                  }
                  l.data['x'] = l.number('x') + delta.dx;
                  l.data['y'] = l.number('y') + delta.dy;
                  if (d.pointerCount > 1) {
                    l.data['scale'] =
                        (_startScale * d.scale).clamp(0.1, 10.0).toDouble();
                    final r = _startRotation + d.rotation;
                    l.data['rotation'] = atan2(sin(r), cos(r));
                  }
                }, tag: 'drag${l.id}');
              },
              child: body,
            ),
          ),
        ),
      ),
    );
  }

  void _duplicate(Layer l) => _change(() {
        final data =
            Map<String, dynamic>.from(jsonDecode(jsonEncode(l.data)) as Map);
        data['id'] = DateTime.now().microsecondsSinceEpoch;
        data['x'] = l.number('x') + 30;
        data['y'] = l.number('y') + 30;
        data['locked'] = false;
        data.remove('group');
        final copy = Layer(data);
        p.layers.add(copy);
        _selected = copy;
      });

  // ───── الأوامر واللوحات المدمجة ─────

  void _openAdjust(String tab) {
    _adjustTab = tab;
    _open('adjust');
  }

  Future<void> _resizePage() async {
    final size = await pickPageSize(context);
    if (size == null || !mounted) return;
    _change(() {
      final sx = size.w / p.w, sy = size.h / p.h, k = min(sx, sy);
      for (final l in p.layers) {
        l.data['x'] = l.number('x') * sx;
        l.data['y'] = l.number('y') * sy;
        l.data['scale'] = l.number('scale') * k;
      }
      p.scaleOtherPages(sx, sy, k);
      p.w = size.w;
      p.h = size.h;
      p.px = max(size.pxW, size.pxH);
    });
    _message('المقاس الآن ${size.pxW}×${size.pxH}');
  }

  Future<void> _reshape(Layer l) async {
    final next = l.type == 'frame'
        ? await pickFrame(context)
        : await pickShape(context);
    if (next != null) _change(() => l.data['value'] = next);
  }

  Future<void> _cutout(Layer l) async {
    final path = await showCutout(context, l.value);
    if (path == null || !mounted) return;
    _change(() {
      l.data['original'] ??= l.value;
      l.data['value'] = path;
    });
  }

  void _set(Layer l, String key, Object? value, [bool continuous = false]) =>
      _change(() => l.data[key] = value,
          tag: continuous ? '$key${l.id}' : null);

  Widget _bar(Layer l, String key, IconData icon, String label, double min,
          double max,
          {double? other, String Function(double)? show, double? step}) {
    final value = ((l.data[key] ?? other ?? min) as num).toDouble();
    return ValueBar(
      icon: icon,
      label: label,
      value: value,
      min: min,
      max: max,
      step: step,
      show: show?.call(value),
      onChanged: (v) => _set(l, key, v, true),
    );
  }

  Widget? _buildPanel() {
    final s = _selected;
    Widget shell(String title, Widget child, {double height = 190}) =>
        PanelShell(
            title: title,
            height: height,
            onBack: () => _open(null),
            child: child);
    switch (_panel) {
      case 'background':
        return _backgroundPanel();
      case 'adjust':
        return s == null
            ? null
            : shell('التحكم في العنصر', _adjustPanel(s), height: 214);
      case 'shadow':
        return s == null
            ? null
            : shell('الظل', _shadowPanel(s), height: 232);
      case 'effects':
        return s == null || s.type != 'text'
            ? null
            : shell('تأثيرات النص', _effectsPanel(s), height: 232);
      case 'color':
        return s == null ? null : shell('الألوان', _colorPanel(s), height: 196);
      case 'mask':
        return s == null || (s.type != 'image' && s.type != 'shape')
            ? null
            : shell('القناع', _maskPanel(s), height: 236);
      case 'textbox':
        return s == null || s.type != 'text'
            ? null
            : shell('أعمدة وأشكال', _textBoxPanel(s), height: 170);
      default:
        return null;
    }
  }

  Future<void> _fillImage(Layer s) async {
    final path = await (widget.pickImage ?? BackgroundManager.fromGallery)();
    if (path == null || !mounted) return;
    await ClipPhotos.instance.load(path);
    if (mounted) _set(s, 'fill', path);
  }

  Widget _chip(String key, String label, bool on, VoidCallback tap) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: ChoiceChip(
          key: ValueKey(key),
          visualDensity: VisualDensity.compact,
          label: Text(label, style: const TextStyle(fontSize: 11)),
          selected: on,
          onSelected: (_) => tap(),
        ),
      );

  Widget _maskPanel(Layer s) {
    final mask = (s.data['mask'] as Map?)?.cast<String, dynamic>();
    void apply(String name, List<MaskContour> paths) => _change(() {
          final next = maskOf(name, paths);
          if (mask?['feather'] != null) next['feather'] = mask!['feather'];
          s.data['mask'] = next;
        });
    return ListView(padding: EdgeInsets.zero, children: [
      SizedBox(
        height: 36,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final (i, g) in allMasks.keys.indexed)
            _chip('mask-group-$i', g, g == _maskGroup,
                () => setState(() => _maskGroup = g)),
        ]),
      ),
      PickRow([
        PickTile(
          key: const ValueKey('mask-none'),
          label: 'بدون',
          icon: Icons.block,
          on: mask == null,
          onTap: () => _change(() => s.data.remove('mask')),
        ),
        for (final (i, m) in allMasks[_maskGroup]!.entries.indexed)
          PickTile(
            key: ValueKey('mask-$i'),
            label: m.key,
            on: mask?['name'] == m.key,
            preview: CustomPaint(
                size: const Size(30, 26), painter: MaskIcon(m.key, m.value)),
            onTap: () => apply(m.key, m.value()),
          ),
      ]),
      if (mask != null) ...[
        ValueBar(
          icon: Icons.blur_circular,
          label: 'تنعيم الحواف',
          value: ((mask['feather'] ?? 0) as num).toDouble(),
          min: 0,
          max: 30,
          step: 1,
          onChanged: (v) => _change(
              () => s.data['mask'] = {...mask, 'feather': v},
              tag: 'feather${s.id}'),
        ),
        Center(
          child: FilterChip(
            key: const ValueKey('mask-invert'),
            label: const Text('عكس القناع', style: TextStyle(fontSize: 11)),
            selected: mask['invert'] == true,
            onSelected: (v) =>
                _change(() => s.data['mask'] = {...mask, 'invert': v}),
          ),
        ),
        if (s.type == 'image') ...[
          _bar(s, 'imgZoom', Icons.zoom_in, 'تكبير الصورة', 0.5, 5,
              other: 1, step: 0.05, show: (v) => '${(v * 100).round()}%'),
          _bar(s, 'imgX', Icons.swap_horiz, 'يمين/يسار', -1.5, 1.5,
              other: 0, step: 0.02),
          _bar(s, 'imgY', Icons.swap_vert, 'أعلى/أسفل', -1.5, 1.5,
              other: 0, step: 0.02),
        ],
      ],
    ]);
  }

  // نص حر، أو أعمدة، أو داخل شكل
  void _textBox(Layer s, {int columns = 1, String? shape}) {
    _change(() {
      final d = s.data;
      d.remove('mask');
      if (columns == 1 && shape == null) {
        d['box'] = false;
        d.remove('columns');
        return;
      }
      if (d['box'] != true) {
        final side = min(p.w, p.h) * 0.8 / s.number('scale');
        d['w'] = side;
        d['h'] = side;
      }
      d['box'] = true;
      d['wrap'] = false;
      d['columns'] = columns;
      if (shape != null) {
        // الدائرة تحتاج مربعاً متساوي الأضلاع
        final side = max(s.number('w'), s.number('h'));
        d['w'] = side;
        d['h'] = side;
        d['mask'] = namedMask(shape);
      }
    });
  }

  Widget _textBoxPanel(Layer s) {
    final boxed = s.flag('box');
    return TextShapePanel(
      free: !boxed,
      columns: boxed ? (s.data['columns'] ?? 1) as int : 1,
      shape: (s.data['mask'] as Map?)?['name'] as String?,
      note: 'في الأعمدة والأشكال يتغير حجم الخط تلقائياً: كبّر المربع أو صغّره. '
          'تأثيرات الحدود والتوهج للنص الحر فقط.',
      onFree: () => _textBox(s),
      onColumns: (n) => _textBox(s, columns: n),
      onShape: (name) => _textBox(s, shape: name),
    );
  }

  // قائمة الطبقات: الترتيب والإخفاء والقفل والتجميع
  Widget _layersSide() {
    final items = <Json>[for (final l in p.layers) l.data];
    return SizedBox(
      width: 168,
      child: LayersManager(
        items: items,
        selected: _selected?.data,
        close: () => setState(() => _side = false),
        select: (e) => setState(() {
          _selected = p.layers.firstWhere((l) => identical(l.data, e));
          _panel = null;
        }),
        delete: (e) => _change(() {
          p.layers.removeWhere((l) => identical(l.data, e));
          items.remove(e);
          _selected = null;
        }),
        edit: (change) => _change(() {
          change();
          p.layers
            ..clear()
            ..addAll([for (final e in items) Layer(e)]);
          final id = _selected?.id;
          _selected = null;
          for (final l in p.layers) {
            if (l.id == id && !l.flag('hidden')) _selected = l;
          }
        }),
      ),
    );
  }

  Widget _mixPanel(Layer s) {
    final angle = ((s.data['blendAngle'] ?? 45) as num).toDouble();
    final mid = ((s.data['blendMid'] ?? 0.5) as num).toDouble();
    return ListView(padding: EdgeInsets.zero, children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        IconButton(
          key: const ValueKey('mix-back'),
          tooltip: 'رجوع للألوان',
          onPressed: () => setState(() => _mixing = false),
          icon: const Icon(Icons.arrow_back, size: 18),
        ),
        for (final (type, name) in const [
          ('linear', 'خطي'),
          ('radial', 'دائري'),
          ('sweep', 'زاوي'),
        ])
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: ChoiceChip(
              key: ValueKey('mix-$type'),
              visualDensity: VisualDensity.compact,
              label: Text(name, style: const TextStyle(fontSize: 11)),
              selected: (s.data['blendType'] ?? 'linear') == type,
              onSelected: (_) => _set(s, 'blendType', type),
            ),
          ),
      ]),
      ValueBar(
          icon: Icons.rotate_right,
          label: 'الاتجاه',
          value: angle,
          min: 0,
          max: 360,
          step: 15,
          show: '${angle.round()}°',
          onChanged: (v) => _set(s, 'blendAngle', v, true)),
      ValueBar(
          icon: Icons.gradient,
          label: 'موضع المزج',
          value: mid,
          min: 0,
          max: 1,
          step: 0.05,
          show: '${(mid * 100).round()}%',
          onChanged: (v) => _set(s, 'blendMid', v, true)),
    ]);
  }

  Widget _colorPanel(Layer s) {
    // الصور والإيموجي تأخذ صبغة فوقها، والبقية يتغير لونها
    final tinted = s.type == 'image' || s.type == 'emoji';
    if (_mixing && s.data['blend'] != null) return _mixPanel(s);
    return Column(children: [
      if (!tinted)
        SizedBox(
          height: 30,
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            TextButton.icon(
              key: const ValueKey('color-mix'),
              onPressed: s.data['blend'] == null
                  ? null
                  : () => setState(() => _mixing = true),
              icon: const Icon(Icons.gradient, size: 16),
              label: const Text('تحكم التراكب'),
            ),
            TextButton.icon(
              key: const ValueKey('color-fill'),
              onPressed: () => _fillImage(s),
              icon: const Icon(Icons.wallpaper, size: 16),
              label: const Text('تعبئة بصورة'),
            ),
            if (s.data['fill'] != null)
              IconButton(
                tooltip: 'إزالة الصورة',
                padding: EdgeInsets.zero,
                onPressed: () => _set(s, 'fill', null),
                icon: const Icon(Icons.hide_image, size: 18),
              ),
          ]),
        ),
      if (tinted)
        TextButton.icon(
          onPressed: () => _set(s, 'tint', null),
          icon: const Icon(Icons.format_color_reset, size: 16),
          label: const Text('إزالة التلوين'),
        ),
      Expanded(
        child: ColorPanel(
          key: ValueKey('color-${s.id}'),
          color: s.color,
          onColor: (c) => _change(() {
            s.data[tinted ? 'tint' : 'color'] = c;
            s.data.remove('blend');
            s.data.remove('fill');
          }, tag: 'color${s.id}'),
          onBlend: tinted
              ? null
              : (colors) => _change(() {
                    s.data['gradient'] = false;
                    s.data.remove('fill');
                    colors == null
                        ? s.data.remove('blend')
                        : s.data['blend'] = List<int>.of(colors);
                  }),
        ),
      ),
    ]);
  }

  Widget _adjustPanel(Layer s) {
    final isText = s.type == 'text';
    const tabs = {
      'الحجم': Icons.photo_size_select_large,
      'التحريك': Icons.open_with,
      'التدوير': Icons.rotate_90_degrees_ccw,
      'السمك': Icons.line_weight,
      'الشفافية': Icons.opacity,
    };
    Widget act(IconData icon, String label, VoidCallback tap,
            {bool on = false, Widget? preview}) =>
        PickTile(
            icon: preview == null ? icon : null,
            preview: preview,
            label: label,
            on: on,
            width: 56,
            height: 50,
            onTap: tap);
    void move(double dx, double dy) {
      if (s.flag('locked')) return;
      _change(() {
        s.data['x'] = s.number('x') + dx;
        s.data['y'] = s.number('y') + dy;
      }, tag: 'move${s.id}');
    }

    // نصف العرض والارتفاع الظاهرين، للمحاذاة إلى حواف الصفحة
    final halfW = s.number('w') * s.number('scale') / 2;
    final halfH = isText ? 30.0 : s.number('h') * s.number('scale') / 2;
    final degrees = s.number('rotation') * 180 / pi;

    Widget body() {
      switch (_adjustTab) {
        case 'التحريك':
          return ListView(padding: EdgeInsets.zero, children: [
            PickRow([
              act(Icons.arrow_upward, 'أعلى', () => move(0, -_step)),
              act(Icons.arrow_downward, 'أسفل', () => move(0, _step)),
              act(Icons.arrow_back, 'يسار', () => move(-_step, 0)),
              act(Icons.arrow_forward, 'يمين', () => move(_step, 0)),
              for (final step in const [1.0, 10.0, 50.0])
                act(Icons.straighten, 'خطوة ${step.round()}',
                    () => setState(() => _step = step),
                    on: _step == step),
            ]),
            PickRow([
              act(
                  Icons.filter_center_focus,
                  'توسيط',
                  () => move(
                      p.w / 2 - s.number('x'), p.h / 2 - s.number('y'))),
              act(Icons.align_vertical_center, 'وسط أفقي',
                  () => move(p.w / 2 - s.number('x'), 0)),
              act(Icons.align_horizontal_center, 'وسط رأسي',
                  () => move(0, p.h / 2 - s.number('y'))),
              act(Icons.align_horizontal_right, 'أقصى يمين',
                  () => move(p.w - halfW - s.number('x'), 0)),
              act(Icons.align_horizontal_left, 'أقصى يسار',
                  () => move(halfW - s.number('x'), 0)),
              act(Icons.align_vertical_top, 'أعلى الصفحة',
                  () => move(0, halfH - s.number('y'))),
              act(Icons.align_vertical_bottom, 'أسفل الصفحة',
                  () => move(0, p.h - halfH - s.number('y'))),
            ]),
          ]);
        case 'التدوير':
          return ListView(padding: EdgeInsets.zero, children: [
            ValueBar(
              icon: Icons.rotate_right,
              label: 'الزاوية',
              value: degrees,
              min: -180,
              max: 180,
              step: 1,
              show: '${degrees.round()}°',
              onChanged: (v) => _set(s, 'rotation', v * pi / 180, true),
            ),
            PickRow([
              for (final a in const [0, 45, 90, 180, -90, -45])
                act(Icons.rotate_right, '$a°',
                    () => _set(s, 'rotation', a * pi / 180)),
              act(Icons.flip, 'قلب أفقي',
                  () => _set(s, 'flipX', !s.flag('flipX')),
                  on: s.flag('flipX')),
              act(Icons.flip_camera_android, 'قلب رأسي',
                  () => _set(s, 'flipY', !s.flag('flipY')),
                  on: s.flag('flipY')),
            ]),
          ]);
        case 'السمك':
          if (isText) {
            return ListView(padding: EdgeInsets.zero, children: [
              PickRow([
                for (final (name, w) in const [
                  ('رفيع', 300),
                  ('وسط', 500),
                  ('سميك', 700),
                  ('سميك جداً', 900),
                ])
                  act(Icons.format_bold, name, () => _set(s, 'weight', w),
                      on: s.weight == w,
                      preview: Text('أبج',
                          style: FontManager.style(
                              s.font,
                              TextStyle(
                                  color: chromeFg,
                                  fontSize: 15,
                                  fontWeight: FontWeight.values[w ~/ 100 - 1])))),
              ]),
              _bar(s, 'leading', Icons.format_line_spacing, 'تباعد الأسطر',
                  1, 3,
                  other: 1.6, show: (v) => v.toStringAsFixed(1)),
            ]);
          }
          if (s.type == 'shape' || s.type == 'frame') {
            return ListView(padding: EdgeInsets.zero, children: [
              _bar(s, 'thickness', Icons.line_weight, 'السمك', 1, 60, step: 1),
              if (s.type == 'shape')
                PickRow([
                  act(Icons.square, 'معبأ', () => _set(s, 'filled', true),
                      on: s.flag('filled')),
                  act(Icons.check_box_outline_blank, 'مفرغ',
                      () => _set(s, 'filled', false),
                      on: !s.flag('filled')),
                ]),
            ]);
          }
          if (s.type == 'image') {
            return _bar(s, 'radius', Icons.rounded_corner, 'استدارة', 0, 1,
                other: 0, show: (v) => '${(v * 100).round()}%');
          }
          return Center(
              child: Text('هذا العنصر ليس له سمك',
                  style: TextStyle(color: chromeMuted)));
        case 'الشفافية':
          return ListView(padding: EdgeInsets.zero, children: [
            _bar(s, 'opacity', Icons.opacity, 'الظهور', 0.05, 1,
                show: (v) => '${(v * 100).round()}%'),
            PickRow([
              for (var i = 100; i >= 10; i -= 10)
                PickTile(
                  key: ValueKey('opacity-$i'),
                  label: '$i%',
                  width: 44,
                  height: 34,
                  on: (s.number('opacity') * 100).round() == i,
                  onTap: () => _set(s, 'opacity', i / 100),
                ),
            ]),
          ]);
        default:
          return ListView(padding: EdgeInsets.zero, children: [
            _bar(s, 'scale', Icons.zoom_out_map, 'التحجيم', 0.1, 6,
                step: 0.05, show: (v) => '${(v * 100).round()}%'),
            if (s.type != 'emoji')
              _bar(s, 'w', Icons.swap_horiz, 'العرض', 30, max(p.w * 2, 100),
                  step: 4),
            if (s.type != 'text' && s.type != 'emoji')
              _bar(s, 'h', Icons.swap_vert, 'الطول', 10, max(p.h * 2, 100),
                  step: 4),
            PickRow([
              act(Icons.width_full, 'ملء العرض', () => _change(() {
                    s.data['x'] = p.w / 2;
                    s.data['scale'] = p.w / s.number('w');
                  })),
              if (s.type != 'text' && s.type != 'emoji')
                act(Icons.fullscreen, 'ملء الصفحة', () => _change(() {
                      s.data['x'] = p.w / 2;
                      s.data['y'] = p.h / 2;
                      s.data['w'] = p.w;
                      s.data['h'] = p.h;
                      s.data['scale'] = 1.0;
                      s.data['rotation'] = 0.0;
                    })),
              act(Icons.restart_alt, 'الحجم الأصلي',
                  () => _set(s, 'scale', 1.0)),
            ]),
          ]);
      }
    }

    return Column(children: [
      PickRow([
        for (final t in tabs.entries)
          PickTile(
              key: ValueKey('tab-${t.key}'),
              icon: t.value,
              label: t.key,
              on: _adjustTab == t.key,
              width: 60,
              height: 46,
              onTap: () => setState(() => _adjustTab = t.key)),
      ]),
      Expanded(child: body()),
    ]);
  }

  static const _arrows = <String, IconData>{
    'أعلى يسار': Icons.north_west,
    'أعلى': Icons.north,
    'أعلى يمين': Icons.north_east,
    'يسار': Icons.west,
    'حول العنصر': Icons.blur_circular,
    'يمين': Icons.east,
    'أسفل يسار': Icons.south_west,
    'أسفل': Icons.south,
    'أسفل يمين': Icons.south_east,
  };

  Widget _shadowPanel(Layer s) {
    void on(VoidCallback fn) => _change(() {
          s.data['shadowOn'] = true;
          s.data['shadow'] = false;
          fn();
        });
    final enabled = s.flag('shadowOn');
    final angle = s.data['shadowAngle'] as num?;
    Widget bar(String key, IconData icon, String label, double max,
            double other, String Function(double) show) =>
        ValueBar(
          icon: icon,
          label: label,
          value: ((s.data[key] ?? other) as num).toDouble(),
          min: 0,
          max: max,
          show: show(((s.data[key] ?? other) as num).toDouble()),
          onChanged: (v) => _change(() {
            s.data['shadowOn'] = true;
            s.data['shadow'] = false;
            s.data.putIfAbsent('shadowAngle', () => 45);
            s.data[key] = v;
          }, tag: '$key${s.id}'),
        );
    return ListView(padding: EdgeInsets.zero, children: [
      PickRow([
        PickTile(
            icon: Icons.not_interested,
            label: 'بدون',
            on: !enabled,
            width: 52,
            height: 46,
            onTap: () => _change(() {
                  s.data['shadowOn'] = false;
                  s.data['shadow'] = false;
                })),
        for (final (name, a) in shadowDirections)
          PickTile(
              key: ValueKey('shadow-$name'),
              icon: _arrows[name],
              label: name,
              on: enabled && angle?.toDouble() == a,
              width: 62,
              height: 46,
              onTap: () => on(() => s.data['shadowAngle'] = a)),
      ]),
      bar('shadowDist', Icons.open_in_full, 'الامتداد', 60, 10,
          (v) => '${v.round()}'),
      bar('shadowSpread', Icons.line_weight, 'السماكة', 40, 0,
          (v) => '${v.round()}'),
      bar('shadowBlur', Icons.blur_on, 'النعومة', 40, 6, (v) => '${v.round()}'),
      bar('shadowOpacity', Icons.contrast, 'الدرجة', 1, 0.45,
          (v) => '${(v * 100).round()}%'),
      Swatches(
          current: s.data['shadowColor'] as int?,
          onPick: (c) => on(() {
                s.data.putIfAbsent('shadowAngle', () => 45);
                s.data['shadowColor'] = c;
              })),
    ]);
  }

  static const _effectNames = <String, String>{
    'stroke': 'حدود',
    'glow': 'توهج',
    'threeD': 'ثلاثي الأبعاد',
    'gradient': 'تدرج',
    'bg': 'خلفية',
    'wrap': 'التفاف',
  };

  Widget _effectsPanel(Layer s) {
    // معاينة مصغرة لكل تأثير بلون النص وخطه
    Widget preview(String? key) {
      final data = Map<String, dynamic>.from(s.data)
        ..['value'] = 'أب'
        ..['w'] = 90.0
        ..['wrap'] = false
        ..['bg'] = false
        ..['shadow'] = false
        ..['glow'] = false
        ..['stroke'] = false
        ..['threeD'] = false
        ..['gradient'] = false
        ..remove('blend');
      if (key != null) data[key] = true;
      return FittedBox(child: _text(Layer(data), 90));
    }

    void toggle(String key) {
      _effect = key;
      _change(() {
        s.data[key] = !s.flag(key);
        if (key == 'gradient' && s.flag(key)) s.data.remove('blend');
      });
    }

    const directions = <(IconData, double)>[
      (Icons.east, 0),
      (Icons.south_east, 45),
      (Icons.south, 90),
      (Icons.south_west, 135),
      (Icons.west, 180),
      (Icons.north_west, 225),
      (Icons.north, 270),
      (Icons.north_east, 315),
    ];
    Widget arrows(String key, double other) => PickRow([
          for (final (icon, a) in directions)
            PickTile(
                key: ValueKey('$key-${a.round()}'),
                icon: icon,
                label: '${a.round()}°',
                on: ((s.data[key] ?? other) as num).toDouble() == a,
                width: 40,
                height: 42,
                onTap: () => _set(s, key, a)),
        ]);
    Widget colors(String key) => Swatches(
        current: s.data[key] as int?, onPick: (c) => _set(s, key, c));

    return ListView(padding: EdgeInsets.zero, children: [
      PickRow([
        PickTile(
            label: 'بدون',
            preview: preview(null),
            width: 60,
            height: 62,
            onTap: () => _change(() {
                  for (final k in _effectNames.keys) {
                    s.data[k] = false;
                  }
                  s.data['shadow'] = false;
                  s.data['shadowOn'] = false;
                  s.data.remove('blend');
                  _effect = null;
                })),
        for (final e in _effectNames.entries)
          PickTile(
              key: ValueKey('effect-${e.key}'),
              label: e.value,
              preview: e.key == 'wrap'
                  ? Icon(Icons.wrap_text, color: chromeFg)
                  : preview(e.key),
              on: s.flag(e.key),
              width: 66,
              height: 62,
              onTap: () => toggle(e.key)),
        PickTile(
            label: 'ظل',
            preview: Icon(Icons.blur_on, color: chromeFg),
            on: s.flag('shadowOn'),
            width: 60,
            height: 62,
            onTap: () => _open('shadow')),
      ]),
      if (_effect == 'stroke' && s.flag('stroke')) ...[
        _bar(s, 'strokeWidth', Icons.line_weight, 'سمك الحد', 1, 20, other: 5),
        colors('strokeColor'),
      ],
      if (_effect == 'glow' && s.flag('glow')) ...[
        _bar(s, 'glowSize', Icons.flare, 'قوة التوهج', 2, 40, other: 14),
        colors('glowColor'),
      ],
      if (_effect == 'threeD' && s.flag('threeD')) ...[
        arrows('depthAngle', 45),
        _bar(s, 'depth', Icons.open_in_full, 'الامتداد', 1, 30,
            other: 6, step: 1),
      ],
      if (_effect == 'gradient' && s.flag('gradient')) ...[
        arrows('gradientAngle', 0),
        colors('gradientColor'),
      ],
      if (_effect == 'bg' && s.flag('bg')) ...[
        _bar(s, 'bgRadius', Icons.rounded_corner, 'الاستدارة', 0, 40,
            other: 0),
        colors('bgColor'),
      ],
    ]);
  }

  // ───── الخلفية ─────

  Future<void> _backgroundImage(Future<String?> Function() load) async {
    try {
      final path = await load();
      if (path != null && mounted) _change(() => p.image = path);
    } catch (e) {
      _message('$e');
    }
  }

  Widget _backgroundPanel() {
    Widget tile(IconData icon, String label, VoidCallback tap,
            {bool on = false}) =>
        PickTile(
            icon: icon,
            label: label,
            on: on,
            width: 70,
            height: 58,
            onTap: tap);
    Widget sample(
            {required Widget child,
            required VoidCallback onTap,
            required String label,
            Key? key,
            bool on = false}) =>
        PickTile(
            key: key,
            label: label,
            on: on,
            width: 62,
            height: 92,
            onTap: onTap,
            preview: ClipRRect(
                borderRadius: BorderRadius.circular(8), child: child));

    Widget body;
    switch (_backgroundTab) {
      case 'لون':
        body = Column(children: [
          Expanded(
            child: ColorPanel(
              color: p.color,
              onColor: (c) => _change(() {
                p.color = c;
                p.gradient = -1;
                p.blend = null;
              }, tag: 'bgcolor'),
              onBlend: (colors) => _change(() {
                p.gradient = -1;
                p.blend = colors == null ? null : List<int>.of(colors);
              }),
            ),
          ),
          ValueBar(
              key: const ValueKey('bg-intensity'),
              icon: Icons.tonality,
              label: 'درجة اللون',
              value: p.intensity,
              min: 0.05,
              max: 1,
              step: 0.05,
              show: '${(p.intensity * 100).round()}%',
              onChanged: (v) =>
                  _change(() => p.intensity = v, tag: 'intensity')),
          if (p.blend != null)
            PickRow([
              for (final (type, name) in const [
                ('linear', 'خطي'),
                ('radial', 'دائري'),
                ('sweep', 'زاوي'),
              ])
                PickTile(
                    key: ValueKey('bg-blend-$type'),
                    label: name,
                    height: 30,
                    on: p.blendType == type,
                    onTap: () => _change(() => p.blendType = type)),
              PickTile(
                  label: 'تدوير 45°',
                  height: 30,
                  onTap: () => _change(
                      () => p.blendAngle = (p.blendAngle + 45) % 360)),
            ]),
        ]);
      case 'تدرج':
        body = PickRow([
          for (var i = 0; i < gradients.length; i++)
            sample(
              key: ValueKey('gradient-$i'),
              label: 'تدرج ${i + 1}',
              on: p.gradient == i,
              onTap: () => _change(() => p.gradient = i),
              child: BackgroundView(
                  color: 0xFFFFFFFF, gradient: i, pattern: 'none'),
            ),
        ]);
      case 'نمط':
        body = PickRow([
          for (final e in patterns.entries)
            sample(
              key: ValueKey('pattern-${e.key}'),
              label: e.value,
              on: p.pattern == e.key,
              onTap: () => _change(() => p.pattern = e.key),
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: 110,
                  height: 160,
                  child: BackgroundView(
                      color: e.key == 'rays' ? 0xFF6C5CE7 : 0xFFFFFFFF,
                      gradient: -1,
                      pattern: e.key),
                ),
              ),
            ),
        ]);
      case 'تحسين':
        body = ListView(padding: EdgeInsets.zero, children: [
          ValueBar(
              icon: Icons.blur_on,
              label: 'التمويه',
              value: p.blur,
              min: 0,
              max: 20,
              onChanged: (v) => _change(() => p.blur = v, tag: 'bgblur')),
          ValueBar(
              icon: Icons.brightness_4,
              label: 'التعتيم',
              value: p.dim,
              min: 0,
              max: 0.85,
              show: '${(p.dim * 100).round()}%',
              onChanged: (v) => _change(() => p.dim = v, tag: 'bgdim')),
        ]);
      default:
        void needImage(VoidCallback fn) => p.image == null
            ? _message('لا توجد صورة خلفية. لإزالة خلفية صورة أضفتها: '
                'حددها ثم اضغط «تفريغ الخلفية»')
            : fn();
        body = SingleChildScrollView(
          child: Wrap(alignment: WrapAlignment.center, children: [
            tile(Icons.palette, 'لون',
                () => setState(() => _backgroundTab = 'لون')),
            tile(Icons.gradient, 'تدرج',
                () => setState(() => _backgroundTab = 'تدرج')),
            tile(Icons.texture, 'نمط',
                () => setState(() => _backgroundTab = 'نمط')),
            tile(Icons.photo_library, 'من المعرض',
                () => _backgroundImage(BackgroundManager.fromGallery)),
            tile(Icons.photo_camera, 'الكاميرا',
                () => _backgroundImage(BackgroundManager.fromCamera)),
            tile(Icons.link, 'من رابط', () async {
              final url = await _ask('رابط الصورة');
              if (url != null && url.isNotEmpty) {
                await _backgroundImage(() => BackgroundManager.fromUrl(url));
              }
            }),
            tile(Icons.tonality, 'تمويه وتعتيم',
                () => needImage(
                    () => setState(() => _backgroundTab = 'تحسين'))),
            tile(Icons.auto_fix_high, 'تفريغ الصورة', () => needImage(() async {
                  final path = await showCutout(context, p.image!);
                  if (path != null && mounted) {
                    _change(() => p.image = path);
                  }
                })),
            tile(Icons.hide_image, 'إزالة الصورة',
                () => needImage(() => _change(() => p.image = null))),
            tile(Icons.grid_on, 'شفافة', () => _change(() {
                  p.color = 0x00000000;
                  p.gradient = -1;
                  p.pattern = 'none';
                  p.image = null;
                })),
            tile(Icons.restart_alt, 'بيضاء', () => _change(() {
                  p.color = 0xFFFFFFFF;
                  p.gradient = -1;
                  p.pattern = 'none';
                  p.image = null;
                })),
          ]),
        );
    }
    return PanelShell(
      title: _backgroundTab.isEmpty ? 'الخلفية' : 'الخلفية ‹ $_backgroundTab',
      onBack: () => _backgroundTab.isEmpty
          ? _open(null)
          : setState(() => _backgroundTab = ''),
      child: body,
    );
  }

  Widget _action(IconData icon, String label, VoidCallback? onTap) {
    final color = onTap == null ? chromeFg.withOpacity(0.3) : chromeFg;
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 54,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 21, color: color),
            Text(label,
                maxLines: 1,
                style: TextStyle(fontSize: 10, height: 1.2, color: color)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    for (final l in p.layers) {
      if (l.type != 'image') continue;
      loadContour(l.value).then((found) {
        if (found && mounted) setState(() {});
      });
    }
    final s = _selected;
    final isText = s?.type == 'text';
    final panel = _buildPanel();
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        // زر الرجوع يغلق اللوحة أولاً
        if (_buildPanel() != null) {
          _open(null);
          return;
        }
        final navigator = Navigator.of(context);
        try {
          if (_dirty) await _save();
        } catch (e) {
          _message('تعذر الحفظ: $e');
        }
        navigator.pop();
      },
      child: Theme(
        data: appTheme(Pal.dark ? Brightness.dark : Brightness.light).copyWith(
            appBarTheme: AppBarTheme(
                backgroundColor: Colors.transparent,
                foregroundColor: chromeFg,
                systemOverlayStyle: Pal.dark
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark)),
        child: Scaffold(
        appBar: AppBar(
          actions: [
            _action(Icons.undo, 'تراجع',
                _undo.isEmpty ? null : () => _travel(_undo, _redo)),
            _action(Icons.redo, 'إعادة',
                _redo.isEmpty ? null : () => _travel(_redo, _undo)),
            _action(Icons.delete, 'حذف', s == null ? null : () => _delete(s)),
            _action(Icons.save, 'حفظ', () async {
              await _save();
              _message('تم حفظ المشروع');
            }),
            _action(Icons.ios_share, 'تصدير', _export),
          ],
        ),
        body: Row(children: [
          if (_side) _layersSide(),
          Expanded(child: Stack(children: [
          Positioned.fill(child: GestureDetector(
          onTap: () => setState(() => _selected = null),
          child: InteractiveViewer(
            minScale: 0.5,
            maxScale: 5,
            boundaryMargin: const EdgeInsets.all(300),
            child: Center(
              child: Padding(
                // متسع أسفل التصميم لشريط الصفحات
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 52),
                child: DesignSurface(child: FittedBox(
                  child: CustomPaint(
                    painter: CheckerPainter(),
                    child: RepaintBoundary(
                      key: _canvasKey,
                      child: SizedBox(
                        width: p.w,
                        height: p.h,
                        child: Stack(
                          key: const ValueKey('page'),
                          children: [
                            if (!_clear)
                              Positioned.fill(
                                child: BackgroundView(
                                color: p.color,
                                gradient: p.gradient,
                                pattern: p.pattern,
                                image: p.image,
                                blur: p.blur,
                                dim: p.dim,
                                blend: p.blend,
                                blendType: p.blendType,
                                blendAngle: p.blendAngle,
                                intensity: p.intensity,
                              ),
                            ),
                            for (final l in p.layers) _layer(l),
                          ],
                        ),
                      ),
                    ),
                  ),
                )),
              ),
            ),
          ),
        ),
        ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 4,
            child: Center(
                child: FittedBox(fit: BoxFit.scaleDown, child: _pageBar())),
          ),
          // زر الطبقات ظاهر دائماً فوق مساحة العمل
          PositionedDirectional(
            top: 8,
            start: 8,
            child: FloatingActionButton.small(
              key: const ValueKey('editor-layers'),
              heroTag: null,
              tooltip: 'الطبقات',
              onPressed: () => setState(() => _side = !_side),
              child: const Icon(Icons.layers),
            ),
          ),
        ]))]),
        bottomNavigationBar: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (panel != null) panel,
              Offstage(
                offstage: panel != null,
                child: GroupedToolBar({
                  'إضافة': [
                    ToolItem(Icons.title, 'نص', _addText),
                    ToolItem(Icons.image, 'صورة', _addImage),
                    ToolItem(
                        Icons.collections_bookmark, 'عناصر PNG', _addElement),
                    ToolItem(Icons.category, 'شكل', _addShape),
                    ToolItem(Icons.crop_square, 'برواز', _addFrame),
                    ToolItem(Icons.filter_vintage, 'إطارات منحنية', _collage),
                    if (_selected?.type == 'collage')
                      ToolItem(Icons.edit, 'تعديل الإطار',
                          () => _collage(_selected)),
                    ToolItem(Icons.emoji_emotions, 'إيموجي', _addEmoji),
                    ToolItem(Icons.wallpaper, 'خلفية',
                        () => _open('background')),
                    ToolItem(Icons.aspect_ratio, 'المقاس', _resizePage),
                  ],
                  'النص': [
                    ToolItem(Icons.font_download, 'خط', isText ? _font : null),
                    ToolItem(Icons.view_column, 'أعمدة وأشكال',
                        isText ? () => _open('textbox') : null),
                    ToolItem(Icons.format_bold, 'سمك',
                        isText ? () => _openAdjust('السمك') : null),
                    ToolItem(Icons.auto_awesome, 'تأثير',
                        isText ? () => _open('effects') : null),
                    ToolItem(Icons.palette, 'لون',
                        s == null ? null : () => _open('color')),
                  ],
                  'العنصر': [
                    ToolItem(
                        Icons.interests,
                        'القناع',
                        s?.type != 'image' && s?.type != 'shape'
                            ? null
                            : () => _open('mask')),
                    ToolItem(Icons.tune, 'ضبط',
                        s == null ? null : () => _openAdjust('الحجم')),
                    ToolItem(Icons.flip_to_front, 'للأمام',
                        s == null ? null : () => _move(1)),
                    ToolItem(Icons.flip_to_back, 'للخلف',
                        s == null ? null : () => _move(-1)),
                    ToolItem(Icons.blur_on, 'الظل',
                        s == null ? null : () => _open('shadow')),
                    ToolItem(Icons.color_lens, 'لون العنصر',
                        s == null ? null : () => _open('color')),
                    ToolItem(Icons.copy, 'نسخ',
                        s == null ? null : () => _duplicate(s)),
                    ToolItem(
                        s?.flag('locked') == true
                            ? Icons.lock
                            : Icons.lock_open,
                        'قفل',
                        s == null
                            ? null
                            : () => _change(() =>
                                s.data['locked'] = !s.flag('locked'))),
                    ToolItem(
                        Icons.change_circle,
                        'تغيير الشكل',
                        s?.type != 'shape' && s?.type != 'frame'
                            ? null
                            : () => _reshape(s!)),
                    ToolItem(Icons.photo_filter, 'تعديل الصورة',
                        s?.type != 'image' ? null : () => _editImage(s!)),
                    ToolItem(
                        Icons.crop,
                        'قص الصورة',
                        s?.type != 'image'
                            ? null
                            : () => _editImage(s!, tab: 'crop')),
                    ToolItem(Icons.auto_fix_high, 'تفريغ الخلفية',
                        s?.type != 'image' ? null : () => _cutout(s!)),
                  ],
                }),
              ),
            ],
          ),
        ),
      )
      ),
    );
  }
}
