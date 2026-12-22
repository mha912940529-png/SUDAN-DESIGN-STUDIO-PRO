import 'package:flutter/material.dart';

class TextStyleEffects {
  // تأثير الحدود (Stroke)
  static TextStyle stroke({Color color = Colors.black, double width = 2}) {
    return TextStyle(
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = color,
    );
  }

  // تأثير الظل (Shadow)
  static List<Shadow> shadow({Color color = Colors.black, Offset offset = const Offset(3, 3), double blur = 4}) {
    return [Shadow(color: color, offset: offset, blurRadius: blur)];
  }
}

// الأشكال الجاهزة (Outlined / Filled) - يمكن استخدامها لاحقاً كأيقونات أو CustomPaint
class ShapeLibrary extends StatelessWidget {
  final String shape;
  final Color color;
  final bool filled;
  const ShapeLibrary({super.key, required this.shape, required this.color, this.filled = true});

  @override
  Widget build(BuildContext context) {
    switch (shape) {
      case 'دائرة': return Icon(filled ? Icons.circle : Icons.circle_outlined, color: color, size: 60);
      case 'مربع': return Icon(filled ? Icons.square : Icons.square_outlined, color: color, size: 60);
      case 'مثلث': return Icon(filled ? Icons.change_history : Icons.change_history_outlined, color: color, size: 60);
      case 'نجمة': return Icon(filled ? Icons.star : Icons.star_border, color: color, size: 60);
      case 'قلب': return Icon(filled ? Icons.favorite : Icons.favorite_border, color: color, size: 60);
      case 'شمس': return Icon(filled ? Icons.wb_sunny : Icons.wb_sunny_outlined, color: color, size: 60);
      default: return const SizedBox.shrink();
    }
  }
}
