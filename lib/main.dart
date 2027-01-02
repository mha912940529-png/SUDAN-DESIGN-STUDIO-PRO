import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'art/art_studio.dart';
import 'collage/studio.dart';
import 'background_manager.dart';
import 'editor_engine.dart';
import 'story/sizes.dart';
import 'font_manager.dart';
import 'home_card.dart';
import 'intro/intro_screen.dart';
import 'library.dart';
import 'newspaper_hub.dart';
import 'newspaper_studio.dart';
import 'photo_studio.dart';
import 'paper_templates.dart';
import 'project_storage.dart';
import 'settings/store.dart';
import 'settings/theme.dart';
import 'settings_screen.dart';
import 'showcase/banner.dart';
import 'templates.dart';
import 'tools_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await AppSettings.instance.load();
    await FontManager.init();
  } catch (e) {
    debugPrint('Startup load failed: $e');
  }
  runApp(const StudioApp(intro: true));
}

class StudioApp extends StatefulWidget {
  const StudioApp({super.key, this.intro = false});
  // الافتتاحية تظهر مرة واحدة عند تشغيل التطبيق
  final bool intro;

  @override
  State<StudioApp> createState() => _StudioAppState();
}

class _StudioAppState extends State<StudioApp> with WidgetsBindingObserver {
  final _settings = AppSettings.instance;
  Timer? _clock;
  late bool _dark = _settings.isDark();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _settings.addListener(_update);
    // وضع «حسب الوقت» يتبدل والتطبيق مفتوح
    _clock = Timer.periodic(const Duration(seconds: 30), (_) {
      if (_settings.isDark() != _dark) _update();
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _settings.removeListener(_update);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() => _update();

  void _update() => setState(() => _dark = _settings.isDark());

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sudan Design Studio',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: appTheme(_dark ? Brightness.dark : Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(_settings.textScale)),
        child: TouchFeedback(child: child!),
      ),
      home: widget.intro && _settings.intro
          ? IntroScreen(next: () => const HomeScreen())
          : const HomeScreen(),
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

Color get _purple => Color(Pal.dark ? 0xFF9C85F5 : 0xFF4B1FD1);

TextStyle _font(double size,
        [Color? color, FontWeight weight = FontWeight.w800]) =>
    appFont(TextStyle(
        fontSize: size,
        color: color ?? Pal.text,
        fontWeight: weight,
        height: 1.3));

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
  String _homeSection = 'all';
  String _librarySection = 'all';
  final _store = LibraryStore.instance;

  @override
  void initState() {
    super.initState();
    _store.addListener(_refresh);
    _store.load();
    _reload();
  }

  @override
  void dispose() {
    _store.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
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
      await _go(const NewspaperHub());
      return;
    }
    // الستوري يبدأ بمعرض المقاسات
    if (type.label == 'قصة') {
      final size = await pickPageSize(context);
      if (size == null || !mounted) return;
      final project = Project.blank(
          type.label, CanvasSize(size.name, size.w, size.h))
        ..px = max(size.pxW, size.pxH);
      await _edit(project);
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
      _showLibrary(type.category == 'بطاقات' ? 'cards' : 'posters');
    }
  }

