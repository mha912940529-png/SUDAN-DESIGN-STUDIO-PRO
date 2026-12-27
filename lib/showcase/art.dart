import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../intro/art.dart';
import 'scenes.dart';

// رسومات مشاهد البنر على لوحة ثابتة المقاس ثم تُصغَّر حسب الشاشة
const artSize = Size(540, 307);

double _part(double ms, double from, double to) =>
    Curves.easeOutCubic.transform(((ms - from) / (to - from)).clamp(0.0, 1.0));

Matrix4 _depth() => Matrix4.identity()..setEntry(3, 2, 0.0016);

// خلفية المشهد: تدرج وأضواء تتحرك ببطء
class SceneLight extends CustomPainter {
  SceneLight(this.scene, this.ms);
  final ShowScene scene;
  final double ms;

  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(
        all,
        Paint()
          ..shader = ui.Gradient.linear(
              all.topRight, all.bottomLeft, scene.colors, [0, 0.55, 1]));
    void glow(Offset at, double radius, Color color, double alpha) =>
        canvas.drawCircle(
            at,
            radius,
            Paint()
              ..shader = ui.Gradient.radial(at, radius, [
                color.withValues(alpha: alpha),
                color.withValues(alpha: 0),
              ]));
    final t = ms / 1000;
    glow(Offset(size.width * (0.28 + 0.06 * sin(t)), size.height * 0.55),
        size.width * 0.34, scene.glow, 0.55);
    glow(Offset(size.width * (0.82 - 0.05 * sin(t * 0.8)), size.height * 0.1),
        size.width * 0.26, scene.accent, 0.28);
    // شعاعا ضوء يمسحان المشهد
    for (var i = 0; i < 2; i++) {
      final top = Offset(size.width * (0.1 + i * 0.4), -40);
      final foot = size.width * (0.2 + i * 0.3 + 0.12 * sin(t * 0.9 + i * 2));
      canvas.drawPath(
          Path()
            ..moveTo(top.dx - 10, top.dy)
            ..lineTo(top.dx + 14, top.dy)
            ..lineTo(foot + 80, size.height)
            ..lineTo(foot - 40, size.height)
            ..close(),
          Paint()
            ..shader = ui.Gradient.linear(top, Offset(foot, size.height), [
              Colors.white.withValues(alpha: 0.16),
              Colors.white.withValues(alpha: 0),
            ]));
    }
    // ذرات ضوء صاعدة
    for (var i = 0; i < 22; i++) {
      final x = (i * 137.0) % size.width;
      final y = size.height - ((i * 71.0 + t * (14 + i % 5 * 6)) % size.height);
      canvas.drawCircle(
          Offset(x, y),
          1.5 + i % 3,
          Paint()
            ..color = (i.isEven ? scene.accent : Colors.white)
                .withValues(alpha: 0.45));
    }
    // يندمج أعلى المشهد مع رأس البنر
    canvas.drawRect(
        Rect.fromLTWH(0, 0, size.width, 70),
        Paint()
          ..shader = ui.Gradient.linear(Offset.zero, const Offset(0, 70),
              const [Color(0xFF170E52), Color(0x00170E52)]));
  }

  @override
  bool shouldRepaint(SceneLight old) => old.ms != ms || old.scene != scene;
}

