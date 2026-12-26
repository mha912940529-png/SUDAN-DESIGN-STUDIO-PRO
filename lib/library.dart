import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ad_backgrounds.dart';
import 'editor_engine.dart';
import 'font_manager.dart';
import 'paper_templates.dart';
import 'project_storage.dart';
import 'shapes.dart';
import 'templates.dart';
import 'tools_data.dart';
import 'settings/store.dart';

const _purple = Color(0xFF4B1FD1);
Color get _ink => Pal.text;
Color get _soft => Pal.softPurple;

TextStyle _text(double size,
        [Color? color, FontWeight weight = FontWeight.w700]) =>
    FontManager.style(
        'Cairo',
        TextStyle(fontSize: size, color: color ?? _ink, fontWeight: weight));

// ───── الأقسام الثمانية ─────

class LibrarySection {
  const LibrarySection(this.id, this.label, {this.category});
  final String id;
  final String label;
  // تصنيف القوالب المرتبط بالقسم
  final String? category;
}

const librarySections = <LibrarySection>[
  LibrarySection('papers', 'الصحف والمجلات', category: 'صحف'),
  LibrarySection('posters', 'البوسترات', category: 'بوسترات'),
  LibrarySection('posts', 'المنشورات', category: 'منشورات'),
  LibrarySection('photos', 'تعديل الصور', category: 'صور'),
  LibrarySection('cards', 'الكروت', category: 'بطاقات'),
  LibrarySection('social', 'السوشيال ميديا', category: 'سوشيال'),
  LibrarySection('logos', 'الشعارات', category: 'شعارات'),
  LibrarySection('books', 'الكتب والمطبوعات', category: 'كتب'),
];

List<Template> templatesOf(List<Template> all, String section) {
  if (section == 'all') return all;
  final category =
      librarySections.firstWhere((s) => s.id == section).category;
  return [
    for (final t in all)
      if (t.category == category) t,
  ];
}

// ───── البحث ─────

String normalizeArabic(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[\u064B-\u0652\u0640]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .trim();

bool matchesQuery(String query, List<String> fields) {
  final text = normalizeArabic(fields.join(' '));
  return normalizeArabic(query)
      .split(RegExp(r'\s+'))
      .every((word) => text.contains(word));
}

bool templateMatches(Template t, String query) => matchesQuery(query, [
      t.name,
      t.category,
      'قالب',
      for (final s in librarySections)
        if (s.category == t.category) s.label,
    ]);

List<int> searchBackgrounds(String query) => [
      for (var i = 0; i < adBackgrounds.length; i++)
        if (matchesQuery(query, [adBackgrounds[i].$1, 'خلفية إعلان'])) i,
    ];

// المعرّف، الاسم، المجموعة
List<(String, String, String)> get allElements => [
      for (final g in shapeGroups.entries)
        for (final e in g.value.entries) (e.key, e.value, g.key),
    ];

List<(String, String, String)> searchElements(String query) => [
      for (final e in allElements)
        if (matchesQuery(query, [e.$2, e.$3, 'شكل عنصر'])) e,
    ];

// ───── المفضلة والاستخدام ─────

// المعرّفات: t:اسم القالب، b:رقم الخلفية، s:رمز الشكل
class LibraryStore extends ChangeNotifier {
  LibraryStore._();
  static final instance = LibraryStore._();

  Set<String> favorites = {};
  Map<String, int> uses = {};
  List<String> recent = [];
  String? banner;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    favorites = {...?prefs.getStringList('lib_fav')};
    recent = [...?prefs.getStringList('lib_recent')];
    banner = prefs.getString('lib_banner');
    final raw = prefs.getString('lib_uses');
    uses = raw == null
        ? {}
        : {
            for (final e in (jsonDecode(raw) as Map).entries)
              e.key as String: (e.value as num).toInt(),
          };
    notifyListeners();
  }

  Future<void> toggle(String id) async {
    if (!favorites.remove(id)) favorites.add(id);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('lib_fav', favorites.toList());
  }

  Future<void> used(String id) async {
    uses[id] = (uses[id] ?? 0) + 1;
    recent
      ..remove(id)
      ..insert(0, id);
    if (recent.length > 30) recent.removeLast();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('lib_uses', jsonEncode(uses));
    await prefs.setStringList('lib_recent', recent);
  }

  List<String> mostUsed(String prefix) {
    final ids = uses.keys.where((k) => k.startsWith(prefix)).toList();
    ids.sort((a, b) => uses[b]!.compareTo(uses[a]!));
    return ids;
  }

  Future<void> setBanner(String? path) async {
    banner = path;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (path == null) {
      await prefs.remove('lib_banner');
    } else {
      await prefs.setString('lib_banner', path);
    }
  }
}

