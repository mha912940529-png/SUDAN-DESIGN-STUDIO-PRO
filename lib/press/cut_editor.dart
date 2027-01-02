import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../contour.dart';
import '../photo_ops.dart';
import '../photo_render.dart';
import '../project_storage.dart';
import '../shapes.dart';
import '../smart_cutout.dart';
import '../story/cutout.dart' show removeEdgeColor;
import 'cut_mask.dart';

// محرر قص العناصر: ذكي أو بلون الخلفية أو بالإصبع، مع ممحاة واسترجاع

class CutResult {
  const CutResult(
      {required this.path,
      required this.mask,
      required this.width,
      required this.height,
      required this.feather,
      required this.shrink});
  final String path, mask;
  final int width, height, feather, shrink;
}

class CutEditor extends StatefulWidget {
  const CutEditor({
    super.key,
    required this.source,
    this.mask,
    this.feather = 1,
    this.shrink = 0,
    this.cutout = smartCutout,
  });
  // الصورة الأصلية، وقناع قص سابق إن وجد
  final String source;
  final String? mask;
  final int feather, shrink;
  final Future<Uint8List> Function(Uint8List) cutout;

  @override
  State<CutEditor> createState() => _CutEditorState();
}

class _CutEditorState extends State<CutEditor> {
  Pixels? _original;
  CutMask? _mask;
  ui.Image? _shown, _faint;
  final _undo = <Uint8List>[], _redo = <Uint8List>[];
  final _stroke = <Offset>[];
  String _tool = 'erase';
  double _brush = 28, _tolerance = 32;
  late int _feather = widget.feather, _shrink = widget.shrink;
  double _zoom = 1, _startZoom = 1;
  Offset _pan = Offset.zero;
  Size _view = Size.zero;
  bool _busy = true, _dirty = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _shown?.dispose();
    _faint?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final original = await decodePixels(
          await File(widget.source).readAsBytes(),
          maxSide: 1600);
      var mask = CutMask.full(original.w, original.h);
      final old = widget.mask;
      if (old != null && File(old).existsSync()) {
        mask = CutMask.fromGray(
            await decodePixels(await File(old).readAsBytes(), maxSide: 1600),
            original.w,
            original.h);
      }
      final faint = await toImage(original);
      if (!mounted) return;
      _original = original;
      _mask = mask;
      _faint = faint;
      await _refresh();
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        _message('تعذرت قراءة الصورة');
      }
    }
  }

  void _message(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  CutMask get _finished => _mask!.shrunk(_shrink).softened(_feather);

  Future<void> _refresh() async {
    final image = await toImage(_finished.apply(_original!));
    if (!mounted) return;
    setState(() {
      _shown?.dispose();
      _shown = image;
      _busy = false;
    });
  }

  void _remember() {
    _undo.add(Uint8List.fromList(_mask!.a));
    if (_undo.length > 20) _undo.removeAt(0);
    _redo.clear();
    _dirty = true;
  }

  Future<void> _travel(List<Uint8List> from, List<Uint8List> to) async {
    if (from.isEmpty || _busy) return;
    to.add(Uint8List.fromList(_mask!.a));
    _mask!.a.setAll(0, from.removeLast());
    await _refresh();
  }

  // عمليات تغير القناع كله
  Future<void> _run(Future<CutMask?> Function() make) async {
    if (_busy || _original == null) return;
    setState(() => _busy = true);
    try {
      final mask = await make();
      if (mask != null) {
        _remember();
        _mask!.a.setAll(0, mask.a);
      }
      await _refresh();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      _message('القص الذكي غير متاح الآن على هذا الهاتف. '
          'استخدم «بلون الخلفية» أو «حدد بإصبعك».');
    }
  }

  Future<void> _smart() => _run(() async {
        final png =
            await widget.cutout(await File(widget.source).readAsBytes());
        return CutMask.fromAlpha(await decodePixels(png, maxSide: 1600),
            _original!.w, _original!.h);
      });

  Future<void> _byColor() => _run(() async {
        final out =
            await compute(removeEdgeColor, (_original!, _tolerance));
        return CutMask.fromAlpha(out, out.w, out.h);
      });

  void _reset() {
    if (_busy || _original == null) return;
    _remember();
    _mask!.a.fillRange(0, _mask!.a.length, 255);
    _refresh();
  }

  // من إحداثيات الشاشة إلى نقاط الصورة
  double get _scale =>
      min(_view.width / _original!.w, _view.height / _original!.h) * _zoom;
  Offset get _origin =>
      _view.center(Offset.zero) +
      _pan -
      Offset(_original!.w.toDouble(), _original!.h.toDouble()) * (_scale / 2);
  Offset _toImage(Offset p) => (p - _origin) / _scale;

  void _finishStroke() {
    if (_stroke.isEmpty || _busy) return;
    final points = List<Offset>.of(_stroke);
    _stroke.clear();
    switch (_tool) {
      case 'erase' || 'restore':
        _remember();
        _mask!.stroke(points, _brush / _scale,
            restore: _tool == 'restore');
        _refresh();
      case 'lasso':
        if (points.length < 8) return setState(() {});
        _remember();
        _mask!.lasso(points);
        _refresh();
      case 'wand':
        final p = points.first;
        if (p.dx < 0 ||
            p.dy < 0 ||
            p.dx >= _original!.w ||
            p.dy >= _original!.h) {
          return;
        }
        _run(() async {
          final out = await compute(eraseAt, (
            _mask!.apply(_original!),
            p.dx / _original!.w,
            p.dy / _original!.h,
            _tolerance
          ));
          return CutMask.fromAlpha(out, out.w, out.h);
        });
    }
  }

  Future<CutResult?> _write() async {
    final done = _finished;
    final trimmed = trimPixels(done.apply(_original!));
    if (trimmed == null) {
      _message('لم يبق شيء من الصورة. استرجع جزءاً منها أولاً');
      return null;
    }
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final path = await ProjectStorage.saveFile(
        'images', 'cut_$stamp.png', await pngOf(trimmed));
    final mask = await ProjectStorage.saveFile(
        'images', 'mask_$stamp.png', await pngOf(_mask!.toGray()));
    // حتى يلتف النص حول العنصر فوراً
    await loadContour(path);
    return CutResult(
        path: path,
        mask: mask,
        width: trimmed.w,
        height: trimmed.h,
        feather: _feather,
        shrink: _shrink);
  }

  Future<void> _done() async {
    if (_busy || _original == null) return;
    setState(() => _busy = true);
    final result = await _write();
    if (!mounted) return;
    if (result == null) return setState(() => _busy = false);
    Navigator.pop(context, result);
  }

  // القصاصة بخلفية شفافة ملفاً في الهاتف
  Future<void> _savePng() async {
    if (_busy || _original == null) return;
    final trimmed = trimPixels(_finished.apply(_original!));
    if (trimmed == null) return _message('لم يبق شيء من الصورة');
    setState(() => _busy = true);
    try {
      final path = await FilePicker.platform.saveFile(
          fileName: 'cut_${DateTime.now().millisecondsSinceEpoch}.png',
          bytes: await pngOf(trimmed));
      if (path != null && mounted) _message('حُفظت القصاصة PNG');
    } catch (e) {
      if (mounted) _message('تعذر الحفظ: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Widget _canvas() => LayoutBuilder(builder: (context, box) {
        _view = box.biggest;
        if (_original == null || _shown == null) {
          return const Center(child: CircularProgressIndicator());
        }
        return GestureDetector(
          key: const ValueKey('cut-canvas'),
          behavior: HitTestBehavior.opaque,
          // إصبع يرسم، وإصبعان يكبران ويحركان
          onScaleStart: (d) {
            _stroke.clear();
            _startZoom = _zoom;
            if (d.pointerCount == 1 && !_busy) {
              _stroke.add(_toImage(d.localFocalPoint));
            }
          },
          onScaleUpdate: (d) => setState(() {
            if (d.pointerCount > 1) {
              _stroke.clear();
              _zoom = (_startZoom * d.scale).clamp(1.0, 8.0);
              _pan += d.focalPointDelta;
            } else if (_stroke.isNotEmpty) {
              _stroke.add(_toImage(d.localFocalPoint));
            }
          }),
          onScaleEnd: (d) {
            if (d.pointerCount >= 2) return _stroke.clear();
            _finishStroke();
          },
          onTapUp: (t) {
            if (_busy) return;
            _stroke
              ..clear()
              ..add(_toImage(t.localPosition));
            _finishStroke();
          },
          child: ClipRect(
            child: CustomPaint(
              size: Size.infinite,
              painter: _CutPainter(
                  shown: _shown!,
                  faint: _tool == 'restore' ? _faint : null,
                  origin: _origin,
                  scale: _scale,
                  stroke: _stroke,
                  tool: _tool,
                  brush: _brush),
            ),
          ),
        );
      });

  Widget _chip(String key, IconData icon, String label, VoidCallback onTap,
          {bool on = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: ActionChip(
          key: ValueKey('cut-$key'),
          avatar: Icon(icon, size: 16),
          label: Text(label, style: const TextStyle(fontSize: 12)),
          visualDensity: VisualDensity.compact,
          backgroundColor:
              on ? Theme.of(context).colorScheme.primaryContainer : null,
          onPressed: onTap,
        ),
      );

  Widget _slider(String key, String label, double value, double min,
          double max, ValueChanged<double> onChanged,
          [VoidCallback? onEnd]) =>
      SizedBox(
        height: 34,
        child: Row(children: [
          const SizedBox(width: 12),
          SizedBox(
              width: 84,
              child: Text(label, style: const TextStyle(fontSize: 12))),
          Expanded(
            child: Slider(
              key: ValueKey('cut-$key'),
              value: value.clamp(min, max),
              min: min,
              max: max,
              onChanged: onChanged,
              onChangeEnd: onEnd == null ? null : (_) => onEnd(),
            ),
          ),
        ]),
      );

  void _edge() {
    _dirty = true;
    setState(() => _busy = true);
    _refresh();
  }

  Future<void> _leave() async {
    if (!_dirty) return Navigator.pop(context);
    final leave = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
              title: const Text('تجاهل تعديلات القص؟'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('متابعة القص')),
                TextButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('تجاهل')),
              ],
            ));
    if (leave == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    const tools = {
      'erase': (Icons.auto_fix_normal, 'ممحاة'),
      'restore': (Icons.brush, 'استرجاع'),
      'lasso': (Icons.gesture, 'حدد بإصبعك'),
      'wand': (Icons.auto_fix_high, 'عصا اللون'),
    };
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            key: const ValueKey('cut-back'),
            icon: const Icon(Icons.arrow_back),
            onPressed: _leave),
        title: const Text('قص العنصر', style: TextStyle(fontSize: 15)),
        actions: [
          IconButton(
              key: const ValueKey('cut-undo'),
              icon: const Icon(Icons.undo),
              onPressed: () => _travel(_undo, _redo)),
          IconButton(
              key: const ValueKey('cut-redo'),
              icon: const Icon(Icons.redo),
              onPressed: () => _travel(_redo, _undo)),
          IconButton(
              key: const ValueKey('cut-png'),
              tooltip: 'حفظ PNG شفاف',
              icon: const Icon(Icons.download),
              onPressed: _savePng),
          TextButton(
              key: const ValueKey('cut-done'),
              onPressed: _done,
              child: const Text('تم')),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: Stack(children: [
              Positioned.fill(child: _canvas()),
              if (_busy && _original != null)
                const Center(child: CircularProgressIndicator()),
            ]),
          ),
          Wrap(alignment: WrapAlignment.center, children: [
            _chip('smart', Icons.auto_awesome, 'قص ذكي', _smart),
            _chip('color', Icons.format_color_reset, 'بلون الخلفية',
                _byColor),
            for (final t in tools.entries)
              _chip(t.key, t.value.$1, t.value.$2,
                  () => setState(() => _tool = t.key),
                  on: _tool == t.key),
            _chip('reset', Icons.restart_alt, 'الصورة كاملة', _reset),
          ]),
          if (_tool == 'erase' || _tool == 'restore')
            _slider('brush', 'حجم الفرشاة', _brush, 6, 80,
                (v) => setState(() => _brush = v))
          else
            _slider('tolerance', 'حساسية اللون', _tolerance, 5, 110,
                (v) => setState(() => _tolerance = v)),
          _slider('feather', 'تنعيم الحواف', _feather.toDouble(), 0, 12,
              (v) => setState(() => _feather = v.round()), _edge),
          _slider('shrink', 'تقليص الحواف', _shrink.toDouble(), 0, 8,
              (v) => setState(() => _shrink = v.round()), _edge),
        ]),
      ),
    );
  }
}

