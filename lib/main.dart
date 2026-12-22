import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';

import 'editor_engine.dart';
import 'font_manager.dart';
import 'newspaper_studio.dart';
import 'project_storage.dart';
import 'tools_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await FontManager.init();
  } catch (e) {
    debugPrint('Font load failed: $e');
  }
  runApp(const StudioApp());
}

class StudioApp extends StatelessWidget {
  const StudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    final base = ThemeData(
      brightness: Brightness.dark,
      colorSchemeSeed: const Color(0xFF6C5CE7),
      scaffoldBackgroundColor: const Color(0xFF0E1116),
      appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF151A22)),
    );
    return MaterialApp(
      title: 'Sudan Design Studio',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: base.copyWith(
        textTheme: GoogleFonts.cairoTextTheme(base.textTheme),
      ),
      home: const HomeScreen(),
    );
  }
}

class Studio {
  const Studio(this.title, this.icon, this.color, this.sizes);
  final String title;
  final IconData icon;
  final Color color;
  final List<CanvasSize> sizes;
}

const studios = <Studio>[
  Studio('الصحف والمجلات', Icons.newspaper, Color(0xFF2D7FF9), [a4]),
  Studio('البوسترات', Icons.campaign, Color(0xFFE74C3C), [a4, square, story]),
  Studio('الكروت', Icons.badge, Color(0xFF16A085),
      [CanvasSize('بطاقة أعمال', 600, 340), CanvasSize('دعوة', 500, 700)]),
  Studio('تعديل الصور', Icons.photo_filter, Color(0xFFF39C12), [square, story]),
  Studio('الشعارات', Icons.draw, Color(0xFF8E44AD), [square]),
  Studio('السوشيال ميديا', Icons.share, Color(0xFFE91E63), [
    square,
    story,
    CanvasSize('منشور فيسبوك', 600, 315),
    CanvasSize('غلاف فيسبوك', 820, 312),
    CanvasSize('ثامنيل يوتيوب', 640, 360),
  ]),
  Studio('الكتب والمطبوعات', Icons.menu_book, Color(0xFF00A8CC),
      [a4, CanvasSize('شهادة', 850, 600)]),
];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _go(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
  }

  Future<void> _open(BuildContext context, Studio s) async {
    if (s.icon == Icons.newspaper) {
      _go(context, const NewspaperStudio());
      return;
    }
    final size = await showModalBottomSheet<CanvasSize>(
      context: context,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        children: [
          for (final z in s.sizes)
            ListTile(
              title: Text(z.name),
              subtitle: Text('${z.w.toInt()} × ${z.h.toInt()}'),
              onTap: () => Navigator.pop(ctx, z),
            ),
        ],
      ),
    );
    if (size != null && context.mounted) {
      _go(context, EditorScreen(project: Project.blank(s.title, size)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('استوديو التصميم والنشر'),
        actions: [
          IconButton(
            tooltip: 'مشاريعي',
            icon: const Icon(Icons.folder),
            onPressed: () => _go(context, const ProjectsScreen()),
          ),
          IconButton(
            tooltip: 'الخطوط',
            icon: const Icon(Icons.font_download),
            onPressed: () => _go(context, const FontsScreen()),
          ),
        ],
      ),
      body: GridView.count(
        crossAxisCount: 2,
        padding: const EdgeInsets.all(16),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        children: [
          for (final s in studios)
            Material(
              color: s.color,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () => _open(context, s),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(s.icon, size: 48, color: Colors.white),
                    const SizedBox(height: 10),
                    Text(
                      s.title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