// ───── فتح العناصر في المحرر ─────

typedef OpenProject = Future<void> Function(Project project);

Future<void> openTemplate(Template t, OpenProject open) async {
  await LibraryStore.instance.used('t:${t.name}');
  await open(t.create());
}

Future<void> openShape(String id, OpenProject open) async {
  await LibraryStore.instance.used('s:$id');
  final project = Project.blank('عنصر', square);
  project.layers.add(Layer.create('shape', id, 300, 300, w: 300, h: 300));
  await open(project);
}

Future<void> openBackground(
    BuildContext context, int index, OpenProject open) async {
  const sizes = <CanvasSize>[
    square,
    story,
    a4,
    CanvasSize('غلاف فيسبوك', 820, 312),
  ];
  final size = await showModalBottomSheet<CanvasSize>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(adBackgrounds[index].$1, style: _text(18)),
          for (final s in sizes)
            ListTile(
              title: Text('${s.name}  ${s.w.toInt()} × ${s.h.toInt()}'),
              onTap: () => Navigator.pop(ctx, s),
            ),
        ],
      ),
    ),
  );
  if (size == null) return;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(2);
  AdBackdropPainter(index, Color(adBackgrounds[index].$2),
          Color(adBackgrounds[index].$3))
      .paint(canvas, Size(size.w, size.h));
  final picture = recorder.endRecording();
  final image =
      await picture.toImage((size.w * 2).round(), (size.h * 2).round());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  image.dispose();
  if (data == null) return;
  final path = await ProjectStorage.saveFile(
      'images',
      'bg_${DateTime.now().microsecondsSinceEpoch}.png',
      data.buffer.asUint8List());
  await LibraryStore.instance.used('b:$index');
  await open(Project.blank('خلفية', size)..image = path);
}

// ───── البطاقات ─────

class FavoriteButton extends StatelessWidget {
  const FavoriteButton(this.id, {super.key});
  final String id;

  @override
  Widget build(BuildContext context) {
    final store = LibraryStore.instance;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final on = store.favorites.contains(id);
        return InkWell(
          key: ValueKey('fav-$id'),
          onTap: () => store.toggle(id),
          child: CircleAvatar(
            radius: 13,
            backgroundColor: Pal.surface,
            child: Icon(on ? Icons.favorite : Icons.favorite_border,
                size: 17, color: on ? Colors.pink : Colors.black45),
          ),
        );
      },
    );
  }
}

Widget _tile(
    {required Widget child,
    required String name,
    required String id,
    required VoidCallback onTap,
    double? ratio}) {
  final picture = Container(
    decoration: BoxDecoration(
        color: _soft, borderRadius: BorderRadius.circular(10)),
    padding: const EdgeInsets.all(5),
    child: Stack(
      children: [
        Positioned.fill(child: Center(child: child)),
        Positioned(top: 0, left: 0, child: FavoriteButton(id)),
      ],
    ),
  );
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: Container(
      margin: const EdgeInsets.only(bottom: 3),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Pal.surface,
        borderRadius: BorderRadius.circular(14),
        boxShadow: const [
          BoxShadow(
              color: Color(0x22311B92), blurRadius: 6, offset: Offset(0, 2))
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ratio == null)
            Expanded(child: picture)
          else
            AspectRatio(aspectRatio: ratio, child: picture),
          const SizedBox(height: 4),
          Text(name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _text(11)),
        ],
      ),
    ),
  );
}

// fixed: ارتفاع يحدده المكان، وإلا تحافظ البطاقة على نسبة التصميم
Widget templateTile(Template t, OpenProject open, {bool fixed = false}) =>
    _tile(
      child: TemplatePreview(t.preview),
      name: t.name,
      id: 't:${t.name}',
      ratio: fixed ? null : t.preview.w / t.preview.h,
      onTap: () => openTemplate(t, open),
    );

Widget paperTile(PaperTemplate t, void Function(PaperTemplate) open,
        {bool fixed = false}) =>
    _tile(
      child: PaperPreview(t.preview),
      name: t.name,
      id: 'p:${t.name}',
      ratio: fixed ? null : t.preview.w / t.preview.h,
      onTap: () {
        LibraryStore.instance.used('p:${t.name}');
        open(t);
      },
    );

