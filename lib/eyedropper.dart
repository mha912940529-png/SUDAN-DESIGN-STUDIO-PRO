import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'color_studio.dart';

// قطارة اللون: المس أي مكان في صورة الصفحة لأخذ لونه

// fx و fy نسبتان من 0 إلى 1
int colorAt(Uint8List rgba, int width, int height, double fx, double fy) {
  final x = (fx * width).floor().clamp(0, width - 1);
  final y = (fy * height).floor().clamp(0, height - 1);
  final i = (y * width + x) * 4;
  return 0xFF000000 | (rgba[i] << 16) | (rgba[i + 1] << 8) | rgba[i + 2];
}

Future<int?> pickFromImage(BuildContext context, Uint8List png) async {
  final codec = await ui.instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  final data = await image.toByteData();
  final width = image.width, height = image.height;
  image.dispose();
  if (data == null || !context.mounted) return null;
  final rgba = data.buffer.asUint8List();
  return showDialog<int>(
    context: context,
    builder: (ctx) {
      int? color;
      return StatefulBuilder(
        builder: (ctx, set) => AlertDialog(
          title: const Text('المس لأخذ اللون'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: AspectRatio(
                  aspectRatio: width / height,
                  child: LayoutBuilder(builder: (ctx, box) {
                    void pick(Offset p) => set(() => color = colorAt(
                        rgba,
                        width,
                        height,
                        p.dx / box.maxWidth,
                        p.dy / box.maxHeight));
                    return GestureDetector(
                      onTapDown: (d) => pick(d.localPosition),
                      onPanUpdate: (d) => pick(d.localPosition),
                      child: Image.memory(png, fit: BoxFit.fill),
                    );
                  }),
                ),
              ),
              if (color != null)
                ListTile(
                  leading: CircleAvatar(backgroundColor: Color(color!)),
                  title: Text(hexOf(color!), textDirection: TextDirection.ltr),
                ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء')),
            FilledButton(
                onPressed:
                    color == null ? null : () => Navigator.pop(ctx, color),
                child: const Text('استخدم اللون')),
          ],
        ),
      );
    },
  );
}
