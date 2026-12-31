import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../font_manager.dart';
import 'store.dart';

// نظام الألوان والخطوط المركزي لكل صفحات التطبيق
ThemeData appTheme(Brightness brightness,
    {Color seed = const Color(0xFF6C5CE7), ColorScheme? scheme}) {
  final s = AppSettings.instance;
  final dark = brightness == Brightness.dark;
  final base = ThemeData(
    brightness: brightness,
    colorScheme: scheme ??
        ColorScheme.fromSeed(seedColor: seed, brightness: brightness),
    useMaterial3: true,
  );
  final density = switch (s.density) {
    'compact' => const VisualDensity(horizontal: -2, vertical: -2),
    'wide' => const VisualDensity(horizontal: 2, vertical: 2),
    _ => VisualDensity.standard,
  };
  final icons = IconThemeData(
      size: 24 * s.iconScale,
      color: dark ? const Color(0xFFE6E6EA) : const Color(0xFF303036));
  const noFeedback = ButtonStyle(enableFeedback: false);
  return base.copyWith(
    // الخلفية تُرسم تحت كل صفحة، فتكون الصفحة شفافة
    scaffoldBackgroundColor: Colors.transparent,
    appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        // الشريط شفاف فلا يستنتج النظام لون أيقونات الحالة منه
        systemOverlayStyle: (dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(statusBarColor: Colors.transparent),
        iconTheme: icons,
        scrolledUnderElevation: 0),
    iconTheme: icons,
    visualDensity: density,
    listTileTheme: ListTileThemeData(
        enableFeedback: false, dense: s.density == 'compact'),
    filledButtonTheme: const FilledButtonThemeData(style: noFeedback),
    textButtonTheme: const TextButtonThemeData(style: noFeedback),
    outlinedButtonTheme: const OutlinedButtonThemeData(style: noFeedback),
    iconButtonTheme: const IconButtonThemeData(style: noFeedback),
    textTheme: base.textTheme.apply(fontFamily: s.font),
    primaryTextTheme: base.primaryTextTheme.apply(fontFamily: s.font),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: AppTransitions(),
      TargetPlatform.iOS: AppTransitions(),
      TargetPlatform.linux: AppTransitions(),
      TargetPlatform.macOS: AppTransitions(),
      TargetPlatform.windows: AppTransitions(),
    }),
  );
}

// خط التطبيق المختار، للنصوص التي تحدد خطها بنفسها
TextStyle appFont(TextStyle base) =>
    FontManager.style(AppSettings.instance.font, base);

class AppTransitions extends PageTransitionsBuilder {
  const AppTransitions();

  @override
  Widget buildTransitions<T>(
      PageRoute<T> route,
      BuildContext context,
      Animation<double> animation,
      Animation<double> secondaryAnimation,
      Widget child) {
    final curve =
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.04), end: Offset.zero)
            .animate(curve),
        child: AppBackground(child: child),
      ),
    );
  }
}

class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});
  final Widget child;

  static Color base(String kind, bool dark) => switch (kind) {
        'white' => const Color(0xFFFFFFFF),
        'black' => const Color(0xFF000000),
        'gray' => Color(dark ? 0xFF26282C : 0xFFE9E9EC),
        _ => Color(dark ? 0xFF111317 : 0xFFFFFFFF),
      };

  @override
  Widget build(BuildContext context) {
    final s = AppSettings.instance;
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (s.background == 'default') return SoftBackground(child: child);
    return ColoredBox(
      color: base(s.background, dark),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (s.background == 'image' && s.backgroundImage.isNotEmpty)
            Opacity(
              opacity: s.backgroundOpacity,
              child: Image.file(File(s.backgroundImage),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox()),
            )
          else if (const ['dots', 'lines', 'grid', 'waves']
              .contains(s.background))
            CustomPaint(
                painter: SimpleBackdrop(
                    s.background,
                    (dark ? Colors.white : Colors.black)
                        .withValues(alpha: s.backgroundOpacity * 0.5))),
          child,
        ],
      ),
    );
  }
}