Widget backgroundTile(BuildContext context, int i, OpenProject open) => _tile(
      child: SizedBox.expand(
        child: ClipRect(
          child: CustomPaint(
            painter: AdBackdropPainter(i, Color(adBackgrounds[i].$2),
                Color(adBackgrounds[i].$3)),
          ),
        ),
      ),
      name: adBackgrounds[i].$1,
      id: 'b:$i',
      onTap: () => openBackground(context, i, open),
    );

Widget elementTile((String, String, String) e, OpenProject open) => _tile(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: AspectRatio(
          aspectRatio: 1,
          child: CustomPaint(painter: ShapePainter(e.$1, _ink, true, 6)),
        ),
      ),
      name: e.$2,
      id: 's:${e.$1}',
      onTap: () => openShape(e.$1, open),
    );

// ───── شاشة المكتبة ─────

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({
    super.key,
    required this.templates,
    required this.onOpen,
    required this.onBlank,
    this.section = 'all',
    this.onPaper,
  });

  final void Function(PaperTemplate)? onPaper;

  final List<Template> templates;
  final OpenProject onOpen;
  final void Function(String section) onBlank;
  final String section;

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _store = LibraryStore.instance;
  String _kind = 'templates';
  late String _section = widget.section;
  String _group = 'الكل';
  String _query = '';
  String _sort = 'default';
  String _shape = 'all';
  bool _favoritesOnly = false;

  @override
  void initState() {
    super.initState();
    _store.addListener(_refresh);
  }

  @override
  void dispose() {
    _store.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  List<T> _arrange<T>(
      List<T> list, String Function(T) id, String Function(T) name) {
    final out = [
      for (final x in list)
        if (!_favoritesOnly || _store.favorites.contains(id(x))) x,
    ];
    if (_sort == 'name') {
      out.sort((a, b) => name(a).compareTo(name(b)));
    } else if (_sort == 'used') {
      out.sort((a, b) =>
          (_store.uses[id(b)] ?? 0).compareTo(_store.uses[id(a)] ?? 0));
    }
    return out;
  }

  bool _fits(Template t) {
    final w = t.preview.w, h = t.preview.h;
    return switch (_shape) {
      'tall' => h > w,
      'wide' => w > h,
      'square' => w == h,
      _ => true,
    };
  }

  Widget _chips(List<(String, String)> options, String selected,
          void Function(String) pick) =>
      SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          children: [
            for (final o in options)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: ChoiceChip(
                  label: Text(o.$2),
                  selected: selected == o.$1,
                  onSelected: (_) => setState(() => pick(o.$1)),
                ),
              ),
          ],
        ),
      );

  Widget _menu(String value, Map<String, String> options,
          void Function(String) pick) =>
      DropdownButton<String>(
        value: value,
        underline: const SizedBox(),
        style: _text(13),
        items: [
          for (final o in options.entries)
            DropdownMenuItem(value: o.key, child: Text(o.value)),
        ],
        onChanged: (v) => setState(() => pick(v!)),
      );

  List<Widget> _rows(List<Widget> items, int columns, double? height) => [
        for (var i = 0; i < items.length; i += columns)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: SizedBox(
              height: height,
              child: Row(
                crossAxisAlignment: height == null
                    ? CrossAxisAlignment.start
                    : CrossAxisAlignment.stretch,
                children: [
                  for (var j = 0; j < columns; j++) ...[
                    if (j > 0) const SizedBox(width: 10),
                    Expanded(
                      child: i + j < items.length
                          ? items[i + j]
                          : const SizedBox(),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ];

  List<PaperTemplate> get _papers {
    if (widget.onPaper == null ||
        (_section != 'all' && _section != 'papers') ||
        (_shape != 'all' && _shape != 'tall')) {
      return const [];
    }
    return _arrange(
        [
          for (final t in paperTemplates)
            if (matchesQuery(_query, [t.name, 'صحف مجلات قالب'])) t,
        ],
        (t) => 'p:${t.name}',
        (t) => t.name);
  }

  Widget _rowTitle(String label, int count, String section) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _text(16)),
            ),
            TextButton(
              onPressed: () => setState(() => _section = section),
              child: Text('عرض الكل ($count)', style: _text(12, _purple)),
            ),
          ],
        ),
      );

  // صف أفقي لكل قسم، مع زر عرض الكل
  List<Widget> _sectionRows() => [
        if (widget.onPaper != null) ...[
          _rowTitle('الصحف والمجلات', paperTemplates.length, 'papers'),
          SizedBox(
            height: 190,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                for (final t in paperTemplates)
                  Container(
                    width: 125,
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    child: paperTile(t, widget.onPaper!, fixed: true),
                  ),
              ],
            ),
          ),
        ],
        for (final s in librarySections)
          if (templatesOf(widget.templates, s.id).isNotEmpty) ...[
            _rowTitle(s.label, templatesOf(widget.templates, s.id).length, s.id),
            SizedBox(
              height: 180,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (final t in templatesOf(widget.templates, s.id))
                    Container(
                      width: (140 * t.preview.w / t.preview.h)
                          .clamp(110.0, 230.0),
                      margin: const EdgeInsets.symmetric(horizontal: 5),
                      child: templateTile(t, widget.onOpen, fixed: true),
                    ),
                ],
              ),
            ),
          ],
      ];

  @override
  Widget build(BuildContext context) {
    final List<Widget> items;
    var columns = 2;
    double? height;
    switch (_kind) {
      case 'backgrounds':
        columns = 3;
        height = 150;
        items = [
          for (final i in _arrange(searchBackgrounds(_query),
              (i) => 'b:$i', (i) => adBackgrounds[i].$1))
            backgroundTile(context, i, widget.onOpen),
        ];
      case 'elements':
        columns = 4;
        height = 100;
        final found = searchElements(_query)
            .where((e) => _group == 'الكل' || e.$3 == _group)
            .toList();
        items = [
          for (final e
              in _arrange(found, (e) => 's:${e.$1}', (e) => e.$2))
            elementTile(e, widget.onOpen),
        ];
      default:
        final found = templatesOf(widget.templates, _section)
            .where((t) => templateMatches(t, _query) && _fits(t))
            .toList();
        items = [
          for (final t in _papers) paperTile(t, widget.onPaper!),
          for (final t
              in _arrange(found, (t) => 't:${t.name}', (t) => t.name))
            templateTile(t, widget.onOpen),
        ];
    }

    final grouped = _kind == 'templates' &&
        _section == 'all' &&
        _query.isEmpty &&
        !_favoritesOnly &&
        _sort == 'default' &&
        _shape == 'all';
    final head = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Text('المكتبة', style: _text(22)),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: TextField(
          onChanged: (v) => setState(() => _query = v.trim()),
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: Pal.surface,
            prefixIcon: const Icon(Icons.search),
            hintText: 'ابحث بالاسم أو النوع...',
            border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(18)),
          ),
        ),
      ),
      _chips([
        (
          'templates',
          'القوالب (${widget.templates.length + (widget.onPaper == null ? 0 : paperTemplates.length)})'
        ),
        ('backgrounds', 'الخلفيات (${adBackgrounds.length})'),
        ('elements', 'العناصر (${allElements.length})'),
      ], _kind, (v) => _kind = v),
      if (_kind == 'templates')
        _chips([
          ('all', 'كل الأقسام'),
          for (final s in librarySections)
            (
              s.id,
              '${s.label} (${templatesOf(widget.templates, s.id).length + (s.id == 'papers' && widget.onPaper != null ? paperTemplates.length : 0)})'
            ),
        ], _section, (v) => _section = v),
      if (_kind == 'elements')
        _chips([
          ('الكل', 'الكل'),
          for (final g in shapeGroups.keys) (g, g),
        ], _group, (v) => _group = v),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            FilterChip(
              label: const Text('المفضلة'),
              selected: _favoritesOnly,
              onSelected: (v) => setState(() => _favoritesOnly = v),
            ),
            _menu(
                _sort,
                const {
                  'default': 'الترتيب الأصلي',
                  'name': 'حسب الاسم',
                  'used': 'الأكثر استخداماً',
                },
                (v) => _sort = v),
            if (_kind == 'templates')
              _menu(
                  _shape,
                  const {
                    'all': 'كل الاتجاهات',
                    'tall': 'طولي',
                    'wide': 'عرضي',
                    'square': 'مربع',
                  },
                  (v) => _shape = v),
            Text('${items.length} نتيجة', style: _text(12, _purple)),
          ],
        ),
      ),
      if (_kind == 'templates' && _section != 'all')
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: OutlinedButton.icon(
            onPressed: () => widget.onBlank(_section),
            icon: const Icon(Icons.add),
            label: const Text('تصميم فارغ في هذا القسم'),
          ),
        ),
      if (items.isEmpty)
        Padding(
          padding: const EdgeInsets.all(30),
          child: Center(child: Text('لا توجد نتائج هنا', style: _text(14))),
        ),
    ];
    final all = [
      ...head,
      if (grouped) ..._sectionRows() else ..._rows(items, columns, height),
    ];
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 90),
      itemCount: all.length,
      itemBuilder: (_, i) => all[i],
    );
  }
}
