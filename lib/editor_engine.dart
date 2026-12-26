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

import 'background_manager.dart';
import 'element_library.dart';
import 'color_studio.dart';
import 'contour.dart';
import 'emoji_keyboard.dart';
import 'font_manager.dart';
import 'newspaper_painters.dart' show FlowPainter;
import 'photo_studio.dart';
import 'project_storage.dart';
import 'shapes.dart';
import 'tool_bar.dart';
import 'tools_data.dart';
import 'settings/theme.dart';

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

  factory Project.fromJson(Map<String, dynamic> j) => Project(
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
      );

  final String id;
  String name;
  final double w;
  final double h;
  final List<Layer> layers;
  DateTime updated;
  int color;
  int gradient;
  String pattern;
  String? image;
  String? thumb;

  Map<String, dynamic> toJson() => {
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
      };
}

class EditorScreen extends StatefulWidget {
  const EditorScreen({super.key, required this.project});
  final Project project;

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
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

  Future<void> _export() async {
    final kind = await _pick({
      'صورة PNG عالية الدقة': 'png',
      'PNG بخلفية شفافة': 'png0',
      'ملف PDF': 'pdf',
    });
    if (kind == null) return;
    try {
      await _save();
      if (kind == 'png0') setState(() => _clear = true);
      final Uint8List png;
      try {
        png = await _capture(3);
      } finally {
        if (mounted) setState(() => _clear = false);
      }
      if (kind != 'pdf') {
        final path = await FilePicker.platform
            .saveFile(fileName: 'design_${p.id}.png', bytes: png);
        if (path != null) _message('تم الحفظ');
      } else {
        final doc = pw.Document();
        final isA4 = p.w == a4.w && p.h == a4.h;
        doc.addPage(pw.Page(
          pageFormat: isA4 ? PdfPageFormat.a4 : PdfPageFormat(p.w, p.h),
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Center(
            child: pw.Image(pw.MemoryImage(png), fit: pw.BoxFit.contain),
          ),
        ));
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

  Future<int?> _pickColor() => pickColorStudio(context);

  Future<void> _color() async {
    final c = await _pickColor();
    if (c != null) _change(() => _selected?.data['color'] = c);
  }

  Future<void> _background() async {
    final kind = await _pick({
      'شفافة (PNG)': 'transparent',
      'لون': 'color',
      'تدرج': 'gradient',
      'نمط': 'pattern',
      'صورة من المعرض': 'gallery',
      'صورة من رابط': 'url',
      'إزالة صورة الخلفية': 'clear',
    });
    try {
      if (kind == 'transparent') {
        _change(() {
          p.color = 0x00000000;
          p.gradient = -1;
          p.pattern = 'none';
          p.image = null;
        });
      } else if (kind == 'color') {
        final c = await _pickColor();
        if (c != null) {
          _change(() {
            p.color = c;
            p.gradient = -1;
          });
        }
      } else if (kind == 'gradient') {
        final g = await _pick({
          for (var i = 0; i < gradients.length; i++) 'تدرج ${i + 1}': i,
        });
        if (g != null) _change(() => p.gradient = g);
      } else if (kind == 'pattern') {
        final v = await _pick({for (final e in patterns.entries) e.value: e.key});
        if (v != null) _change(() => p.pattern = v);
      } else if (kind == 'gallery') {
        final path = await BackgroundManager.fromGallery();
        if (path != null) _change(() => p.image = path);
      } else if (kind == 'url') {
        final url = await _ask('رابط الصورة');
        if (url != null && url.isNotEmpty) {
          final path = await BackgroundManager.fromUrl(url);
          if (mounted) _change(() => p.image = path);
        }
      } else if (kind == 'clear') {
        _change(() => p.image = null);
      }
    } catch (e) {
      _message('$e');
    }
  }

  Future<void> _font() async {
    final current = _selected?.font;
    final f = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => ListView.builder(
        itemCount: FontManager.all.length,
        itemBuilder: (ctx, i) {
          final name = FontManager.all[i];
          return ListTile(
            title: Text(
              'أبجد هوز - $name',
              style: FontManager.style(name, const TextStyle(fontSize: 20)),
            ),
            trailing: name == current
                ? const Icon(Icons.check_circle, color: Colors.green)
                : null,
            onTap: () => Navigator.pop(ctx, name),
          );
        },
      ),
    );
    if (f != null) _change(() => _selected?.data['font'] = f);
  }

  Future<void> _weight() async {
    final w = await _pick({
      'رفيع': 300,
      'وسط': 500,
      'سميك': 700,
      'سميك جداً': 900,
    });
    if (w != null) _change(() => _selected?.data['weight'] = w);
  }

  void _effects() {
    const names = {
      'stroke': 'حدود',
      'shadow': 'ظل',
      'bg': 'خلفية',
      'gradient': 'تدرج',
      'threeD': 'ثلاثي الأبعاد',
      'wrap': 'التفاف النص حول الصور',
    };
    final layer = _selected!;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => ListView(
          shrinkWrap: true,
          children: [
            for (final e in names.entries)
              SwitchListTile(
                title: Text(e.value),
                value: layer.flag(e.key),
                onChanged: (v) {
                  _change(() => layer.data[e.key] = v);
                  setSheet(() {});
                },
              ),
          ],
        ),
      ),
    );
  }

