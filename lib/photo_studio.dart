import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;

import 'contour.dart';
import 'project_storage.dart';
import 'shapes.dart';
import 'tool_bar.dart';

typedef Job = ({Uint8List bytes, String op, List<double> args});
typedef Result = ({Uint8List bytes, int w, int h});

Result processImage(Job job) {
  var im = img.decodeImage(job.bytes)!;
  im = img
      .bakeOrientation(im)
      .convert(format: img.Format.uint8, numChannels: 4);
  final a = job.args;
  switch (job.op) {
    case 'crop':
      final x = (a[0] * im.width).round().clamp(0, im.width - 1).toInt();
      final y = (a[1] * im.height).round().clamp(0, im.height - 1).toInt();
      im = img.copyCrop(im,
          x: x,
          y: y,
          width: max(1, min(im.width - x, (a[2] * im.width).round())),
          height: max(1, min(im.height - y, (a[3] * im.height).round())));
    case 'gray':
      im = img.grayscale(im);
    case 'warm':
    case 'cool':
      final k = job.op == 'warm' ? 1.12 : 0.88;
      for (final p in im) {
        p.r = (p.r * k).clamp(0, 255);
        p.b = (p.b * (2 - k)).clamp(0, 255);
      }
    case 'adjust':
      im = img.adjustColor(im,
          brightness: a[0], contrast: a[1], saturation: a[2]);
    case 'rotate':
      im = img.copyRotate(im, angle: 90);
    case 'flip':
      im = img.flipHorizontal(im);
    case 'erase':
      _erase(im, a[0], a[1], a[2]);
  }
  return (bytes: img.encodePng(im), w: im.width, h: im.height);
}

// يمسح المنطقة المتصلة المشابهة للون النقطة الملموسة
void _erase(img.Image im, double nx, double ny, double tolerance) {
  final w = im.width;
  final h = im.height;
  final sx = (nx * w).floor().clamp(0, w - 1).toInt();
  final sy = (ny * h).floor().clamp(0, h - 1).toInt();
  final start = im.getPixel(sx, sy);
  final r = start.r, g = start.g, b = start.b;
  final limit = tolerance * tolerance * 3;
  final seen = Uint8List(w * h);
  final stack = <int>[sy * w + sx];
  seen[sy * w + sx] = 1;

  while (stack.isNotEmpty) {
    final i = stack.removeLast();
    final x = i % w;
    final y = i ~/ w;
    final p = im.getPixel(x, y);
    final dr = p.r - r, dg = p.g - g, db = p.b - b;
    if (dr * dr + dg * dg + db * db > limit) continue;
    p.a = 0;
    for (final n in [
      if (x > 0) i - 1,
      if (x < w - 1) i + 1,
      if (y > 0) i - w,
      if (y < h - 1) i + w,
    ]) {
      if (seen[n] == 0) {
        seen[n] = 1;
        stack.add(n);
      }
    }
  }
}

// يقص المنطقة المحددة على شكل هندسي، وما خارج الشكل يصبح شفافاً
Future<Result> cutToShape(Uint8List bytes, Rect crop, String shape) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final source = (await codec.getNextFrame()).image;
  final src = Rect.fromLTWH(crop.left * source.width, crop.top * source.height,
      crop.width * source.width, crop.height * source.height);
  final w = max(1, src.width.round());
  final h = max(1, src.height.round());
  final size = Size(w.toDouble(), h.toDouble());
  final recorder = ui.PictureRecorder();
  Canvas(recorder)
    ..clipPath(shapePath(shape, size, size.shortestSide * 0.04))
    ..drawImageRect(source, src, Offset.zero & size,
        Paint()..filterQuality = FilterQuality.high);
  final picture = recorder.endRecording();
  final image = await picture.toImage(w, h);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  image.dispose();
  source.dispose();
  codec.dispose();
  return (bytes: data!.buffer.asUint8List(), w: w, h: h);
}

const _quickShapes = <String, String>{
  'circle': 'دائرة',
  'rounded': 'مربع دائري',
  'triangle': 'مثلث',
  'star': 'نجمة',
  'heart': 'قلب',
  'hexagon': 'سداسي',
  'diamond': 'معين',
  'cloud': 'سحابة',
};