class SceneArt extends StatelessWidget {
  const SceneArt(this.scene, this.ms, {super.key});
  final ShowScene scene;
  final double ms;

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
        size: artSize,
        child: switch (scene.id) {
          'posters' => _posters(),
          'logos' => _logos(),
          _ => _social(),
        },
      );

  // ───── البوسترات: ثلاثة ملصقات تنفتح كالمروحة ─────

  Widget _posters() {
    final fan = _part(ms, 0, 1100);
    final sway = sin(ms / 900);
    Widget at(double side, Widget child) => Positioned(
          left: 196 + side * (60 + 92 * fan),
          top: 44 + side.abs() * 20 + 6 * sin(ms / 600 + side),
          child: Transform(
            alignment: Alignment.center,
            transform: _depth()
              ..rotateY(-side * 0.55 * fan + sway * 0.12)
              ..rotateZ(side * 0.14 * fan),
            child: Transform.scale(
                scale: side == 0 ? 0.92 + 0.12 * _part(ms, 200, 1400) : 0.86,
                child: child),
          ),
        );
    return Stack(clipBehavior: Clip.none, children: [
      at(
          -1,
          const _Poster(
              title: 'معرض الفنون',
              colors: [Color(0xFF12C2E9), Color(0xFF3A1C9E)],
              icon: Icons.palette)),
      at(
          1,
          const _Poster(
              title: 'عرض خاص',
              colors: [Color(0xFF21C45A), Color(0xFF0B5B57)],
              icon: Icons.local_offer)),
      at(
          0,
          _Poster(
              title: 'ليلة الإبداع',
              colors: const [Color(0xFFFFB020), Color(0xFFE3146B)],
              icon: Icons.music_note,
              shine: _part(ms, 1500, 2700))),
    ]);
  }

  // ───── الشعارات: قطع تتجمع فوق شبكة التصميم ─────

  Widget _logos() {
    final build = _part(ms, 150, 1500);
    final turn = _part(ms, 2000, 2900);
    return Stack(clipBehavior: Clip.none, children: [
      Positioned.fill(
          child: CustomPaint(
              painter: _GridPainter(_part(ms, 0, 1600), scene.glow))),
      Positioned(
        left: 170,
        top: 56,
        child: Transform(
          alignment: Alignment.center,
          transform: _depth()
            ..rotateY(sin(ms / 800) * 0.25 + turn * pi * 2)
            ..rotateX(0.12 * cos(ms / 900)),
          child: CustomPaint(
              size: const Size(200, 200), painter: _MarkPainter(build)),
        ),
      ),
      for (final (i, icon, color) in const [
        (0, Icons.star, Color(0xFFFFC84A)),
        (1, Icons.bolt, Color(0xFFFF5D8F)),
        (2, Icons.eco, Color(0xFF3CF2C2)),
        (3, Icons.diamond, Color(0xFF66B8FF)),
      ])
        _orbit(i, icon, color),
    ]);
  }

  Widget _orbit(int i, IconData icon, Color color) {
    final show = _part(ms, 700 + i * 180, 1500 + i * 180);
    final angle = ms / 2200 + i * pi / 2;
    final near = (sin(angle) + 1) / 2;
    return Positioned(
      left: 270 + cos(angle) * 205 * show - 30,
      top: 156 + sin(angle) * 78 * show - 30,
      child: Opacity(
        opacity: show,
        child: Transform.scale(
          scale: 0.7 + near * 0.4,
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x66000000),
                    blurRadius: 14,
                    offset: Offset(0, 8))
              ],
            ),
            child: Icon(icon, size: 36, color: color),
          ),
        ),
      ),
    );
  }

  // ───── السوشيال: هاتف ثلاثي الأبعاد وتفاعلات تطير ─────

  Widget _social() {
    final rise = _part(ms, 0, 1000);
    return Stack(clipBehavior: Clip.none, children: [
      Positioned(
        left: 190,
        top: 26 + 90 * (1 - rise) + 5 * sin(ms / 650),
        child: Transform(
          alignment: Alignment.center,
          transform: _depth()
            ..rotateY(0.55 - 0.85 * _part(ms, 300, 3200))
            ..rotateZ(-0.05),
          child: _Phone(ms: ms),
        ),
      ),
      for (final (i, x, y, icon, color) in const [
        (0, 80.0, 70.0, Icons.favorite, Color(0xFFFF3D71)),
        (1, 405.0, 55.0, Icons.chat_bubble, Color(0xFF22C55E)),
        (2, 70.0, 156.0, Icons.thumb_up, Color(0xFF1AA7FF)),
        (3, 428.0, 175.0, Icons.share, Color(0xFFFFB020)),
      ])
        _bubble(i, x, y, icon, color),
    ]);
  }

  Widget _bubble(int i, double x, double y, IconData icon, Color color) {
    final pop = Curves.easeOutBack
        .transform(((ms - 600 - i * 260) / 500).clamp(0.0, 1.0));
    return Positioned(
      left: x,
      top: y - 14 * sin(ms / 500 + i * 1.7) + 40 * (1 - pop),
      child: Transform.scale(
        scale: pop,
        child: Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(color: color.withValues(alpha: 0.7), blurRadius: 18)
            ],
          ),
          child: Icon(icon, size: 32, color: Colors.white),
        ),
      ),
    );
  }
}

class _Poster extends StatelessWidget {
  const _Poster(
      {required this.title,
      required this.colors,
      required this.icon,
      this.shine = 0});
  final String title;
  final List<Color> colors;
  final IconData icon;
  final double shine;

  @override
  Widget build(BuildContext context) => Container(
        width: 150,
        height: 222,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: colors),
          border: Border.all(color: Colors.white, width: 3),
          boxShadow: const [
            BoxShadow(
                color: Color(0x80000000),
                blurRadius: 22,
                offset: Offset(0, 14))
          ],
        ),
        child: Stack(children: [
          Positioned(
            left: -40,
            bottom: 30,
            child: CircleAvatar(
                radius: 70, backgroundColor: Colors.white.withValues(alpha: 0.16)),
          ),
          Center(
              child: Padding(
            padding: const EdgeInsets.only(bottom: 34),
            child: Icon(icon, size: 66, color: Colors.white),
          )),
          Positioned(
            left: 6,
            right: 6,
            top: 12,
            child: Text(title,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                maxLines: 1,
                style: introText(19, Colors.white, FontWeight.w900)),
          ),
          Positioned(
            left: 22,
            right: 22,
            bottom: 20,
            child: Column(children: [
              Container(height: 7, color: Colors.white),
              const SizedBox(height: 7),
              Container(
                  height: 5,
                  margin: const EdgeInsets.symmetric(horizontal: 18),
                  color: Colors.white70),
            ]),
          ),
          if (shine > 0 && shine < 1)
            Positioned(
              left: -70 + 260 * shine,
              top: -20,
              bottom: -20,
              width: 46,
              child: Transform.rotate(
                angle: 0.3,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                    Color(0x00FFFFFF),
                    Color(0x99FFFFFF),
                    Color(0x00FFFFFF),
                  ])),
                ),
              ),
            ),
        ]),
      );
}