  Widget _choice(BuildContext ctx, IconData icon, String label, String value) {
    return Expanded(
      child: Material(
        color: Pal.soft,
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
    if (!mounted) return;
    // استوديو الصور أولاً، وعلامة التأكيد تنقل الصورة إلى محرر التصميم
    final edited = await Navigator.push(
      context,
      MaterialPageRoute<({String path, int w, int h})>(
        builder: (_) =>
            PhotoStudio(path: path, original: path, standalone: true),
      ),
    );
    if (edited == null || !mounted) return;
    final w = 600.0;
    final h = w * edited.h / edited.w;
    final project = Project.blank('صورة', CanvasSize('صورة', w, h));
    project.layers
        .add(Layer.create('image', edited.path, w / 2, h / 2, w: w, h: h));
    await _edit(project);
  }

  // التحويل الفني، ويمكن نقل النتيجة إلى محرر التصميم
  Future<void> _art() async {
    final made = await Navigator.push(
      context,
      MaterialPageRoute<({String path, int w, int h})>(
          builder: (_) => const ArtStudio()),
    );
    if (made == null || !mounted) return;
    const w = 600.0;
    final h = w * made.h / made.w;
    final project = Project.blank('صورة', CanvasSize('صورة', w, h));
    project.layers
        .add(Layer.create('image', made.path, w / 2, h / 2, w: w, h: h));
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
          fillColor: Pal.surface,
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
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: Pal.dark
              ? [const Color(0xFF2B2350), const Color(0xFF15343A), Pal.surface]
              : const [Color(0xFFD3C4FF), Color(0xFFC9F1F3), Colors.white],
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

  Widget _thumb(Project p) {
    if (p.thumb == null) return const Icon(Icons.image);
    return Image.file(
      File(p.thumb!),
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Icon(Icons.image),
    );
  }

  // ───── الصفحة الرئيسية ─────

  DesignType _type(String label) => _types.firstWhere((t) => t.label == label);

  void _showLibrary(String section) => setState(() {
        _librarySection = section;
        _query = '';
        _tab = 2;
      });

  void _blank(String section) {
    switch (section) {
      case 'papers':
        _go(const NewspaperHub());
      case 'posters':
        _start(context, _type('بوستر'));
      case 'posts':
        _start(context, _type('منشور'));
      case 'photos':
        _fromPhoto();
      case 'cards':
        _start(context, _type('بطاقة عمل'));
      case 'social':
        _social();
      case 'logos':
        _start(context, _type('شعار'));
      case 'books':
        _start(context, _type('مستند A4'));
    }
  }

  void _openPaper(PaperTemplate t) =>
      _go(NewspaperStudio(template: t.create()));

  Future<void> _changeBanner() async {
    final path = await BackgroundManager.fromGallery();
    if (path != null) await _store.setBanner(path);
  }

  void _bannerMenu() => _sheet('مساحة الإعلان', [
        (Icons.image, 'اختيار صورة من الهاتف', _changeBanner),
        if (_store.banner != null)
          (Icons.restore, 'إرجاع البنر المتحرك', () => _store.setBanner(null)),
      ]);

  Future<void> _sheet(
      String title, List<(IconData, String, VoidCallback)> options) async {
    final action = await showModalBottomSheet<VoidCallback>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.75),
        child: ListView(
          shrinkWrap: true,
          children: [
            Center(child: Text(title, style: _font(20))),
            for (final o in options)
              ListTile(
                leading: Icon(o.$1, color: _purple),
                title: Text(o.$2, style: _font(15)),
                onTap: () => Navigator.pop(ctx, o.$3),
              ),
          ],
        ),
      ),
    );
    action?.call();
  }

  void _newProject() => _sheet('تصميم جديد', [
        for (final t in _types)
          (t.icon, t.label, () => _start(context, t)),
        (Icons.aspect_ratio, 'حجم مخصص', _customSize),
        (Icons.add_photo_alternate, 'من صورة', _fromPhoto),
      ]);

  void _social() => _sheet('السوشيال ميديا', [
        for (final label in const ['منشور', 'قصة', 'غلاف فيسبوك', 'ثامنيل'])
          (_type(label).icon, label, () => _start(context, _type(label))),
      ]);

  void _settings() => _go(SettingsScreen(onBanner: () async => _bannerMenu()));

  void _filter() => _sheet('اختر القسم', [
        (Icons.apps, 'كل الأقسام', () => _showLibrary('all')),
        for (final section in librarySections)
          (Icons.folder_open, section.label, () => _showLibrary(section.id)),
      ]);

