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
import 'font_manager.dart';
import 'photo_studio.dart';
import 'project_storage.dart';
import 'tools_data.dart';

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
      'thickness': 8.0,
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
  double number(String k) => (data[k] as num).toDouble();
  bool flag(String k) => data[k] as bool;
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
  double _startScale = 1;
  double _startRotation = 0;

  Project get p => widget.project;

  void _change(VoidCallback fn) => setState(() {
        fn();
        _dirty = true;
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
    final kind = await _pick({'صورة PNG عالية الدقة': 'png', 'ملف PDF': 'pdf'});
    if (kind == null) return;
    try {
      await _save();
      final png = await _capture(3);
      if (kind == 'png') {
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

  Future<void> _editImage(Layer layer) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute<({String path, int w, int h})>(
        builder: (_) => PhotoStudio(
          path: layer.value,
          original: (layer.data['original'] ?? layer.value) as String,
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
    final e = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => GridView.count(
        crossAxisCount: 7,
        children: [
          for (final e in emojis)
            InkWell(
              onTap: () => Navigator.pop(ctx, e),
              child: Center(child: Text(e, style: const TextStyle(fontSize: 28))),
            ),
        ],
      ),
    );
    if (e != null) _add('emoji', e, w: 120, h: 120);
  }

  Future<void> _addShape() async {
    final s = await _pick({for (final e in shapes.entries) e.value: e.key});
    if (s != null) _add('shape', s);
  }

  Future<void> _addFrame() async {
    final f = await _pick({for (final e in frames.entries) e.value: e.key});
    if (f == null) return;
    final target = _selected;
    _add('frame', f, w: 320, h: 320);
    if (target != null && target.type != 'frame') {
      _change(() {
        for (final k in ['x', 'y', 'rotation', 'scale']) {
          _selected!.data[k] = target.data[k];
        }
        _selected!.data['w'] = target.number('w') + 16;
        if (target.type != 'text') {
          _selected!.data['h'] = target.number('h') + 16;
        }
      });
    }
  }

  Future<int?> _pickColor() {
    return showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final c in palette)
              InkWell(
                onTap: () => Navigator.pop(ctx, c),
                child: CircleAvatar(
                  backgroundColor: Colors.white38,
                  radius: 22,
                  child: CircleAvatar(backgroundColor: Color(c), radius: 20),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _color() async {
    final c = await _pickColor();
    if (c != null) _change(() => _selected?.data['color'] = c);
  }

  Future<void> _background() async {
    final kind = await _pick({
      'لون': 'color',
      'تدرج': 'gradient',
      'نمط': 'pattern',
      'صورة من المعرض': 'gallery',
      'صورة من رابط': 'url',
      'إزالة صورة الخلفية': 'clear',
    });
    try {
      if (kind == 'color') {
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
    final f = await _pick({for (final f in FontManager.all) f: f});
    if (f != null) _change(() => _selected?.data['font'] = f);
  }

  void _effects() {
    const names = {
      'stroke': 'حدود',
      'shadow': 'ظل',
      'bg': 'خلفية',
      'gradient': 'تدرج',
      'threeD': 'ثلاثي الأبعاد',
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
                      _change(() => layer.data[key] = v);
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

  Widget _text(Layer l, double width) {
    Widget line(TextStyle style) => Text(
          l.value,
          textAlign: TextAlign.center,
          style: FontManager.style(l.font, style),
        );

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
                });
              },
              child: Container(
                foregroundDecoration: _selected == l
                    ? BoxDecoration(
                        border: Border.all(color: Colors.blueAccent, width: 2))
                    : null,
                child: Opacity(
                  opacity: l.number('opacity'),
                  child: _content(l),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tool(IconData icon, String label, VoidCallback? onTap) {
    return TextButton(
      onPressed: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon), Text(label)],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
      child: Scaffold(
        appBar: AppBar(
          title: Text(p.name, style: const TextStyle(fontSize: 15)),
          actions: [
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: () async {
                await _save();
                _message('تم حفظ المشروع');
              },
            ),
            IconButton(icon: const Icon(Icons.ios_share), onPressed: _export),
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
                child: FittedBox(
                  child: RepaintBoundary(
                    key: _canvasKey,
                    child: SizedBox(
                      width: p.w,
                      height: p.h,
                      child: Stack(
                        children: [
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
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Container(
            color: const Color(0xFF151A22),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _tool(Icons.title, 'نص', _addText),
                  _tool(Icons.emoji_emotions, 'إيموجي', _addEmoji),
                  _tool(Icons.category, 'شكل', _addShape),
                  _tool(Icons.image, 'صورة', _addImage),
                  _tool(Icons.crop, 'تعديل',
                      s?.type != 'image' ? null : () => _editImage(s!)),
                  _tool(Icons.crop_square, 'برواز', _addFrame),
                  _tool(Icons.wallpaper, 'خلفية', _background),
                  _tool(Icons.font_download, 'خط', isText ? _font : null),
                  _tool(Icons.auto_awesome, 'تأثير', isText ? _effects : null),
                  _tool(Icons.palette, 'لون', s == null ? null : _color),
                  _tool(Icons.tune, 'ضبط', s == null ? null : _adjust),
                  _tool(Icons.flip_to_front, 'للأمام',
                      s == null ? null : () => _move(1)),
                  _tool(Icons.flip_to_back, 'للخلف',
                      s == null ? null : () => _move(-1)),
                  _tool(
                    Icons.delete,
                    'حذف',
                    s == null
                        ? null
                        : () => _change(() {
                              p.layers.remove(s);
                              _selected = null;
                            }),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ShapePainter extends CustomPainter {
  ShapePainter(this.type, this.color, this.filled, this.thickness);
  final String type;
  final Color color;
  final bool filled;
  final double thickness;

  Path _polygon(Size s, List<double> v) {
    final path = Path()..moveTo(v[0] * s.width, v[1] * s.height);
    for (var i = 2; i < v.length; i += 2) {
      path.lineTo(v[i] * s.width, v[i + 1] * s.height);
    }
    return path..close();
  }

  Path _path(Size s) {
    final r = Offset.zero & s;
    switch (type) {
      case 'circle':
        return Path()..addOval(r);
      case 'rounded':
        return Path()
          ..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(28)));
      case 'triangle':
        return _polygon(s, [0.5, 0, 1, 1, 0, 1]);
      case 'diamond':
        return _polygon(s, [0.5, 0, 1, 0.5, 0.5, 1, 0, 0.5]);
      case 'hexagon':
        return _polygon(
            s, [0.25, 0, 0.75, 0, 1, 0.5, 0.75, 1, 0.25, 1, 0, 0.5]);
      case 'arrow':
        return _polygon(
            s, [0, 0.3, 0.6, 0.3, 0.6, 0, 1, 0.5, 0.6, 1, 0.6, 0.7, 0, 0.7]);
      case 'star':
        final v = <double>[];
        for (var i = 0; i < 10; i++) {
          final radius = i.isEven ? 0.5 : 0.22;
          final a = -pi / 2 + i * pi / 5;
          v.addAll([0.5 + radius * cos(a), 0.5 + radius * sin(a)]);
        }
        return _polygon(s, v);
      case 'heart':
        final w = s.width;
        final h = s.height;
        return Path()
          ..moveTo(w / 2, h)
          ..cubicTo(-w * 0.35, h * 0.45, w * 0.15, -h * 0.25, w / 2, h * 0.25)
          ..cubicTo(w * 0.85, -h * 0.25, w * 1.35, h * 0.45, w / 2, h)
          ..close();
      case 'line':
        return Path()
          ..addRect(Rect.fromCenter(
              center: r.center, width: s.width, height: thickness));
      default:
        return Path()..addRect(r);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      _path(size),
      Paint()
        ..color = color
        ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = thickness,
    );
  }

  @override
  bool shouldRepaint(ShapePainter old) => true;
}

class FramePainter extends CustomPainter {
  FramePainter(this.type, this.color, this.thickness);
  final String type;
  final Color color;
  final double thickness;
  Size _size = Size.zero;

  @override
  void paint(Canvas canvas, Size size) {
    _size = size;
    final r = (Offset.zero & size).deflate(thickness / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..color = color;
    if (type == 'gold') {
      paint.shader = const LinearGradient(colors: [
        Color(0xFF8A6E2F),
        Color(0xFFFCF6BA),
        Color(0xFFBF953F),
        Color(0xFFFBF5B7),
        Color(0xFF8A6E2F),
      ]).createShader(r);
    }
    if (type == 'circle') {
      canvas.drawOval(r, paint);
    } else if (type == 'rounded') {
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(32)), paint);
    } else {
      canvas.drawRect(r, paint);
      if (type == 'double' || type == 'gold') {
        paint.strokeWidth = thickness / 3;
        canvas.drawRect(r.deflate(thickness * 1.3), paint);
      }
    }
  }

  // اللمس على الإطار فقط، حتى يمكن تحديد ما بداخله
  @override
  bool? hitTest(Offset position) {
    final edge = thickness * 2 + 12;
    if (type == 'circle') {
      final dx = (position.dx / _size.width - 0.5) * 2;
      final dy = (position.dy / _size.height - 0.5) * 2;
      return sqrt(dx * dx + dy * dy) > 1 - 2 * edge / _size.shortestSide;
    }
    return !(Offset.zero & _size).deflate(edge).contains(position);
  }

  @override
  bool shouldRepaint(FramePainter old) => true;
}
