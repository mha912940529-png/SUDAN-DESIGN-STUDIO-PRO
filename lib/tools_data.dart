import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ToolsData {
  static const List<String> fonts = ['Cairo', 'Tajawal', 'Amiri', 'Almarai', 'Reem Kufi'];
  static const List<String> textEffects = ['عادي', 'Stroke', 'Shadow', 'Background', 'Gradient', '3D'];
  static const List<String> shapes = ['دائرة', 'مربع', 'مثلث', 'نجمة', 'قلب', 'سهم', 'شمس'];
  static const List<String> emojis = ['😀', '😂', '😍', '😎', '🔥', '⭐', '❤️', '👍', '🎉', '💡'];
  static const List<Color> palette = [
    Colors.white, Colors.black, Colors.red, Colors.orange, Colors.amber,
    Colors.yellow, Colors.green, Colors.teal, Colors.cyan, Colors.blue,
    Colors.indigo, Colors.purple, Colors.pink, Colors.brown, Colors.grey,
  ];

  static TextStyle fontStyle(String font, double size, Color color, FontWeight weight) {
    switch (font) {
      case 'Tajawal': return GoogleFonts.tajawal(fontSize: size, color: color, fontWeight: weight);
      case 'Amiri': return GoogleFonts.amiri(fontSize: size, color: color, fontWeight: weight);
      case 'Almarai': return GoogleFonts.almarai(fontSize: size, color: color, fontWeight: weight);
      case 'Reem Kufi': return GoogleFonts.reemKufi(fontSize: size, color: color, fontWeight: weight);
      default: return GoogleFonts.cairo(fontSize: size, color: color, fontWeight: weight);
    }
  }
}
