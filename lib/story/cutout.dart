import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../photo_ops.dart';
import '../photo_render.dart';
import '../project_storage.dart';
import '../shapes.dart';
import '../smart_cutout.dart';
import '../press/cut_editor.dart';

// إزالة خلفية الصورة بطريقتين: بلون الخلفية (بدون إنترنت) أو بالذكاء الاصطناعي

// يمسح اللون المتصل بأطراف الصورة. ألوان الأطراف الأربعة والمنتصفات هي الخلفية
Pixels removeEdgeColor((Pixels, double) job) {
  final (source, tolerance) = job;
  final p = source.copy();
  final w = p.w, h = p.h, d = p.data;
  final seeds = <List<int>>[];
  for (final (x, y) in [
    (0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1), //
    (w ~/ 2, 0), (0, h ~/ 2), (w - 1, h ~/ 2), (w ~/ 2, h - 1),
  ]) {
    final i = (y * w + x) * 4;
    if (d[i + 3] > 32) seeds.add([d[i], d[i + 1], d[i + 2]]);
  }
  final limit = tolerance * tolerance * 3;
  bool background(int i) {
    if (d[i * 4 + 3] <= 32) return true;
    for (final s in seeds) {
      final r = d[i * 4] - s[0],
          g = d[i * 4 + 1] - s[1],
          b = d[i * 4 + 2] - s[2];
      if (r * r + g * g + b * b <= limit) return true;
    }
    return false;
  }

  final seen = Uint8List(w * h);
  final stack = <int>[];
  void visit(int i) {
    if (seen[i] == 1) return;
    seen[i] = 1;
    if (background(i)) stack.add(i);
  }

  for (var x = 0; x < w; x++) {
    visit(x);
    visit((h - 1) * w + x);
  }
  for (var y = 0; y < h; y++) {
    visit(y * w);
    visit(y * w + w - 1);
  }
  while (stack.isNotEmpty) {
    final i = stack.removeLast();
    d[i * 4 + 3] = 0;
    final x = i % w, y = i ~/ w;
    if (x > 0) visit(i - 1);
    if (x < w - 1) visit(i + 1);
    if (y > 0) visit(i - w);
    if (y < h - 1) visit(i + w);
  }
  return p;
}

// يرجع مسار الصورة الجديدة بخلفية شفافة
Future<String?> showCutout(BuildContext context, String path) =>
    Navigator.push(context,
        MaterialPageRoute<String>(builder: (_) => CutoutScreen(path: path)));

class CutoutScreen extends StatefulWidget {
  const CutoutScreen({super.key, required this.path});
  final String path;

  @override
  State<CutoutScreen> createState() => _CutoutScreenState();
}

class _CutoutScreenState extends State<CutoutScreen> {
  Pixels? _source;
  Uint8List? _result;
  Uint8List? _original;
  double _tolerance = 30;
  bool _busy = true;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final bytes = await File(widget.path).readAsBytes();
      _original = bytes;
      _source = await decodePixels(bytes, maxSide: 1400);
      await _byColor();
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _message = 'تعذرت قراءة الصورة';
        });
      }
    }
  }

  Future<void> _byColor() async {
    final source = _source;
    if (source == null) return;
    setState(() => _busy = true);
    final out = await compute(removeEdgeColor, (source, _tolerance));
    final png = await pngOf(out);
    if (!mounted) return;
    setState(() {
      _result = png;
      _busy = false;
      _message = null;
    });
  }

  Future<void> _smart() async {
    setState(() => _busy = true);
    try {
      final png = await smartCutout(_original!);
      if (!mounted) return;
      setState(() {
        _result = png;
        _busy = false;
        _message = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _message = 'الإزالة الذكية غير متاحة الآن في هذا الهاتف. '
            'استخدم «بلون الخلفية» وحرّك مؤشر الحساسية.';
      });
    }
  }

  // تحديد بالإصبع وممحاة واسترجاع على الصورة الأصلية
  Future<void> _manual() async {
    final result = await Navigator.push<CutResult>(context,
        MaterialPageRoute(builder: (_) => CutEditor(source: widget.path)));
    if (result != null && mounted) Navigator.pop(context, result.path);
  }

  Future<void> _done() async {
    final path = await ProjectStorage.saveFile('images',
        'cut_${DateTime.now().microsecondsSinceEpoch}.png', _result!);
    if (mounted) Navigator.pop(context, path);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFF0E1116),
        appBar: AppBar(
          backgroundColor: const Color(0xFF151A22),
          foregroundColor: Colors.white,
          title: const Text('إزالة خلفية الصورة'),
          actions: [
            TextButton.icon(
              onPressed: _busy || _result == null ? null : _done,
              icon: const Icon(Icons.check),
              label: const Text('اعتماد'),
            ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (_result != null)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: FittedBox(
                          child: CustomPaint(
                            painter: CheckerPainter(),
                            child: Image.memory(_result!,
                                gaplessPlayback: true),
                          ),
                        ),
                      ),
                    if (_busy) const CircularProgressIndicator(),
                  ],
                ),
              ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(_message!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.amber)),
                ),
              Row(children: [
                const SizedBox(width: 12),
                const Text('الحساسية', style: TextStyle(color: Colors.white)),
                Expanded(
                  child: Slider(
                    min: 5,
                    max: 110,
                    value: min(110, _tolerance),
                    onChanged: (v) => setState(() => _tolerance = v),
                    onChangeEnd: (_) => _byColor(),
                  ),
                ),
                Text('${_tolerance.round()}',
                    style: const TextStyle(color: Colors.white)),
                const SizedBox(width: 12),
              ]),
              TextButton.icon(
                key: const ValueKey('cutout-manual'),
                onPressed: _busy ? null : _manual,
                icon: const Icon(Icons.gesture),
                label: const Text('قص يدوي: تحديد وممحاة واسترجاع'),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                child: Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _busy ? null : _byColor,
                      icon: const Icon(Icons.format_color_reset),
                      label: const Text('بلون الخلفية'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy || _original == null ? null : _smart,
                      icon: const Icon(Icons.auto_awesome),
                      label: const Text('ذكية'),
                    ),
                  ),
                ]),
              ),
            ],
          ),
        ),
      );
}
