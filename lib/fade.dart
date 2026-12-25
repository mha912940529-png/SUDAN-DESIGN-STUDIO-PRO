import 'dart:math';

import 'package:flutter/material.dart';

import 'newspaper_model.dart';

// التلاشي: إلى فراغ شفاف أو إلى لون يختاره المستخدم

const fadeModes = <String, String>{
  'none': 'بدون',
  'bottom': 'من أسفل',
  'top': 'من أعلى',
  'right': 'من اليمين',
  'left': 'من اليسار',
  'sides': 'الجانبين',
  'updown': 'أعلى وأسفل',
  'radial': 'كل الأطراف',
  'hole': 'من الوسط',
  'corner': 'من الزاوية',
};

String fadeModeOf(Json e) =>
    (e['fadeMode'] as String?) ?? (num_(e, 'fade') > 0 ? 'bottom' : 'none');

// يحول الدائرة إلى بيضاوي بمقاس العنصر
class _Ellipse extends GradientTransform {
  const _Ellipse();

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final short = max(1.0, bounds.shortestSide);
    final c = bounds.center;
    return Matrix4.identity()
      ..translate(c.dx, c.dy)
      ..scale(bounds.width / short, bounds.height / short)
      ..translate(-c.dx, -c.dy);
  }
}

// keep: ما يبقى من العنصر (1 كامل، 0 مختف). color يلوّن المتلاشي بدل إفراغه
Gradient fadeGradient(Json e, Rect rect) {
  final a = num_(e, 'fade').clamp(0.0, 1.0).toDouble();
  final soft = num_(e, 'fadeSoft', 1).clamp(0.02, 1.0).toDouble();
  final low = num_(e, 'fadeMin').clamp(0.0, 1.0).toDouble();
  final tint = e['fadeColor'] as int?;
  Color at(double keep) => tint == null
      ? Colors.black.withOpacity(keep)
      : Color(tint).withOpacity(1 - keep);

  final mode = fadeModeOf(e);
  // من طرف واحد: كامل ثم انتقال ثم النهاية
  final colors = [at(1), at(1), at(low), at(low)];
  final stops = [0.0, 1 - a, 1 - a + a * soft, 1.0];

  if (mode == 'sides' || mode == 'updown') {
    final edge = a / 2, flat = edge * (1 - soft);
    return LinearGradient(
      begin: mode == 'sides' ? Alignment.centerLeft : Alignment.topCenter,
      end: mode == 'sides' ? Alignment.centerRight : Alignment.bottomCenter,
      colors: [at(low), at(low), at(1), at(1), at(low), at(low)],
      stops: [0, flat, edge, 1 - edge, 1 - flat, 1],
    );
  }
  if (mode == 'radial') {
    return RadialGradient(
        radius: 0.5,
        transform: const _Ellipse(),
        colors: colors,
        stops: stops);
  }
  if (mode == 'hole') {
    return RadialGradient(
      radius: 0.5,
      transform: const _Ellipse(),
      colors: [at(low), at(low), at(1), at(1)],
      stops: [0, a * (1 - soft), a, 1],
    );
  }
  final (begin, end) = switch (mode) {
    'top' => (Alignment.bottomCenter, Alignment.topCenter),
    'right' => (Alignment.centerLeft, Alignment.centerRight),
    'left' => (Alignment.centerRight, Alignment.centerLeft),
    'corner' => (Alignment.topRight, Alignment.bottomLeft),
    _ => (Alignment.topCenter, Alignment.bottomCenter),
  };
  return LinearGradient(begin: begin, end: end, colors: colors, stops: stops);
}

// أيقونة مصغرة ترسم شكل التلاشي نفسه
class FadeIcon extends StatelessWidget {
  const FadeIcon(this.mode, {super.key, this.size = 34});
  final String mode;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          border: Border.all(color: Colors.black26),
          borderRadius: BorderRadius.circular(6),
          color: mode == 'none' ? const Color(0xFF0F52D9) : null,
          gradient: mode == 'none'
              ? null
              : _blue(Rect.fromLTWH(0, 0, size, size)),
        ),
      );

  Gradient _blue(Rect rect) => fadeGradient({
        'fadeMode': mode,
        'fade': mode == 'sides' || mode == 'updown' ? 0.9 : 0.75,
        'fadeColor': null,
      }, rect);
}