class _CutPainter extends CustomPainter {
  const _CutPainter(
      {required this.shown,
      required this.faint,
      required this.origin,
      required this.scale,
      required this.stroke,
      required this.tool,
      required this.brush});
  final ui.Image shown;
  final ui.Image? faint;
  final Offset origin;
  final double scale, brush;
  final List<Offset> stroke;
  final String tool;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = origin &
        Size(shown.width * scale, shown.height * scale);
    canvas.save();
    canvas.translate(rect.left, rect.top);
    CheckerPainter().paint(canvas, rect.size);
    canvas.restore();
    final paint = Paint()..filterQuality = FilterQuality.medium;
    final src = Rect.fromLTWH(
        0, 0, shown.width.toDouble(), shown.height.toDouble());
    // عند الاسترجاع يظهر الممسوح باهتاً
    if (faint != null) {
      canvas.drawImageRect(faint!, src, rect,
          Paint()..color = const Color(0x55000000));
    }
    canvas.drawImageRect(shown, src, rect, paint);
    if (stroke.isEmpty || tool == 'wand') return;
    final path = Path();
    for (final (i, p) in stroke.indexed) {
      final s = origin + p * scale;
      i == 0 ? path.moveTo(s.dx, s.dy) : path.lineTo(s.dx, s.dy);
    }
    canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = tool == 'lasso' ? 2.5 : brush * 2
          ..color = switch (tool) {
            'restore' => const Color(0x6632CD32),
            'lasso' => const Color(0xFFFF9500),
            _ => const Color(0x66FF3B30),
          });
  }

  @override
  bool shouldRepaint(_CutPainter old) => true;
}
