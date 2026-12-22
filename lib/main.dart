import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';

import 'background_manager.dart';
import 'editor_engine.dart';
import 'font_manager.dart';
import 'newspaper_studio.dart';
import 'project_storage.dart';
import 'templates.dart';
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

ThemeData _theme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final base = ThemeData(
    brightness: brightness,
    colorSchemeSeed: const Color(0xFF6C5CE7),
    scaffoldBackgroundColor: dark ? const Color(0xFF0E1116) : Colors.white,
    appBarTheme: AppBarTheme(
        backgroundColor: dark ? const Color(0xFF151A22) : Colors.white),
  );
  return base.copyWith(textTheme: GoogleFonts.cairoTextTheme(base.textTheme));
}

class StudioApp extends StatelessWidget {
  const StudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sudan Design Studio',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: _theme(Brightness.dark),
      home: Theme(data: _theme(Brightness.light), child: const HomeScreen()),
    );
  }
}

class DesignType {
  const DesignType(this.label, this.icon, this.colors, this.size,
      {this.category});
  final String label;
  final IconData icon;
  final List<Color> colors;
  final CanvasSize? size;
  final String? category;
}

const _types = <DesignType>[
  DesignType('صحيفة', Icons.newspaper,
      [Color(0xFF2D7FF9), Color(0xFF12C2E9)], null),
  DesignType('بطاقة عمل', Icons.badge,
      [Color(0xFF7F00FF), Color(0xFFB04BFF)], businessCard,
      category: 'بطاقات'),
  DesignType('بوستر', Icons.campaign,
      [Color(0xFFFF512F), Color(0xFFF09819)], a4,
      category: 'بوسترات'),
  DesignType('قصة', Icons.auto_stories,
      [Color(0xFFE52D27), Color(0xFFFF6A88)], story),
  DesignType('منشور', Icons.favorite,
      [Color(0xFFEC008C), Color(0xFFFC6767)], square),
  DesignType('مستند A4', Icons.description,
      [Color(0xFF4A00E0), Color(0xFF00C6FF)], a4),
  DesignType('شعار', Icons.draw,
      [Color(0xFF56AB2F), Color(0xFFA8E063)], CanvasSize('شعار', 600, 600)),
  DesignType('دعوة', Icons.mail,
      [Color(0xFF11998E), Color(0xFF38EF7D)], CanvasSize('دعوة', 500, 700)),
  DesignType('غلاف فيسبوك', Icons.panorama,
      [Color(0xFF1F3A93), Color(0xFF2D7FF9)],
      CanvasSize('غلاف فيسبوك', 820, 312)),
  DesignType('ثامنيل', Icons.smart_display,
      [Color(0xFFB00020), Color(0xFFFF5252)],
      CanvasSize('ثامنيل يوتيوب', 640, 360)),
  DesignType('شهادة', Icons.workspace_premium,
      [Color(0xFFBF953F), Color(0xFFE6C868)], CanvasSize('شهادة', 850, 600)),
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _templates = buildTemplates();
  List<Project> _projects = [];
  int _tab = 0;
  String _query = '';
  String _category = 'الكل';

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    try {
      final list = await ProjectStorage.all();
      if (mounted) setState(() => _projects = list);
    } catch (e) {
      debugPrint('Projects load failed: $e');
    }
  }

  Future<void> _go(Widget page) async {
    await Navigator.push(
        context, MaterialPageRoute<void>(builder: (_) => page));
    await _reload();
  }

  Future<void> _edit(Project project) => _go(EditorScreen(project: project));

  // ───── إنشاء تصميم ─────

  Future<void> _start(BuildContext context, DesignType type) async {
    if (type.size == null) {
      await _go(const NewspaperStudio());
      return;
    }
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(type.label,
                style: const TextStyle(
                    fontSize: 22, fontWeight: FontWeight.bold)),
            Text('${type.size!.w.toInt()} × ${type.size!.h.toInt()}'),
            const SizedBox(height: 16),
            Row(
              children: [
                _choice(ctx, Icons.add_box_outlined, 'تصميم فارغ', 'blank'),
                if (type.category != null) ...[
                  const SizedBox(width: 12),
                  _choice(ctx, Icons.dashboard_outlined, 'القوالب', 'templates'),
                ],
              ],
            ),
          ],
        ),
      ),
    );
    if (choice == 'blank') {
      await _edit(Project.blank(type.label, type.size!));
    } else if (choice == 'templates') {
      setState(() {
        _category = type.category!;
        _query = '';
        _tab = 2;
      });
    }
  }

  Widget _choice(BuildContext ctx, IconData icon, String label, String value) {
    return Expanded(
      child: Material(
        color: const Color(0xFFF3F3F6),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => Navigator.pop(ctx, value),
          child: SizedBox(
            height: 110,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [Icon(icon, size: 34), Text(label)],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _fromPhoto() async {
    final path = await BackgroundManager.fromGallery();
    if (path == null) return;
    final image = await decodeImageFromList(await File(path).readAsBytes());
    final w = 600.0;
    final h = w * image.height / image.width;
    image.dispose();
    if (!mounted) return;
    final project = Project.blank('صورة', CanvasSize('صورة', w, h));
    project.layers
        .add(Layer.create('image', path, w / 2, h / 2, w: w, h: h));
    await _edit(project);
  }

  Future<void> _customSize() async {
    final width = TextEditingController(text: '600');
    final height = TextEditingController(text: '600');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حجم مخصص'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: width,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'العرض'),
            ),
            TextField(
              controller: height,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'الطول'),
            ),
          ],
        ),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('إنشاء')),
        ],
      ),
    );
    if (ok != true) return;
    final w = double.tryParse(width.text);
    final h = double.tryParse(height.text);
    if (w == null || h == null || w < 100 || h < 100 || w > 3000 || h > 3000) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('أدخل رقماً بين 100 و 3000')));
      }
      return;
    }
    await _edit(Project.blank('تصميم', CanvasSize('مخصص', w, h)));
  }

  // ───── أجزاء مشتركة ─────

  Widget _search(String hint) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextFormField(
        key: ValueKey('$_tab'),
        initialValue: _query,
        onChanged: (v) => setState(() => _query = v.trim()),
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          hintText: hint,
          filled: true,
          fillColor: Colors.white,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFFE0D7FF)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFF6C5CE7), width: 2),
          ),
        ),
      ),
    );
  }

  Widget _header(List<Widget> children) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFFD3C4FF), Color(0xFFC9F1F3), Colors.white],
        ),
      ),
      child: Column(children: children),
    );
  }

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Text(text,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ),
      );

  Widget _tile(String label, IconData icon, List<Color> colors,
      VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 96,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(colors: colors),
              ),
              child: Icon(icon, color: Colors.white, size: 34),
            ),
            const SizedBox(height: 6),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _templateCard(Template t) {
    return InkWell(
      onTap: () => _edit(t.create()),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: const Color(0xFFF1EDFF),
          borderRadius: BorderRadius.circular(16),
        ),
        child: TemplatePreview(t.preview),
      ),
    );
  }

  Widget _thumb(Project p) {
    if (p.thumb == null) return const Icon(Icons.image);
    return Image.file(
      File(p.thumb!),
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Icon(Icons.image),
    );
  }

  // ───── التبويبات ─────

  Widget _home(BuildContext context) {
    final types = _types.where((t) => t.label.contains(_query)).toList();
    final tiles = <Widget>[
      for (final t in types)
        _tile(t.label, t.icon, t.colors, () => _start(context, t)),
      _tile('حجم مخصص', Icons.aspect_ratio,
          const [Color(0xFF6C5CE7), Color(0xFF9B8CFF)], _customSize),
      _tile('تعديل صورة', Icons.cloud_upload,
          const [Color(0xFF6C5CE7), Color(0xFF9B8CFF)], _fromPhoto),
    ];
    final found = _templates
        .where((t) => t.name.contains(_query) || t.category.contains(_query))
        .toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 90),
      children: [
        _header([
          const SizedBox(height: 40),
          const Text(
            'ماذا ستبتكر اليوم؟',
            style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Color(0xFF5B3FE0)),
          ),
          _search('ابحث في القوالب'),
        ]),
        if (_projects.isNotEmpty && _query.isEmpty) ...[
          _title('واصل التصميم'),
          SizedBox(
            height: 150,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final p in _projects.take(8))
                  GestureDetector(
                    onTap: () => _edit(p),
                    child: Container(
                      width: 220,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFE3E3EC)),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(8),
                      child: _thumb(p),
                    ),
                  ),
              ],
            ),
          ),
        ],
        _title('ابدأ التصميم'),
        SizedBox(
          height: 220,
          child: GridView.count(
            scrollDirection: Axis.horizontal,
            crossAxisCount: 2,
            childAspectRatio: 1.15,
            children: tiles,
          ),
        ),
        _title('قوالب مُعدّة لك'),
        SizedBox(
          height: 190,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final t in found.reversed.take(8))
                Container(
                  width: 140,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  child: _templateCard(t),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _designs() {
    final list = _projects.where((p) => p.name.contains(_query)).toList();
    return ListView(
      padding: const EdgeInsets.only(bottom: 90),
      children: [
        _header([
          const SizedBox(height: 30),
          _title('المشاريع'),
          _search('البحث عن التصاميم'),
        ]),
        if (list.isEmpty)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: Text('لا توجد تصاميم بعد')),
          ),
        for (final p in list)
          ListTile(
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: SizedBox(width: 60, height: 60, child: _thumb(p)),
            title: Text(p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(p.updated.toString().substring(0, 16)),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                await ProjectStorage.delete(p);
                await _reload();
              },
            ),
            onTap: () => _edit(p),
          ),
      ],
    );
  }

  Widget _gallery() {
    final list = _templates
        .where((t) =>
            (_category == 'الكل' || t.category == _category) &&
            (t.name.contains(_query) || t.category.contains(_query)))
        .toList();
    return Column(
      children: [
        _header([
          const SizedBox(height: 20),
          _title('القوالب'),
          _search('ابحث في القوالب'),
          Wrap(
            spacing: 8,
            children: [
              for (final c in const ['الكل', 'بطاقات', 'بوسترات'])
                ChoiceChip(
                  label: Text(c),
                  selected: _category == c,
                  onSelected: (_) => setState(() => _category = c),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ]),
        Expanded(
          child: GridView.count(
            crossAxisCount: 2,
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 90),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            children: [for (final t in list) _templateCard(t)],
          ),
        ),
      ],
    );
  }

  Widget _more() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _title('المزيد'),
        ListTile(
          leading: const Icon(Icons.font_download),
          title: const Text('الخطوط'),
          onTap: () => _go(const FontsScreen()),
        ),
        ListTile(
          leading: const Icon(Icons.newspaper),
          title: const Text('استوديو الصحف'),
          onTap: () => _go(const NewspaperStudio()),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Builder(
          builder: (context) => switch (_tab) {
            0 => _home(context),
            1 => _designs(),
            2 => _gallery(),
            _ => _more(),
          },
        ),
      ),
      floatingActionButton: _tab > 1
          ? null
          : FloatingActionButton(
              backgroundColor: const Color(0xFF7C3AED),
              foregroundColor: Colors.white,
              shape: const CircleBorder(),
              onPressed: _fromPhoto,
              child: const Icon(Icons.add_photo_alternate),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() {
          _tab = i;
          _query = '';
          _category = 'الكل';
        }),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'الرئيسية'),
          NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder),
              label: 'تصاميمي'),
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(Icons.dashboard),
              label: 'القوالب'),
          NavigationDestination(
              icon: Icon(Icons.more_horiz), label: 'المزيد'),
        ],
      ),
    );
  }
}