  void _adjust() {
    final layer = _selected!;
    showModalBottomSheet<void>(
      context: context,
      barrierColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          Widget slider(String label, String key, double min, double max) {
            return Row(
              children: [
                SizedBox(width: 70, child: Text(label)),
                Expanded(
                  child: Slider(
                    min: min,
                    max: max,
                    value: layer.number(key).clamp(min, max).toDouble(),
                    onChanged: (v) {
                      _change(() => layer.data[key] = v,
                          tag: '$key${layer.id}');
                      setSheet(() {});
                    },
                  ),
                ),
              ],
            );
          }

          return Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                slider('الحجم', 'scale', 0.2, 5),
                slider('الدوران', 'rotation', -pi, pi),
                slider('الشفافية', 'opacity', 0.05, 1),
                slider('العرض', 'w', 40, p.w),
                if (layer.type != 'text') slider('الارتفاع', 'h', 20, p.h),
                if (layer.type == 'shape' || layer.type == 'frame')
                  slider('السمك', 'thickness', 1, 40),
                if (layer.type == 'shape')
                  SwitchListTile(
                    title: const Text('تعبئة'),
                    value: layer.flag('filled'),
                    onChanged: (v) {
                      _change(() => layer.data['filled'] = v);
                      setSheet(() {});
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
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

  Widget _content(Layer l) {
    final w = l.number('w');
    final h = l.number('h');
    final color = Color(l.color);
    switch (l.type) {
      case 'text':
        return _text(l, w);
      case 'emoji':
        return SizedBox(
          width: w,
          height: h,
          child: FittedBox(child: Text(l.value)),
        );
      case 'image':
        return Image.file(
          File(l.value),
          width: w,
          height: h,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) =>
              SizedBox(width: w, height: h, child: const Icon(Icons.broken_image)),
        );
      case 'frame':
        return CustomPaint(
          size: Size(w, h),
          painter: FramePainter(l.value, color, l.number('thickness')),
        );
      default:
        return CustomPaint(
          size: Size(w, h),
          painter: ShapePainter(
              l.value, color, l.flag('filled'), l.number('thickness')),
        );
    }
  }

  // مواضع الصور بإحداثيات مربع النص
  List<Rect> _wrapAround(Layer text, double width, double height) {
    final scale = text.number('scale');
    final origin = Offset(text.number('x') - width * scale / 2,
        text.number('y') - height * scale / 2);
    final result = <Rect>[];
    for (final l in p.layers) {
      if (l.type != 'image') continue;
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
    Widget line(TextStyle style) {
      final font =
          FontManager.style(l.font, style.copyWith(fontWeight: weight));
      if (l.flag('wrap')) return _wrapped(l, width, font);
      return Text(l.value, textAlign: TextAlign.center, style: font);
    }

    final color = Color(l.color);
    Widget face = line(TextStyle(
      fontSize: 40,
      color: color,
      shadows: l.flag('shadow')
          ? const [
              Shadow(blurRadius: 8, offset: Offset(3, 3), color: Colors.black54)
            ]
          : null,
    ));
    if (l.flag('gradient')) {
      face = ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => LinearGradient(
          colors: [color, const Color(0xFFFF4081)],
        ).createShader(r),
        child: face,
      );
    }
    return Container(
      width: width,
      color: l.flag('bg') ? Colors.black54 : null,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (l.flag('threeD'))
            for (var i = 6; i > 0; i--)
              Transform.translate(
                offset: Offset(i.toDouble(), i.toDouble()),
                child: line(TextStyle(
                    fontSize: 40,
                    color: Color.lerp(color, Colors.black, 0.6))),
              ),
          if (l.flag('stroke'))
            line(TextStyle(
              fontSize: 40,
              foreground: Paint()
                ..style = PaintingStyle.stroke
                ..strokeWidth = 5
                ..color = color.computeLuminance() > 0.5
                    ? Colors.black
                    : Colors.white,
            )),
          face,
        ],
      ),
    );
  }

  Offset _toCanvas(Offset global) {
    final box = _canvasKey.currentContext!.findRenderObject()! as RenderBox;
    return box.globalToLocal(global);
  }

  Widget _layer(Layer l) {
    final selected = _selected?.id == l.id;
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
                final delta = _toCanvas(d.focalPoint) -
                    _toCanvas(d.focalPoint - d.focalPointDelta);
                _change(() {
                  l.data['x'] = l.number('x') + delta.dx;
                  l.data['y'] = l.number('y') + delta.dy;
                  if (d.pointerCount > 1) {
                    l.data['scale'] =
                        (_startScale * d.scale).clamp(0.2, 5.0).toDouble();
                    final r = _startRotation + d.rotation;
                    l.data['rotation'] = atan2(sin(r), cos(r));
                  }
                }, tag: 'drag${l.id}');
              },
              child: Stack(
                children: [
                  Container(
                    foregroundDecoration: selected
                        ? BoxDecoration(
                            border:
                                Border.all(color: Colors.blueAccent, width: 2))
                        : null,
                    child: Opacity(
                      opacity: l.number('opacity'),
                      child: _content(l),
                    ),
                  ),
                  if (selected)
                    Positioned(
                      left: 0,
                      top: 0,
                      child: Transform.scale(
                        scale: 1 / l.number('scale'),
                        alignment: Alignment.topLeft,
                        child: GestureDetector(
                          onTap: () => _delete(l),
                          child: const CircleAvatar(
                            radius: 22,
                            backgroundColor: Colors.red,
                            child: Icon(Icons.close, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _action(IconData icon, String label, VoidCallback? onTap) {
    final color = onTap == null ? Colors.white30 : Colors.white;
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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        try {
          if (_dirty) await _save();
        } catch (e) {
          _message('تعذر الحفظ: $e');
        }
        navigator.pop();
      },
      child: Theme(
        data: appTheme(Brightness.dark).copyWith(
            scaffoldBackgroundColor: const Color(0xFF0E1116),
            appBarTheme:
                const AppBarTheme(backgroundColor: Color(0xFF151A22))),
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
        body: GestureDetector(
          onTap: () => setState(() => _selected = null),
          child: InteractiveViewer(
            minScale: 0.5,
            maxScale: 5,
            boundaryMargin: const EdgeInsets.all(300),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: DesignSurface(child: FittedBox(
                  child: CustomPaint(
                    painter: CheckerPainter(),
                    child: RepaintBoundary(
                      key: _canvasKey,
                      child: SizedBox(
                        width: p.w,
                        height: p.h,
                        child: Stack(
                          children: [
                            if (!_clear)
                              Positioned.fill(
                                child: BackgroundView(
                                color: p.color,
                                gradient: p.gradient,
                                pattern: p.pattern,
                                image: p.image,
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
        bottomNavigationBar: SafeArea(
          child: GroupedToolBar({
            'إضافة': [
              ToolItem(Icons.title, 'نص', _addText),
              ToolItem(Icons.image, 'صورة', _addImage),
              ToolItem(Icons.collections_bookmark, 'عناصر PNG', _addElement),
              ToolItem(Icons.category, 'شكل', _addShape),
              ToolItem(Icons.crop_square, 'برواز', _addFrame),
              ToolItem(Icons.emoji_emotions, 'إيموجي', _addEmoji),
              ToolItem(Icons.wallpaper, 'خلفية', _background),
            ],
            'النص': [
              ToolItem(Icons.font_download, 'خط', isText ? _font : null),
              ToolItem(Icons.format_bold, 'سمك', isText ? _weight : null),
              ToolItem(Icons.auto_awesome, 'تأثير', isText ? _effects : null),
              ToolItem(Icons.palette, 'لون', s == null ? null : _color),
            ],
            'العنصر': [
              ToolItem(Icons.photo_filter, 'تعديل الصورة',
                  s?.type != 'image' ? null : () => _editImage(s!)),
              ToolItem(Icons.crop, 'قص الصورة',
                  s?.type != 'image' ? null : () => _editImage(s!, tab: 'crop')),
              ToolItem(Icons.tune, 'ضبط', s == null ? null : _adjust),
              ToolItem(Icons.color_lens, 'لون العنصر',
                  s == null ? null : _color),
              ToolItem(Icons.flip_to_front, 'للأمام',
                  s == null ? null : () => _move(1)),
              ToolItem(Icons.flip_to_back, 'للخلف',
                  s == null ? null : () => _move(-1)),
            ],
          }),
        ),
      )
      ),
    );
  }
}
