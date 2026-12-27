import 'package:flutter/material.dart';

// بيانات مشاهد البنر، منفصلة عن الحركة والرسم

class ShowScene {
  const ShowScene({
    required this.id,
    required this.section,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.colors,
    required this.accent,
    required this.glow,
  });

  final String id;

  // القسم الموجود في التطبيق الذي يفتحه الضغط على المشهد
  final String section;
  final String title, subtitle, action;
  final List<Color> colors;
  final Color accent, glow;
}

const showScenes = <ShowScene>[
  ShowScene(
    id: 'posters',
    section: 'posters',
    title: 'ملصق يلفت\nكل الأنظار',
    subtitle: 'صمم بوسترك وإعلانك في دقائق',
    action: 'صمم بوستر',
    colors: [Color(0xFF3B0A57), Color(0xFFA3105C), Color(0xFFF2621F)],
    accent: Color(0xFFFFD23F),
    glow: Color(0xFFFF4FA3),
  ),
  ShowScene(
    id: 'logos',
    section: 'logos',
    title: 'شعار\nيحكي قصتك',
    subtitle: 'ابتكر هوية تميّز مشروعك',
    action: 'صمم شعار',
    colors: [Color(0xFF04222B), Color(0xFF07595A), Color(0xFF12A37A)],
    accent: Color(0xFFFFC84A),
    glow: Color(0xFF3CF2C2),
  ),
  ShowScene(
    id: 'social',
    section: 'social',
    title: 'منشوراتك\nتصنع التفاعل',
    subtitle: 'منشور وقصة وغلاف بلمسات سريعة',
    action: 'صمم منشور',
    colors: [Color(0xFF07185C), Color(0xFF2448D8), Color(0xFF7A3BF0)],
    accent: Color(0xFF5CE1FF),
    glow: Color(0xFF9D7BFF),
  ),
];
