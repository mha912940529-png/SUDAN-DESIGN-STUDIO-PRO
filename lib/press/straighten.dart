import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../project_storage.dart';
import 'perspective.dart';

// تصحيح ميل الصورة: يحدد المستخدم زواياها الأربع فتصبح مستطيلة

Future<({Uint8List rgba, int width, int height})> _run(
        (Uint8List, int, int, List<Offset>) job) async =>
    rectify(job.$1, job.$2, job.$3, job.$4);

class StraightenScreen extends StatefulWidget {
  const StraightenScreen(this.path, {super.key});
  final String path;

  @override
  State<StraightenScreen> createState() => _StraightenScreenState();
}

class _StraightenScreenState extends State<StraightenScreen> {
  static const _start = [
    Offset(0.08, 0.08),
    Offset(0.92, 0.08),
    Offset(0.92, 0.92),
    Offset(0.08, 0.92),
  ];
  final _corners = List<Offset>.of(_start);
  ui.Image? _image;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final codec = await ui.instantiateImageCodec(
          await File(widget.path).readAsBytes());
      final frame = await codec.getNextFrame();
      if (mounted) setState(() => _image = frame.image);
    } catch (e) {
      if (mounted) setState(() => _error = 'تعذر فتح الصورة');
    }
  }

  Future<void> _apply() async {
    final image = _image!;
    setState(() => _busy = true);
    try {
      final data = await image.toByteData(
          format: ui.ImageByteFormat.rawStraightRgba);
      final flat = await compute(_run, (
        data!.buffer.asUint8List(),
        image.width,
        image.height,
        List<Offset>.of(_corners)
      ));
      final buffer = await ui.ImmutableBuffer.fromUint8List(flat.rgba);
      final descriptor = ui.ImageDescriptor.raw(buffer,
          width: flat.width,
          height: flat.height,
          pixelFormat: ui.PixelFormat.rgba8888);
      final codec = await descriptor.instantiateCodec();
      final out = (await codec.getNextFrame()).image;
      final png = await out.toByteData(format: ui.ImageByteFormat.png);
      final path = await ProjectStorage.saveFile(
          'images',
          'straight_${DateTime.now().microsecondsSinceEpoch}.png',
          png!.buffer.asUint8List());
      if (mounted) {
        Navigator.pop(context, (path: path, w: flat.width, h: flat.height));
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'فشل التصحيح: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    return Scaffold(
      appBar: AppBar(title: const Text('تصحيح ميل الصورة'), actions: [
        IconButton(
            tooltip: 'إعادة',
            onPressed: () => setState(() => _corners.setAll(0, _start)),
            icon: const Icon(Icons.restart_alt)),
        TextButton(
            key: const ValueKey('straighten-apply'),
            onPressed: image == null || _busy ? null : _apply,
            child: const Text('تطبيق')),
      ]),
      body: Center(
        child: _error != null
            ? Text(_error!)
            : image == null || _busy
                ? const CircularProgressIndicator()
                : Padding(
                    padding: const EdgeInsets.all(24),
                    child: AspectRatio(
                      aspectRatio: image.width / image.height,
                      child: LayoutBuilder(builder: (context, box) {
                        final w = box.maxWidth, h = box.maxHeight;
                        return Stack(clipBehavior: Clip.none, children: [
                          Positioned.fill(
                              child:
                                  RawImage(image: image, fit: BoxFit.fill)),
                          Positioned.fill(
                              child: CustomPaint(
                                  painter: _Lines(List.of(_corners)))),
                          for (var i = 0; i < 4; i++)
                            Positioned(
                              left: _corners[i].dx * w - 22,
                              top: _corners[i].dy * h - 22,
                              child: GestureDetector(
                                key: ValueKey('corner-$i'),
                                behavior: HitTestBehavior.opaque,
                                onPanUpdate: (d) => setState(() {
                                  final c = _corners[i] +
                                      Offset(d.delta.dx / w, d.delta.dy / h);
                                  _corners[i] = Offset(c.dx.clamp(0.0, 1.0),
                                      c.dy.clamp(0.0, 1.0));
                                }),
                                child: Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: const Color(0x332D7FF9),
                                      border: Border.all(
                                          color: Colors.white, width: 3)),
                                ),
                              ),
                            ),
                        ]);
                      }),
                    ),
                  ),
      ),
    );
  }
}

class _Lines extends CustomPainter {
  _Lines(this.corners);
  final List<Offset> corners;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
      Path()
        ..addPolygon([
          for (final c in corners) Offset(c.dx * size.width, c.dy * size.height)
        ], true),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF2D7FF9));

  @override
  bool shouldRepaint(_Lines old) => old.corners.toString() != corners.toString();
}
