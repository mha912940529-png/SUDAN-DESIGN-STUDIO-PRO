import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'clippings/painter.dart' show blendShader;
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';

import 'project_storage.dart';
import 'tools_data.dart';
import 'settings/store.dart';

class BackgroundManager {
  static String _name() => '${DateTime.now().microsecondsSinceEpoch}.img';

  static Future<String?> fromGallery() async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, maxWidth: 2000);
    if (x == null) return null;
    return ProjectStorage.saveFile('images', _name(), await x.readAsBytes());
  }

  static Future<String?> fromCamera() async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.camera, maxWidth: 2000);
    if (x == null) return null;
    return ProjectStorage.saveFile('images', _name(), await x.readAsBytes());
  }

  static Future<String> fromUrl(String url) async {
    if (!AppSettings.instance.network) {
      throw Exception('الإنترنت معطل من إعدادات البيانات');
    }
    final res = await http
        .get(Uri.parse(url.trim()))
        .timeout(const Duration(seconds: 30));
    final type = res.headers['content-type'] ?? '';
    if (res.statusCode != 200 || !type.startsWith('image/')) {
      throw Exception('الرابط لا يحتوي على صورة');
    }
    return ProjectStorage.saveFile('images', _name(), res.bodyBytes);
  }
}

class BackgroundView extends StatelessWidget {
  const BackgroundView({
    super.key,
    required this.color,
    required this.gradient,
    required this.pattern,
    this.image,
    this.blur = 0,
    this.dim = 0,
    this.blend,
    this.blendType = 'linear',
    this.blendAngle = 45,
    this.intensity = 1,
  });
  // ألوان متراكبة من اختيار المستخدم، ودرجة اللون
  final List<int>? blend;
  final String blendType;
  final double blendAngle, intensity;

  final int color;
  final int gradient;
  final String pattern;
  final String? image;
  // تمويه صورة الخلفية وتعتيمها حتى يبرز النص
  final double blur, dim;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: Color.lerp(Colors.white, Color(color), intensity),
            gradient: gradient < 0
                ? null
                : LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [for (final c in gradients[gradient]) Color(c)],
                  ),
          ),
        ),
        if (blend != null)
          CustomPaint(
              painter: _BlendPainter(
                  blend!, blendType, blendAngle, intensity)),
        if (image != null)
          ClipRect(
            child: ImageFiltered(
              enabled: blur > 0,
              imageFilter: ui.ImageFilter.blur(
                  sigmaX: blur, sigmaY: blur, tileMode: TileMode.clamp),
              child: Image.file(
                File(image!),
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox(),
              ),
            ),
          ),
        if (image != null && dim > 0)
          ColoredBox(color: Colors.black.withOpacity(dim)),
        if (pattern != 'none') CustomPaint(painter: PatternPainter(pattern)),
      ],
    );
  }
}

class _BlendPainter extends CustomPainter {
  _BlendPainter(this.colors, this.type, this.angle, this.intensity);
  final List<int> colors;
  final String type;
  final double angle, intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
        rect,
        Paint()
          ..shader = blendShader(
              {'colors': colors, 'type': type, 'angle': angle},
              rect,
              intensity));
  }

  @override
  bool shouldRepaint(_BlendPainter old) =>
      '${old.colors}${old.type}${old.angle}${old.intensity}' !=
      '$colors$type$angle$intensity';
}

class PatternPainter extends CustomPainter {
  PatternPainter(this.type);
  final String type;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0x22000000);
    if (type == 'paper') {
      final r = Random(7);
      for (var i = 0; i < 4000; i++) {
        canvas.drawCircle(
          Offset(r.nextDouble() * size.width, r.nextDouble() * size.height),
          r.nextDouble() * 1.2,
          paint,
        );
      }
    } else if (type == 'dots') {
      for (var x = 10.0; x < size.width; x += 24) {
        for (var y = 10.0; y < size.height; y += 24) {
          canvas.drawCircle(Offset(x, y), 3, paint);
        }
      }
    } else if (type == 'stripes') {
      paint.strokeWidth = 8;
      for (var x = -size.height; x < size.width; x += 32) {
        canvas.drawLine(
            Offset(x, size.height), Offset(x + size.height, 0), paint);
      }
    } else if (type == 'rays') {
      paint.color = const Color(0x33FFFFFF);
      final rect = Rect.fromCircle(
        center: size.center(Offset.zero),
        radius: size.longestSide,
      );
      for (var i = 0; i < 24; i += 2) {
        canvas.drawArc(rect, i * pi / 12, pi / 12, true, paint);
      }
    } else if (type == 'grid') {
      paint.strokeWidth = 1.5;
      for (var x = 0.0; x < size.width; x += 30) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      }
      for (var y = 0.0; y < size.height; y += 30) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      }
    } else if (type == 'waves') {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3;
      for (var y = 20.0; y < size.height; y += 34) {
        final path = Path()..moveTo(0, y);
        for (var x = 0.0; x <= size.width; x += 6) {
          path.lineTo(x, y + sin(x / 24) * 8);
        }
        canvas.drawPath(path, paint);
      }
    } else if (type == 'circles') {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4;
      for (var r = 40.0; r < size.longestSide; r += 46) {
        canvas.drawCircle(size.topRight(Offset.zero), r, paint);
      }
    } else if (type == 'confetti') {
      final r = Random(11);
      const tones = [0xAAE91E63, 0xAAFFC107, 0xAA00BCD4, 0xAA7C4DFF];
      for (var i = 0; i < 160; i++) {
        canvas
          ..save()
          ..translate(
              r.nextDouble() * size.width, r.nextDouble() * size.height)
          ..rotate(r.nextDouble() * pi)
          ..drawRect(const Rect.fromLTWH(-6, -2.5, 12, 5),
              Paint()..color = Color(tones[i % tones.length]))
          ..restore();
      }
    } else if (type == 'hex') {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5;
      const side = 22.0;
      final step = side * sqrt(3);
      for (var row = 0; row * side * 1.5 < size.height + side; row++) {
        for (var x = row.isOdd ? step / 2 : 0.0; x < size.width + step; x += step) {
          final c = Offset(x, row * side * 1.5);
          canvas.drawPath(
              Path()
                ..addPolygon([
                  for (var k = 0; k < 6; k++)
                    c + Offset.fromDirection(pi / 6 + k * pi / 3, side)
                ], true),
              paint);
        }
      }
    } else if (type == 'corners') {
      paint
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14;
      for (var r = 50.0; r <= 140; r += 45) {
        canvas.drawCircle(Offset.zero, r, paint);
        canvas.drawCircle(size.bottomRight(Offset.zero), r, paint);
      }
    }
  }

  @override
  bool shouldRepaint(PatternPainter old) => old.type != type;
}