// خلفية الأقسام: أبيض فيه تدرج ألوان يكاد لا يُرى، وفي الليلي كحلي هادئ
class SoftBackground extends StatelessWidget {
  const SoftBackground({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(painter: SoftBackdrop(dark), child: child);
  }
}

class SoftBackdrop extends CustomPainter {
  const SoftBackdrop(this.dark);
  final bool dark;

  static Color base(bool dark) => Color(dark ? 0xFF101218 : 0xFFFDFDFE);

  // لكل بقعة: المركز بنسب من الشاشة، ونصف القطر من أطول ضلع، واللون
  static const _light = [
    (0.95, 0.0, 0.65, Color(0x1A6C9CFF)),
    (0.0, 0.4, 0.55, Color(0x12FF8FB8)),
    (0.9, 0.75, 0.55, Color(0x10FFC56B)),
    (0.1, 1.0, 0.55, Color(0x1256D6B0)),
  ];
  static const _night = [
    (0.95, 0.0, 0.65, Color(0x163D6BD6)),
    (0.0, 0.55, 0.55, Color(0x107A52C7)),
    (0.8, 1.0, 0.55, Color(0x0C2E9C93)),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = base(dark));
    for (final (x, y, r, color) in dark ? _night : _light) {
      final circle = Rect.fromCircle(
          center: Offset(size.width * x, size.height * y),
          radius: size.longestSide * r);
      canvas.drawRect(
          rect,
          Paint()
            ..shader = RadialGradient(
                colors: [color, color.withAlpha(0)]).createShader(circle));
    }
  }

  @override
  bool shouldRepaint(SoftBackdrop old) => old.dark != dark;
}

// خلفيات بسيطة مرسومة بالأبيض والأسود
class SimpleBackdrop extends CustomPainter {
  SimpleBackdrop(this.kind, this.color);
  final String kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    const step = 28.0;
    switch (kind) {
      case 'dots':
        p.style = PaintingStyle.fill;
        for (var x = 8.0; x < size.width; x += step) {
          for (var y = 8.0; y < size.height; y += step) {
            canvas.drawCircle(Offset(x, y), 2, p);
          }
        }
      case 'lines':
        for (var x = -size.height; x < size.width; x += step) {
          canvas.drawLine(
              Offset(x, size.height), Offset(x + size.height, 0), p);
        }
      case 'grid':
        for (var x = 0.0; x < size.width; x += step) {
          canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
        }
        for (var y = 0.0; y < size.height; y += step) {
          canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
        }
      case 'waves':
        for (var y = 14.0; y < size.height; y += step) {
          final path = Path()..moveTo(0, y);
          for (var x = 0.0; x <= size.width; x += 8) {
            path.lineTo(x, y + sin(x / 18) * 6);
          }
          canvas.drawPath(path, p);
        }
    }
  }

  @override
  bool shouldRepaint(SimpleBackdrop old) =>
      old.kind != kind || old.color != color;
}

// مساحة التصميم: لا تتأثر بحجم خط التطبيق ولا بحجم أيقوناته
class DesignSurface extends StatelessWidget {
  const DesignSurface({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
        child: IconTheme.merge(
          data: const IconThemeData(size: 24),
          child: DefaultTextStyle.merge(
            style: const TextStyle(fontFamily: 'Cairo'),
            child: child,
          ),
        ),
      );
}

// صوت واهتزاز عند أي ضغطة قصيرة في التطبيق
class TouchFeedback extends StatefulWidget {
  const TouchFeedback({super.key, required this.child});
  final Widget child;

  @override
  State<TouchFeedback> createState() => _TouchFeedbackState();
}

class _TouchFeedbackState extends State<TouchFeedback> {
  Offset? _down;
  Duration _at = Duration.zero;

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (e) {
          _down = e.position;
          _at = e.timeStamp;
        },
        onPointerUp: (e) {
          final from = _down;
          if (from != null &&
              (e.position - from).distance < 12 &&
              e.timeStamp - _at < const Duration(milliseconds: 400)) {
            AppSettings.instance.tap();
          }
          _down = null;
        },
        child: widget.child,
      );
}