class _Phone extends StatelessWidget {
  const _Phone({required this.ms});
  final double ms;

  @override
  Widget build(BuildContext context) {
    // المنشور ينزلق إلى الأعلى ليظهر التالي
    final slide = Curves.easeInOut.transform(((ms - 1900) / 700).clamp(0.0, 1.0));
    return Container(
      width: 160,
      height: 300,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFF0B0B1A),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: const Color(0xFFB9C2FF), width: 2),
        boxShadow: const [
          BoxShadow(
              color: Color(0x99000000), blurRadius: 30, offset: Offset(0, 16))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: ColoredBox(
          color: Colors.white,
          child: Column(children: [
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final color in const [
                  Color(0xFFFF2F9A),
                  Color(0xFFFFB020),
                  Color(0xFF1AA7FF),
                  Color(0xFF2FCB6B),
                ])
                  Container(
                    width: 27,
                    height: 27,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: color, width: 2.5)),
                    child: CircleAvatar(backgroundColor: color),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  maxHeight: double.infinity,
                  child: Transform.translate(
                    offset: Offset(0, -176 * slide),
                    child: const Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _Post('فكرة جديدة', Icons.lightbulb,
                            [Color(0xFF7B2FF7), Color(0xFFFF2F9A)]),
                        _Post('قريباً', Icons.rocket_launch,
                            [Color(0xFF0B63D6), Color(0xFF17B8B0)]),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Post extends StatelessWidget {
  const _Post(this.title, this.icon, this.colors);
  final String title;
  final IconData icon;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 176,
        child: Column(children: [
          Container(
            height: 140,
            margin: const EdgeInsets.symmetric(horizontal: 7),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: colors),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 54, color: Colors.white),
                Text(title,
                    textDirection: TextDirection.rtl,
                    style: introText(19, Colors.white, FontWeight.w900)),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(children: [
              Icon(Icons.favorite, size: 18, color: Color(0xFFFF3D71)),
              SizedBox(width: 10),
              Icon(Icons.mode_comment_outlined, size: 17),
              SizedBox(width: 10),
              Icon(Icons.send_outlined, size: 17),
              Spacer(),
              Icon(Icons.bookmark_border, size: 18),
            ]),
          ),
        ]),
      );
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.draw, this.color);
  final double draw;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = color.withValues(alpha: 0.45);
    const center = Offset(270, 156);
    for (final r in const [62.0, 104.0, 138.0]) {
      canvas.drawArc(Rect.fromCircle(center: center, radius: r), -pi / 2,
          pi * 2 * draw, false, line);
    }
    canvas.drawLine(center - Offset(220 * draw, 0),
        center + Offset(220 * draw, 0), line);
    canvas.drawLine(center - Offset(0, 140 * draw),
        center + Offset(0, 140 * draw), line);
    for (final d in const [Offset(1, 1), Offset(1, -1)]) {
      final v = d * 98 * draw;
      canvas.drawLine(center - v, center + v, line);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.draw != draw;
}

// الشعار: أربع بتلات ملونة تدور ثم تستقر، وفي وسطها رأس قلم
class _MarkPainter extends CustomPainter {
  _MarkPainter(this.build);
  final double build;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    const colors = [
      [Color(0xFFFFE08A), Color(0xFFFF9F1C)],
      [Color(0xFFFF8FC0), Color(0xFFE3146B)],
      [Color(0xFF8BE0FF), Color(0xFF1668E8)],
      [Color(0xFF9CFFD9), Color(0xFF12A37A)],
    ];
    for (var i = 0; i < 4; i++) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(i * pi / 2 + (1 - build) * 2.4);
      canvas.translate(0, -(1 - build) * 80);
      final petal = Path()
        ..moveTo(0, -6)
        ..cubicTo(-52, -34, -40, -96, 0, -96)
        ..cubicTo(46, -96, 56, -40, 0, -6)
        ..close();
      canvas.drawShadow(petal, Colors.black, 6, true);
      canvas.drawPath(
          petal,
          Paint()
            ..shader = ui.Gradient.linear(
                const Offset(-40, -96), const Offset(30, -10), colors[i]));
      canvas.restore();
    }
    canvas.drawCircle(c, 30 * build, Paint()..color = Colors.white);
    final nib = Path()
      ..moveTo(c.dx, c.dy + 18 * build)
      ..lineTo(c.dx - 12 * build, c.dy - 4 * build)
      ..lineTo(c.dx - 8 * build, c.dy - 17 * build)
      ..lineTo(c.dx + 8 * build, c.dy - 17 * build)
      ..lineTo(c.dx + 12 * build, c.dy - 4 * build)
      ..close();
    canvas.drawPath(nib, Paint()..color = const Color(0xFF07595A));
    canvas.drawCircle(
        c.translate(0, -2 * build), 3.5 * build, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.build != build;
}