  Widget _banner(double u) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      padding: EdgeInsets.only(top: top),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B0B3B), Color(0xFF24106B), Color(0xFF6A2BE0)],
        ),
      ),
      child: SizedBox(
        height: 405 * u,
        child: Stack(
          children: [
            if (_store.banner == null)
              Positioned(
                left: 0,
                right: 0,
                top: 98 * u,
                bottom: 0,
                child: HomeShowcase(onOpen: _blank),
              )
            else
              Positioned(
                left: 0,
                top: 98 * u,
                width: 520 * u,
                height: 300 * u,
                child: Image.file(
                  File(_store.banner!),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      Image.asset('home_banner.jpg', fit: BoxFit.cover),
                ),
              ),
            Positioned(
              left: 30 * u,
              bottom: 14 * u,
              child: InkWell(
                onTap: _bannerMenu,
                child: CircleAvatar(
                  radius: 30 * u,
                  backgroundColor: Colors.black45,
                  child: Icon(Icons.add_photo_alternate,
                      color: Colors.white, size: 36 * u),
                ),
              ),
            ),
            Positioned(
              left: 30 * u,
              top: 28 * u,
              child: InkWell(
                onTap: _settings,
                child: CircleAvatar(
                  radius: 36 * u,
                  backgroundColor: Colors.white12,
                  child:
                      Icon(Icons.settings, color: Colors.white, size: 44 * u),
                ),
              ),
            ),
            Positioned(
              right: 30 * u,
              top: 18 * u,
              child: ShaderMask(
                shaderCallback: (r) => const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Color(0xFFE91E63),
                    Color(0xFF00E5FF),
                    Color(0xFFFFC107),
                  ],
                ).createShader(r),
                child: Icon(Icons.history_edu,
                    size: 96 * u, color: Colors.white),
              ),
            ),
            Positioned(
              right: 135 * u,
              top: 22 * u,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('استوديو التصميم والنشر',
                      style: _font(32 * u, Colors.white)),
                  Text('أطلق إبداعك ... صمم بكل احترافية',
                      style: _font(20 * u, const Color(0xFFFFD54F))),
                ],
              ),
            ),
            // العبارة الثابتة تبقى مع الصورة التي اختارها المستخدم
            if (_store.banner != null)
              Positioned(
              right: 25 * u,
              top: 155 * u,
              width: 390 * u,
              child: FittedBox(
                child: Column(
                  children: [
                    Text.rich(
                      TextSpan(
                        style: _font(52, Colors.white, FontWeight.w900),
                        children: const [
                          TextSpan(text: 'ابدع .. '),
                          TextSpan(
                              text: 'صمم',
                              style: TextStyle(color: Color(0xFFFFD54F))),
                          TextSpan(text: ' .. أنشر'),
                        ],
                      ),
                    ),
                    Container(
                        width: 260, height: 4, color: const Color(0xFFFFD54F)),
                    Text('كل أدوات التصميم بين يديك',
                        style: _font(24, Colors.white, FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchBar(double u) {
    return Container(
      height: 80 * u,
      margin: EdgeInsets.symmetric(horizontal: 34 * u, vertical: 10 * u),
      padding: EdgeInsets.symmetric(horizontal: 8 * u),
      decoration: BoxDecoration(
        color: Pal.surface,
        borderRadius: BorderRadius.circular(40 * u),
        boxShadow: const [BoxShadow(color: Color(0x33512DA8), blurRadius: 12)],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 33 * u,
            backgroundColor: _purple,
            child: Icon(Icons.search, color: Colors.white, size: 42 * u),
          ),
          SizedBox(width: 20 * u),
          Expanded(
            child: TextFormField(
              initialValue: _query,
              onChanged: (v) => setState(() => _query = v.trim()),
              style: _font(25 * u, null, FontWeight.w600),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'ابحث في القوالب والتصميمات...',
                hintStyle: _font(25 * u, Pal.muted, FontWeight.w600),
              ),
            ),
          ),
          InkWell(
            onTap: _filter,
            child: CircleAvatar(
              radius: 33 * u,
              backgroundColor: Pal.softPurple,
              child: Icon(Icons.tune, color: _purple, size: 38 * u),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heading(double u, IconData icon, Color color, String text,
          [Widget? action]) =>
      Padding(
        padding: EdgeInsets.fromLTRB(34 * u, 12 * u, 34 * u, 12 * u),
        child: Row(
          children: [
            Icon(icon, color: color, size: 40 * u),
            SizedBox(width: 8 * u),
            Expanded(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _font(28 * u)),
            ),
            if (action != null) action,
          ],
        ),
      );

  Widget _card(double u,
          {required String label,
          required IconData icon,
          required List<Color> colors,
          required VoidCallback onTap,
          Color content = Colors.white,
          bool arrow = true}) =>
      HomeCard(
          u: u,
          label: label,
          icon: icon,
          colors: colors,
          onTap: onTap,
          content: content,
          arrow: arrow);

  Widget _row(double u, double height, List<(int, Widget)> cells) => Padding(
        padding: EdgeInsets.symmetric(horizontal: 30 * u, vertical: 8 * u),
        child: SizedBox(
          height: height * u,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < cells.length; i++) ...[
                if (i > 0) SizedBox(width: 14 * u),
                Expanded(flex: cells[i].$1, child: cells[i].$2),
              ],
            ],
          ),
        ),
      );

  Widget _quick(double u) {
    Widget small(String label, IconData icon, int color, int ink,
            VoidCallback onTap) =>
        _card(u,
            label: label,
            icon: icon,
            colors: [Color(color), Color(color)],
            content: Color(ink),
            arrow: false,
            onTap: onTap);
    return _row(u, 190, [
      (
        100,
        small('تصميم\nستوري', Icons.play_circle_fill, 0xFFF8C8EF, 0xFF880E6F,
            () => _start(context, _type('قصة')))
      ),
      (
        245,
        _card(u,
            label: 'مشروع جديد\nابدأ من الصفر',
            icon: Icons.add_circle,
            colors: const [Color(0xFF1AA7FF), Color(0xFF4A14D9)],
            onTap: _newProject)
      ),
    ]);
  }

  Widget _sections(double u) {
    Widget item(String label, IconData icon, int a, int b, VoidCallback tap) =>
        _card(u,
            label: label,
            icon: icon,
            colors: [Color(a), Color(b)],
            onTap: tap);
    return Column(
      children: [
        _row(u, 140, [
          (
            1,
            item('السوشيال ميديا', Icons.share, 0xFF5BD35B, 0xFF1E9E3A,
                _social)
          ),
          (
            1,
            item('الكروت', Icons.badge, 0xFF1EB5FF, 0xFF0B63D6,
                () => _start(context, _type('بطاقة عمل')))
          ),
          (
            1,
            item('الشعارات', Icons.draw, 0xFFB026E8, 0xFF6A11B8,
                () => _start(context, _type('شعار')))
          ),
          (
            1,
            item('الكتب\nوالمطبوعات', Icons.menu_book, 0xFF17B8B0, 0xFF077C86,
                () => _start(context, _type('مستند A4')))
          ),
        ]),
        _row(u, 132, [
          (
            1,
            item('الصحف والمجلات', Icons.newspaper, 0xFF2D6BF0, 0xFF0A2E9E,
                () => _go(const NewspaperHub()))
          ),
          (
            1,
            item('البوسترات', Icons.campaign, 0xFFFF2F9A, 0xFFC4006A,
                () => _start(context, _type('بوستر')))
          ),
          (
            1,
            item('المنشورات', Icons.dynamic_feed, 0xFF7C5CFF, 0xFF3A22B8,
                () => _start(context, _type('منشور')))
          ),
          (
            1,
            item('تعديل الصور', Icons.photo_filter, 0xFFFFB020, 0xFFF26B00,
                _fromPhoto)
          ),
        ]),
        _row(u, 120, [
          (
            1,
            item('التحويل الفني: رش الألوان', Icons.auto_awesome, 0xFFFF2F9A,
                0xFF6A1FD0, _art)
          ),
        ]),
      ],
    );
  }

  Widget _strip(double u, double height, double width, List<Widget> items) =>
      SizedBox(
        height: height * u,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 24 * u),
          children: [
            for (final item in items)
              Container(
                width: width * u,
                margin: EdgeInsets.symmetric(horizontal: 7 * u),
                child: item,
              ),
          ],
        ),
      );

  Widget _all(double u, VoidCallback onTap) => TextButton(
        onPressed: onTap,
        child: Text('عرض الكل ›', style: _font(22 * u, _purple)),
      );

  Widget _grid(double u, List<Template> list) => GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        childAspectRatio: 1.35,
        padding: EdgeInsets.symmetric(horizontal: 30 * u),
        mainAxisSpacing: 14 * u,
        crossAxisSpacing: 14 * u,
        children: [for (final t in list) templateTile(t, _edit, fixed: true)],
      );

  List<Template> _named(List<String> ids) => [
        for (final id in ids)
          for (final t in _templates)
            if (id == 't:${t.name}') t,
      ];

  List<Widget> _results(double u) {
    final templates =
        _templates.where((t) => templateMatches(t, _query)).toList();
    final backgrounds = searchBackgrounds(_query);
    final elements = searchElements(_query);
    return [
      if (templates.isEmpty && backgrounds.isEmpty && elements.isEmpty)
        Padding(
          padding: EdgeInsets.all(30 * u),
          child:
              Center(child: Text('لا توجد نتائج', style: _font(26 * u))),
        ),
      if (templates.isNotEmpty) ...[
        _heading(u, Icons.dashboard, _purple, 'القوالب (${templates.length})'),
        _grid(u, templates),
      ],
      if (backgrounds.isNotEmpty) ...[
        _heading(u, Icons.wallpaper, _purple,
            'الخلفيات (${backgrounds.length})'),
        _strip(u, 260, 210, [
          for (final i in backgrounds) backgroundTile(context, i, _edit),
        ]),
      ],
      if (elements.isNotEmpty) ...[
        _heading(u, Icons.category, _purple, 'العناصر (${elements.length})'),
        _strip(u, 210, 190, [
          for (final e in elements) elementTile(e, _edit),
        ]),
      ],
    ];
  }

  List<Widget> _sectionsFeed(double u) {
    final shown = templatesOf(_templates, _homeSection);
    final recent = _named(_store.recent);
    final popular = _named(_store.mostUsed('t:'));
    return [
      _heading(u, Icons.bolt, const Color(0xFFFFB300), 'ابدأ التصميم سريعاً'),
      _quick(u),
      _row(u, 170, [
        (
          1,
          KeyedSubtree(
            key: const ValueKey('home-collage'),
            child: _card(u,
                label: 'إطارات الصور المنحنية',
                icon: Icons.filter_vintage,
                colors: const [Color(0xFFFF5F6D), Color(0xFF7B2FF7)],
                onTap: () => _go(const CollageStudio())),
          )
        ),
      ]),
      _heading(u, Icons.apps, _purple, 'أقسام التطبيق'),
      _sections(u),
      _heading(u, Icons.star, const Color(0xFFFFB300), 'قوالب جاهزة للاستخدام',
          _all(u, () => _showLibrary(_homeSection))),
      SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: 30 * u),
          children: [
            for (final c in [
              ('all', 'الكل'),
              for (final section in librarySections)
                if (templatesOf(_templates, section.id).isNotEmpty)
                  (section.id, section.label),
            ])
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(c.$2),
                  selected: _homeSection == c.$1,
                  onSelected: (_) => setState(() => _homeSection = c.$1),
                ),
              ),
          ],
        ),
      ),
      _grid(u, shown.take(6).toList()),
      _heading(u, Icons.fiber_new, const Color(0xFFE91E63), 'أحدث القوالب',
          _all(u, () => _showLibrary('all'))),
      _strip(u, 260, 210, [
        for (final t in newTemplates) templateTile(t, _edit, fixed: true),
      ]),
      _heading(u, Icons.newspaper, _purple, 'قوالب الصحف والمجلات',
          _all(u, () => _showLibrary('papers'))),
      _strip(u, 300, 210, [
        for (final t in paperTemplates) paperTile(t, _openPaper, fixed: true),
      ]),
      _heading(u, Icons.workspace_premium, const Color(0xFFFFB300),
          'اختيارات المحررين'),
      _strip(u, 260, 210, [
        for (final t in featuredTemplates)
          templateTile(t, _edit, fixed: true),
      ]),
      if (recent.isNotEmpty) ...[
        _heading(u, Icons.schedule, _purple, 'آخر القوالب المفتوحة'),
        _strip(u, 260, 210, [
          for (final t in recent.take(8)) templateTile(t, _edit, fixed: true),
        ]),
      ],
      if (popular.isNotEmpty) ...[
        _heading(u, Icons.trending_up, _purple, 'الأكثر استخداماً'),
        _strip(u, 260, 210, [
          for (final t in popular.take(8)) templateTile(t, _edit, fixed: true),
        ]),
      ],
      if (_projects.isNotEmpty) ...[
        _heading(u, Icons.history, _purple, 'واصل التصميم'),
        _strip(u, 240, 280, [
          for (final p in _projects.take(8))
            GestureDetector(
              onTap: () => _edit(p),
              child: Container(
                padding: EdgeInsets.all(8 * u),
                decoration: BoxDecoration(
                  color: Pal.surface,
                  borderRadius: BorderRadius.circular(20 * u),
                ),
                child: _thumb(p),
              ),
            ),
        ]),
      ],
      _heading(u, Icons.wallpaper, _purple, 'خلفيات الإعلانات',
          _all(u, () => _showLibrary('all'))),
      _strip(u, 260, 210, [
        for (var i = 0; i < 10; i++) backgroundTile(context, i, _edit),
      ]),
      _heading(u, Icons.category, _purple, 'أشكال وعناصر'),
      _strip(u, 210, 190, [
        for (final e in allElements.skip(15).take(12)) elementTile(e, _edit),
      ]),
    ];
  }

  Widget _home(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        // كل المقاسات منسوبة لعرض التصميم المرجعي
        final u = min(box.maxWidth, 600.0) / 941;
        return Center(
            child: SizedBox(
              width: 941 * u,
              child: ListView(
                padding: EdgeInsets.only(bottom: 60 * u),
                children: [
                  _banner(u),
                  _searchBar(u),
                  if (_query.isEmpty) ..._sectionsFeed(u) else ..._results(u),
                ],
              ),
            ),
          );
      },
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
            trailing: ProjectMenu(p, onChanged: _reload),
            onTap: () => _edit(p),
          ),
      ],
    );
  }

  Widget _gallery() => LibraryScreen(
        key: ValueKey(_librarySection),
        templates: _templates,
        section: _librarySection,
        onOpen: _edit,
        onBlank: _blank,
        onPaper: _openPaper,
      );

  Widget _more() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _title('المزيد'),
        ListTile(
          leading: const Icon(Icons.settings),
          title: const Text('الإعدادات والبروفايل'),
          onTap: _settings,
        ),
        ListTile(
          leading: const Icon(Icons.font_download),
          title: const Text('الخطوط'),
          onTap: () => _go(const FontsScreen()),
        ),
        ListTile(
          leading: const Icon(Icons.newspaper),
          title: const Text('استوديو الصحف'),
          onTap: () => _go(const NewspaperHub()),
        ),
      ],
    );
  }

  Widget _navItem(int tab, IconData icon, String label) {
    final active = _tab == tab;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() {
          _tab = tab;
          _query = '';
          _librarySection = 'all';
        }),
        child: Container(
          margin: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: active ? Pal.softPurple : null,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: _purple),
              Text(label, maxLines: 1, style: _font(11, _purple)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bottomBar() {
    return Material(
      color: Pal.surface,
      elevation: 12,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: SafeArea(
        child: SizedBox(
          height: 72,
          child: Row(
            children: [
              _navItem(0, Icons.home, 'الرئيسية'),
              _navItem(2, Icons.grid_view, 'المكتبة'),
              Expanded(
                child: InkWell(
                  onTap: _newProject,
                  child: Center(
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                            colors: [Color(0xFF7B2FF7), Color(0xFF3A12B8)]),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.edit, color: Colors.white),
                          FittedBox(
                              child: Text('تصميم جديد',
                                  style: _font(9, Colors.white))),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _navItem(1, Icons.folder, 'مشاريعي'),
              _navItem(3, Icons.more_horiz, 'المزيد'),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        top: _tab != 0,
        bottom: false,
        child: Builder(
          builder: (context) => switch (_tab) {
            0 => _home(context),
            1 => _designs(),
            2 => _gallery(),
            _ => _more(),
          },
        ),
      ),
      bottomNavigationBar: _bottomBar(),
    );
  }
}
