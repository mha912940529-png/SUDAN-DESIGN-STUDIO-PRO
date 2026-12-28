import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'newspaper_model.dart';

// ظل يتبع شكل العنصر نفسه (حتى الصور الشفافة)

// الاتجاه بالدرجات: 0 يمين، 90 أسفل. null = حول العنصر
const shadowDirections = <(String, double?)>[
  ('أعلى يسار', 225),
  ('أعلى', 270),
  ('أعلى يمين', 315),
  ('يسار', 180),
  ('حول العنصر', null),
  ('يمين', 0),
  ('أسفل يسار', 135),
  ('أسفل', 90),
  ('أسفل يمين', 45),
];

Offset shadowOffset(Json e) {
  final angle = e['shadowAngle'] as num?;
  if (angle == null) return Offset.zero;
  final a = angle * pi / 180;
  return Offset(cos(a), sin(a)) * num_(e, 'shadowDist', 10);
}

Widget withShadow(Json e, Widget child, {StackFit fit = StackFit.expand}) {
  if (e['shadowOn'] != true) return child;
  final size = 1 + num_(e, 'shadowSpread') / 100;
  final blur = num_(e, 'shadowBlur', 6);
  final color = Color((e['shadowColor'] ?? 0xFF000000) as int)
      .withOpacity(num_(e, 'shadowOpacity', 0.45).clamp(0.0, 1.0).toDouble());
  Widget shade = ColorFiltered(
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    child: child,
  );
  if (blur > 0) {
    shade = ImageFiltered(
      imageFilter: ui.ImageFilter.blur(
          sigmaX: blur / 2, sigmaY: blur / 2, tileMode: TileMode.decal),
      child: shade,
    );
  }
  return Stack(
    fit: fit,
    clipBehavior: Clip.none,
    children: [
      IgnorePointer(
        child: Transform.translate(
          offset: shadowOffset(e),
          child: Transform.scale(scale: size, child: shade),
        ),
      ),
      child,
    ],
  );
}