class PhotoStudio extends StatefulWidget {
  const PhotoStudio({super.key, required this.path, required this.original});
  final String path;
  final String original;

  @override
  State<PhotoStudio> createState() => _PhotoStudioState();
}

class _PhotoStudioState extends State<PhotoStudio> {
  Result? _image;
  final _history = <Result>[];
  bool _busy = true;
  String _mode = 'crop';
  String _shape = 'circle';
  double? _ratio;
  Rect _crop = const Rect.fromLTWH(0, 0, 1, 1);
  int _corner = -1;
  double _tolerance = 30;
  double _brightness = 1, _contrast = 1, _saturation = 1;

  @override
  void initState() {
    super.initState();
    _load(widget.path);
  }

  Future<void> _load(String path) async {
    try {
      final bytes = await File(path).readAsBytes();
      await _run('load', source: bytes);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('تعذر فتح الصورة: $e')));
      }
    }
  }

  Future<void> _run(String op,
      {List<double> args = const [], Uint8List? source}) async {
    final bytes = source ?? _image?.bytes;
    if (bytes == null) return;
    setState(() => _busy = true);
    try {
      final result =
          await compute(processImage, (bytes: bytes, op: op, args: args));
      if (!mounted) return;
      if (_image != null) {
        _history.add(_image!);
        if (_history.length > 8) _history.removeAt(0);
      }
      _image = result;
      _crop = const Rect.fromLTWH(0, 0, 1, 1);
      _ratio = null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _setRatio(double? ratio) {
    setState(() {
      _ratio = ratio;
      if (ratio == null) {
        _crop = const Rect.fromLTWH(0, 0, 1, 1);
        return;
      }
      final k = ratio * _image!.h / _image!.w; // العرض ÷ الارتفاع بعد التطبيع
      final w = min(1.0, k);
      final h = w / k;
      _crop = Rect.fromLTWH((1 - w) / 2, (1 - h) / 2, w, h);
    });
  }

  void _dragStart(Offset p, Size size) {
    final corners = [
      _crop.topLeft,
      _crop.topRight,
      _crop.bottomLeft,
      _crop.bottomRight,
    ];
    _corner = -1;
    for (var i = 0; i < 4; i++) {
      final c = Offset(corners[i].dx * size.width, corners[i].dy * size.height);
      if ((c - p).distance < 40) _corner = i;
    }
  }

  void _dragUpdate(DragUpdateDetails d, Size size) {
    final dx = d.delta.dx / size.width;
    final dy = d.delta.dy / size.height;
    setState(() {
      if (_corner < 0) {
        final left = (_crop.left + dx).clamp(0.0, 1 - _crop.width).toDouble();
        final top = (_crop.top + dy).clamp(0.0, 1 - _crop.height).toDouble();
        _crop = Rect.fromLTWH(left, top, _crop.width, _crop.height);
        return;
      }
      final isLeft = _corner == 0 || _corner == 2;
      final isTop = _corner < 2;
      final ax = isLeft ? _crop.right : _crop.left;
      final ay = isTop ? _crop.bottom : _crop.top;
      final maxW = isLeft ? ax : 1 - ax;
      final maxH = isTop ? ay : 1 - ay;
      var w = (_crop.width + (isLeft ? -dx : dx))
          .clamp(min(0.1, maxW), maxW)
          .toDouble();
      var h = (_crop.height + (isTop ? -dy : dy))
          .clamp(min(0.1, maxH), maxH)
          .toDouble();
      if (_ratio != null) {
        final k = _ratio! * _image!.h / _image!.w;
        h = w / k;
        if (h > maxH) {
          h = maxH;
          w = h * k;
        }
      }
      _crop = Rect.fromLTWH(isLeft ? ax - w : ax, isTop ? ay - h : ay, w, h);
    });
  }

  // يضيف خطوة للتاريخ ثم ينفذ عملاً على الصورة
  Future<void> _apply(Future<Result?> Function(Uint8List bytes) job) async {
    final current = _image;
    if (current == null) return;
    setState(() => _busy = true);
    try {
      final result = await job(current.bytes);
      if (result == null) throw Exception('تعذرت المعالجة');
      if (!mounted) return;
      _history.add(current);
      if (_history.length > 8) _history.removeAt(0);
      _image = result;
      _crop = const Rect.fromLTWH(0, 0, 1, 1);
      _ratio = null;
    } catch (e) {
      if (mounted) _say('فشلت العملية: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _say(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> _removeWhite() => _apply((bytes) async {
        final png = await compute(removeWhiteBackground, bytes);
        if (png == null) return null;
        final out = img.decodePng(png)!;
        return (bytes: png, w: out.width, h: out.height);
      });

  Future<void> _savePng() async {
    final path = await FilePicker.platform.saveFile(
        fileName: 'image_${DateTime.now().millisecondsSinceEpoch}.png',
        bytes: _image!.bytes);
    if (path != null && mounted) _say('تم حفظ PNG');
  }

  Future<void> _moreShapes() async {
    final shape = await pickShape(context);
    if (shape == null || !mounted) return;
    if (isLineShape(shape)) {
      _say('اختر شكلاً مغلقاً، الخطوط لا تصلح للقص');
      return;
    }
    setState(() => _shape = shape);
  }

  Future<void> _done() async {
    final path = await ProjectStorage.saveFile(
      'images',
      '${DateTime.now().microsecondsSinceEpoch}.png',
      _image!.bytes,
    );
    if (mounted) Navigator.pop(context, (path: path, w: _image!.w, h: _image!.h));
  }

  Widget _preview() {
    final image = _image!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: AspectRatio(
          aspectRatio: image.w / image.h,
          child: LayoutBuilder(
            builder: (context, box) {
              final size = box.biggest;
              final crop = _mode == 'crop' || _mode == 'shape';
              return GestureDetector(
                onPanStart:
                    crop ? (d) => _dragStart(d.localPosition, size) : null,
                onPanUpdate: crop ? (d) => _dragUpdate(d, size) : null,
                onTapUp: _mode == 'erase' && !_busy
                    ? (d) => _run('erase', args: [
                          d.localPosition.dx / size.width,
                          d.localPosition.dy / size.height,
                          _tolerance,
                        ])
                    : null,
                child: CustomPaint(
                  // المربعات تُظهر الأجزاء الشفافة
                  painter: CheckerPainter(),
                  foregroundPainter: crop
                      ? CropPainter(_crop, _mode == 'shape' ? _shape : null)
                      : null,
                  child: Image.memory(image.bytes,
                      fit: BoxFit.fill, gaplessPlayback: true),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _slider(String label, double value, double min, double max,
      ValueChanged<double> onChanged) {
    return Row(
      children: [
        SizedBox(width: 70, child: Text(label)),
        Expanded(
          child: Slider(
              value: value, min: min, max: max, onChanged: onChanged),
        ),
      ],
    );
  }

  Widget _panel() {
    switch (_mode) {
      case 'crop':
        const ratios = <String, double?>{
          'حر': null,
          '1:1': 1,
          '4:5': 4 / 5,
          '3:4': 3 / 4,
          '16:9': 16 / 9,
        };
        return Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final e in ratios.entries)
              ChoiceChip(
                label: Text(e.key),
                selected: _ratio == e.value,
                onSelected: (_) => _setRatio(e.value),
              ),
            FilledButton(
              onPressed: _busy
                  ? null
                  : () => _run('crop', args: [
                        _crop.left,
                        _crop.top,
                        _crop.width,
                        _crop.height,
                      ]),
              child: const Text('قص'),
            ),
          ],
        );
      case 'shape':
        return Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final e in _quickShapes.entries)
              ChoiceChip(
                label: Text(e.value),
                selected: _shape == e.key,
                onSelected: (_) => setState(() => _shape = e.key),
              ),
            OutlinedButton(
              onPressed: _moreShapes,
              child: const Text('كل الأشكال'),
            ),
            FilledButton(
              onPressed: _busy
                  ? null
                  : () => _apply((bytes) => cutToShape(bytes, _crop, _shape)),
              child: const Text('قص بالشكل'),
            ),
          ],
        );
      case 'filters':
        const filters = {
          'gray': 'أبيض وأسود',
          'warm': 'دافئ',
          'cool': 'بارد',
          'rotate': 'تدوير',
          'flip': 'قلب',
        };
        return Wrap(
          spacing: 8,
          alignment: WrapAlignment.center,
          children: [
            for (final e in filters.entries)
              OutlinedButton(
                onPressed: _busy ? null : () => _run(e.key),
                child: Text(e.value),
              ),
          ],
        );
      case 'adjust':
        return Column(
          children: [
            _slider('السطوع', _brightness, 0.5, 1.5,
                (v) => setState(() => _brightness = v)),
            _slider('التباين', _contrast, 0.5, 1.5,
                (v) => setState(() => _contrast = v)),
            _slider('التشبع', _saturation, 0, 2,
                (v) => setState(() => _saturation = v)),
            FilledButton(
              onPressed: _busy
                  ? null
                  : () async {
                      await _run('adjust',
                          args: [_brightness, _contrast, _saturation]);
                      if (mounted) {
                        setState(() => _brightness = _contrast = _saturation = 1);
                      }
                    },
              child: const Text('تطبيق'),
            ),
          ],
        );
      default:
        return Column(
          children: [
            const Text('المس الخلفية لمسحها'),
            _slider('الحساسية', _tolerance, 5, 100,
                (v) => setState(() => _tolerance = v)),
            FilledButton(
              onPressed: _busy ? null : _removeWhite,
              child: const Text('إزالة الخلفية البيضاء تلقائياً'),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    const modes = {
      'crop': 'قص',
      'shape': 'قص بأشكال',
      'filters': 'فلاتر',
      'adjust': 'ألوان',
      'erase': 'مسح الخلفية',
    };
    final ready = _image != null && !_busy;
    return Scaffold(
      appBar: AppBar(
        title: const Text('تعديل الصورة', style: TextStyle(fontSize: 16)),
        actions: [
          IconButton(
            tooltip: 'تراجع',
            icon: const Icon(Icons.undo),
            onPressed: !ready || _history.isEmpty
                ? null
                : () => setState(() {
                      _image = _history.removeLast();
                      _crop = const Rect.fromLTWH(0, 0, 1, 1);
                      _ratio = null;
                    }),
          ),
          IconButton(
            tooltip: 'الصورة الأصلية',
            icon: const Icon(Icons.restore),
            onPressed: ready ? () => _load(widget.original) : null,
          ),
          IconButton(
            tooltip: 'حفظ PNG في الهاتف',
            icon: const Icon(Icons.download),
            onPressed: ready ? _savePng : null,
          ),
          IconButton(
            tooltip: 'تم',
            icon: const Icon(Icons.check),
            onPressed: ready ? _done : null,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_busy) const LinearProgressIndicator(),
            Expanded(
                child: _image == null ? const SizedBox() : _preview()),
            if (_image != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: _panel(),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: ToolRow([
                for (final e in modes.entries)
                  ToolItem(
                    const {
                      'crop': Icons.crop,
                      'shape': Icons.interests,
                      'filters': Icons.filter_vintage,
                      'adjust': Icons.tune,
                      'erase': Icons.auto_fix_high,
                    }[e.key]!,
                    e.value,
                    () => setState(() => _mode = e.key),
                    active: _mode == e.key,
                  ),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class CropPainter extends CustomPainter {
  CropPainter(this.crop, [this.shape]);
  final Rect crop;
  final String? shape;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTRB(crop.left * size.width, crop.top * size.height,
        crop.right * size.width, crop.bottom * size.height);
    final outline = shape == null
        ? (Path()..addRect(r))
        : shapePath(shape!, r.size, r.size.shortestSide * 0.04).shift(r.topLeft);
    if (shape != null) {
      canvas.drawPath(
          outline,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..color = Colors.yellow);
    }
    canvas.drawPath(
      Path.combine(PathOperation.difference,
          Path()..addRect(Offset.zero & size), outline),
      Paint()..color = Colors.black54,
    );
    canvas.drawRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white,
    );
    for (final c in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
      canvas.drawCircle(c, 9, Paint()..color = Colors.blueAccent);
    }
  }

  @override
  bool shouldRepaint(CropPainter old) =>
      old.crop != crop || old.shape != shape;
}
