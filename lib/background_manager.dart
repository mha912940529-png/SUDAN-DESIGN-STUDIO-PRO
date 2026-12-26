import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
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
  });

  final int color;
  final int gradient;
  final String pattern;
  final String? image;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: Color(color),
            gradient: gradient < 0
                ? null
                : LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [for (final c in gradients[gradient]) Color(c)],
                  ),
          ),
        ),
        if (image != null)
          Image.file(
            File(image!),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const SizedBox(),
          ),
        if (pattern != 'none') CustomPaint(painter: PatternPainter(pattern)),
      ],
    );
  }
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
    }
  }

  @override
  bool shouldRepaint(PatternPainter old) => old.type != type;
}
