import 'dart:io';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'newspaper_model.dart';
import 'newspaper_studio.dart';
import 'paper_templates.dart';
import 'template_io.dart';
import 'settings/store.dart';
import 'settings/theme.dart';

// معرض القوالب: غلاف يقلب بالإصبع، ورفوف ككشك الصحف، ومعاينة بملء الشاشة

const _blue = Color(0xFF0F52D9);
Color get _navy => Pal.navy;
Color get _bg => Pal.page;
const _night = Color(0xFF0D1220);
const _own = 'paper_tpl_';
const _allCategories = 'كل الأقسام';
const _allRegions = 'كل الدول';

const _shelves = {
  'سودانية': 'صحف سودانية',
  'عربية': 'صحف عربية',
  'أجنبية': 'صحف أجنبية',
  'عامة': 'صفحات ومجلات عامة',
};

// ما يظهر في الغلاف المتحرك
const _featured = [
  'سودانية سياسية - ضفاف النيلين',
  'سعودية رياضية - ملاعب نجد اليوم',
  'سودانية احتفال مدرسي - جرس المدرسة',
  'بريطانية سياسية - Harbour Chronicle',
  'مغربية اجتماعية - دروب الأطلس',
  'إسبانية رياضية - La Grada Dorada',
  'سودانية رياضية - صافرة الملاعب',
  'غلاف مجلة',
];

class GalleryItem {
  GalleryItem(this.name, this.category, this.region, this._doc, this.create,
      {this.own = false});
  final String name, category, region;
  final bool own;
  final NewsDoc Function() _doc;
  final String Function() create;

  NewsDoc get doc => _doc();

  // لون القالب المميز: أول لون غير رمادي فيه
  late final Color accent = () {
    for (final e in doc.items.cast<Json>()) {
      final color = Color((e['color'] ?? 0xFF000000) as int);
      final hsv = HSVColor.fromColor(color);
      if (hsv.saturation > 0.45 && hsv.value > 0.25) return color;
    }
    return _navy;
  }();
}

// ورقة القالب بظل وحواف، وخلفها ورقتان كرزمة جرائد
class _Sheet extends StatelessWidget {
  const _Sheet(this.item, {this.stacked = false});
  final GalleryItem item;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final doc = item.doc;
    Widget paper(Color color, {Widget? child}) => DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x40000000),
                  blurRadius: 10,
                  offset: Offset(0, 5)),
            ],
          ),
          child: child,
        );
    return Center(
      child: AspectRatio(
        aspectRatio: doc.w / doc.h,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (stacked) ...[
              Transform.rotate(
                  angle: -0.05, child: paper(const Color(0xFFD9DCE3))),
              Transform.rotate(
                  angle: 0.035, child: paper(const Color(0xFFEDEFF3))),
            ],
            paper(
              Color(doc.background),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: RepaintBoundary(child: PaperPreview(doc)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Star extends StatelessWidget {
  const _Star(this.name, this.on, this.onTap);
  final String name;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: 'المفضلة $name',
        child: Material(
          color: on ? const Color(0xE60D1220) : const Color(0x990D1220),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 28,
              height: 28,
              child: Icon(on ? Icons.star : Icons.star_border,
                  size: 17, color: Colors.amber),
            ),
          ),
        ),
      );
}

class PaperGallery extends StatefulWidget {
  const PaperGallery({super.key});

  @override
  State<PaperGallery> createState() => _PaperGalleryState();
}

class _PaperGalleryState extends State<PaperGallery> {
  SharedPreferences? _prefs;
  String _filter = 'all';
  String _query = '';
  String _category = _allCategories;
  String _region = _allRegions;
  bool _grid = false;
  List<String> _recent = [];
  // تُبنى معاينات قوالب المستخدم مرة واحدة
  final _mine = <String, NewsDoc>{};
  Set<String> _favorites = {};
  final _cover = PageController(viewportFraction: 0.64, initialPage: 1);

  late final List<GalleryItem> _builtIn = [
    for (final t in paperTemplates)
      GalleryItem(
          t.name, t.category, t.region, () => t.preview, t.create),
  ];

  List<GalleryItem> get _all => [
        for (final e in _mine.entries)
          GalleryItem(e.key, '', '', () => e.value, () => e.value.encode(),
              own: true),
        ..._builtIn,
      ];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      setState(() {
        _prefs = prefs;
        _favorites =
            (prefs.getStringList('paper_favorites') ?? const []).toSet();
        _recent = prefs.getStringList('paper_recent') ?? [];
        for (final k in prefs.getKeys()) {
          if (!k.startsWith(_own)) continue;
          try {
            _mine[k.substring(_own.length)] = NewsDoc()
              ..load(prefs.getString(k)!);
          } catch (_) {
            // قالب تالف لا يمنع فتح البقية
          }
        }
      });
    });
  }

  @override
  void dispose() {
    _cover.dispose();
    super.dispose();
  }

  Future<void> _favorite(String name) async {
    setState(() => _favorites.contains(name)
        ? _favorites.remove(name)
        : _favorites.add(name));
    await _prefs?.setStringList('paper_favorites', _favorites.toList());
  }

  Future<void> _open(List<GalleryItem> list, int index) async {
    final result = await Navigator.push<(GalleryItem, String)>(
      context,
      MaterialPageRoute(
        builder: (_) => TemplateViewer(
            items: list,
            index: index,
            favorites: _favorites,
            onFavorite: _favorite),
      ),
    );
    if (result == null || !mounted) return;
    final (item, action) = result;
    if (action == 'share') {
      final folder = await getTemporaryDirectory();
      final file = File('${folder.path}/template_${item.name.hashCode}.json');
      await file.writeAsString(packTemplate(item.name, item.create()));
      await Share.shareXFiles([XFile(file.path)], text: item.name);
    } else if (action == 'use') {
      _recent =
          [item.name, ..._recent.where((n) => n != item.name)].take(8).toList();
      await _prefs?.setStringList('paper_recent', _recent);
      if (!mounted) return;
      await Navigator.push(
          context,
          MaterialPageRoute<void>(
              builder: (_) => NewspaperStudio(template: item.create())));
    } else if (action == 'delete') {
      await _prefs?.remove('$_own${item.name}');
      setState(() => _mine.remove(item.name));
    }
  }

  Future<void> _import() async {
    final messenger = ScaffoldMessenger.of(context);
    final picked = await FilePicker.platform.pickFiles();
    final path = picked?.files.single.path;
    if (path == null) return;
    try {
      final folder = await getApplicationDocumentsDirectory();
      var (name, doc) =
          unpackTemplate(await File(path).readAsString(), folder);
      // لا يستبدل قالباً موجوداً بنفس الاسم
      while (_mine.containsKey(name)) {
        name = '$name (2)';
      }
      await _prefs?.setString('$_own$name', doc);
      if (!mounted) return;
      setState(() {
        _mine[name] = NewsDoc()..load(doc);
        _filter = 'mine';
      });
      messenger.showSnackBar(SnackBar(content: Text('استُورد القالب: $name')));
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('هذا الملف ليس قالباً صالحاً')));
    }
  }

  bool get _browsing =>
      !_grid &&
      _filter == 'all' &&
      _query.isEmpty &&
      _category == _allCategories &&
      _region == _allRegions;

  List<GalleryItem> get _shown => [
        for (final t in _all)
          if (t.name.contains(_query) &&
              (_category == _allCategories || t.category == _category) &&
              (_region == _allRegions || t.region == _region) &&
              (_filter == 'all' ||
                  (_filter == 'recent' && _recent.contains(t.name)) ||
                  (_filter == 'mine' && t.own) ||
                  (_filter == 'fav' && _favorites.contains(t.name))))
            t,
      ];

  // ───── الغلاف المتحرك ─────

  Widget _hero() {
    final list = [
      for (final name in _featured)
        for (final t in _builtIn)
          if (t.name == name) t,
    ];
    return AnimatedBuilder(
      animation: _cover,
      builder: (context, _) {
        final page = _cover.hasClients && _cover.position.haveDimensions
            ? _cover.page ?? 1
            : 1.0;
        final current = list[page.round().clamp(0, list.length - 1)];
        return AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          margin: const EdgeInsets.fromLTRB(10, 6, 10, 12),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color.lerp(current.accent, _night, 0.35)!, _night],
            ),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 300,
                child: PageView.builder(
                  controller: _cover,
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final away = (page - i).clamp(-1.0, 1.0);
                    return Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..setEntry(3, 2, 0.0012)
                        ..rotateY(away * 0.55)
                        ..scale(1 - away.abs() * 0.16),
                      child: GestureDetector(
                        key: ValueKey('cover-$i'),
                        onTap: () => _open(list, i),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: _Sheet(list[i]),
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(current.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF0B2A6F)),
                icon: const Icon(Icons.visibility, size: 18),
                label: const Text('شاهد القالب'),
                onPressed: () => _open(list, page.round()),
              ),
            ],
          ),
        );
      },
    );
  }

  // ───── الرفوف ─────

  Widget _shelf(String title, List<GalleryItem> list, VoidCallback onAll) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 8, 0),
            child: Row(
              children: [
                Container(
                    width: 5,
                    height: 20,
                    decoration: BoxDecoration(
                        color: list.first.accent,
                        borderRadius: BorderRadius.circular(3))),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title,
                      style: TextStyle(
                          color: _navy,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                ),
                TextButton(
                    onPressed: onAll,
                    child: Text('عرض الكل (${list.length})')),
              ],
            ),
          ),
          SizedBox(
            height: 222,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final item = list[i];
                return SizedBox(
                  width: 138,
                  child: Column(
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: GestureDetector(
                                onTap: () => _open(list, i),
                                child: Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(10, 10, 10, 4),
                                  child: _Sheet(item, stacked: true),
                                ),
                              ),
                            ),
                            PositionedDirectional(
                              top: 4,
                              start: 4,
                              child: _Star(
                                  item.name,
                                  _favorites.contains(item.name),
                                  () => _favorite(item.name)),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(6, 2, 6, 6),
                        child: Text(item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          // حافة الرف
          Container(
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(3),
              gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFCBD5EA), Color(0xFFA9B6D3)]),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 6,
                    offset: Offset(0, 4))
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
      );

  // ───── الشبكة ─────

  Widget _cards(List<GalleryItem> shown) => GridView.builder(
        padding: const EdgeInsets.all(12),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            childAspectRatio: 0.66,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12),
        itemCount: shown.length,
        itemBuilder: (context, i) {
          final item = shown[i];
          return Material(
            color: Color.lerp(item.accent, Colors.white, 0.88),
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _open(shown, i),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 40),
                      child: _Sheet(item),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    right: 8,
                    bottom: 6,
                    child: Text(item.name,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11,
                            height: 1.3,
                            color: _night,
                            fontWeight: FontWeight.bold)),
                  ),
                  PositionedDirectional(
                    top: 6,
                    start: 6,
                    child: _Star(item.name, _favorites.contains(item.name),
                        () => _favorite(item.name)),
                  ),
                ],
              ),
            ),
          );
        },
      );

  Widget _chip(String label, bool selected, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: ChoiceChip(
          label: Text(label),
          visualDensity: VisualDensity.compact,
          showCheckmark: false,
          selected: selected,
          onSelected: (_) => setState(onTap),
        ),
      );

  Widget _regions() => Container(
        height: 36,
        margin: const EdgeInsets.fromLTRB(12, 6, 12, 2),
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
            color: Pal.surface, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            for (final r in [_allRegions, 'سودانية', 'عربية', 'أجنبية'])
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _region = r),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: _region == r ? _blue : Colors.transparent,
                        borderRadius: BorderRadius.circular(17)),
                    child: Text(r,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: _region == r ? Colors.white : _navy)),
                  ),
                ),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final all = _all;
    final shown = _shown;
    final categories = {for (final t in _builtIn) t.category};
    final empty = _query.isNotEmpty ||
            _category != _allCategories ||
            _region != _allRegions
        ? 'لا يوجد قالب يطابق البحث'
        : _filter == 'recent'
            ? 'القوالب التي تستخدمها تظهر هنا'
            : _filter == 'mine'
                ? 'احفظ قالبك من المحرر: المزيد ثم «حفظ كقالب»'
                : 'اضغط النجمة على أي قالب لإضافته هنا';
    return Theme(
      data: appTheme(Pal.dark ? Brightness.dark : Brightness.light, seed: _blue),
      child: Scaffold(
        backgroundColor: AppSettings.instance.background == 'default'
          ? _bg
          : Colors.transparent,
        appBar: AppBar(
          backgroundColor: AppSettings.instance.background == 'default'
          ? _bg
          : Colors.transparent,
          foregroundColor: _navy,
          title: Text('قوالب الصحف والمجلات (${all.length})',
              style: const TextStyle(fontSize: 16)),
          actions: [
            IconButton(
                tooltip: _grid ? 'عرض الرفوف' : 'عرض شبكي',
                icon: Icon(_grid ? Icons.view_carousel : Icons.grid_view),
                onPressed: () => setState(() => _grid = !_grid)),
            IconButton(
                tooltip: 'استيراد قالب',
                icon: const Icon(Icons.file_open),
                onPressed: _import),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: TextField(
                decoration: InputDecoration(
                    hintText: 'ابحث عن قالب',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    filled: true,
                    fillColor: Pal.surface,
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none)),
                onChanged: (v) => setState(() => _query = v.trim()),
              ),
            ),
            _regions(),
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (final f in const {
                    'fav': 'المفضلة',
                    'recent': 'الأخيرة',
                    'mine': 'قوالبي',
                  }.entries)
                    _chip(f.value, _filter == f.key,
                        () => _filter = _filter == f.key ? 'all' : f.key),
                  const VerticalDivider(indent: 8, endIndent: 8),
                  for (final c in [_allCategories, ...categories])
                    _chip(c, _category == c, () => _category = c),
                ],
              ),
            ),
            Expanded(
              child: _browsing
                  ? ListView(
                      children: [
                        if (_mine.isNotEmpty)
                          _shelf(
                              'من تصميمك',
                              [for (final t in all) if (t.own) t],
                              () => setState(() => _filter = 'mine')),
                        _hero(),
                        for (final s in _shelves.entries)
                          _shelf(
                              s.value,
                              [
                                for (final t in _builtIn)
                                  if (t.region == s.key) t
                              ],
                              () => setState(() {
                                    _grid = true;
                                    _region = s.key;
                                  })),
                      ],
                    )
                  : shown.isEmpty
                      ? Center(
                          child: Padding(
                              padding: const EdgeInsets.all(30),
                              child:
                                  Text(empty, textAlign: TextAlign.center)))
                      : _cards(shown),
            ),
          ],
        ),
      ),
    );
  }
}

// ───── المعاينة بملء الشاشة ─────

class TemplateViewer extends StatefulWidget {
  const TemplateViewer({
    super.key,
    required this.items,
    required this.index,
    required this.favorites,
    required this.onFavorite,
  });

  final List<GalleryItem> items;
  final int index;
  final Set<String> favorites;
  final Future<void> Function(String name) onFavorite;

  @override
  State<TemplateViewer> createState() => _TemplateViewerState();
}

class _TemplateViewerState extends State<TemplateViewer> {
  late int _index = widget.index.clamp(0, widget.items.length - 1);
  late final _pages = PageController(initialPage: _index);
  final _zoom = TransformationController();
  bool _zoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    _zoom.dispose();
    super.dispose();
  }

  // نقرتان: تقريب لقراءة الصفحة ثم رجوع
  void _toggleZoom(Size size) => setState(() {
        _zoomed = !_zoomed;
        _zoom.value = _zoomed
            ? (Matrix4.identity()
              ..translate(-size.width * 0.6, -size.height * 0.25)
              ..scale(2.2))
            : Matrix4.identity();
      });

  @override
  Widget build(BuildContext context) {
    final item = widget.items[_index];
    final favorite = widget.favorites.contains(item.name);
    void done(String action) => Navigator.pop(context, (item, action));
    return Scaffold(
      backgroundColor: _night,
      appBar: AppBar(
        backgroundColor: _night,
        foregroundColor: Colors.white,
        title: Text('${_index + 1} من ${widget.items.length}',
            style: const TextStyle(fontSize: 14)),
        actions: [
          IconButton(
            tooltip: 'تفضيل',
            icon: Icon(favorite ? Icons.star : Icons.star_border,
                color: Colors.amber),
            onPressed: () async {
              await widget.onFavorite(item.name);
              if (mounted) setState(() {});
            },
          ),
          if (item.own)
            IconButton(
                tooltip: 'تصدير',
                icon: const Icon(Icons.ios_share),
                onPressed: () => done('share')),
          if (item.own)
            IconButton(
                tooltip: 'حذف القالب',
                icon: const Icon(Icons.delete),
                onPressed: () => done('delete')),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => PageView.builder(
                  controller: _pages,
                  physics: _zoomed
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  itemCount: widget.items.length,
                  onPageChanged: (i) => setState(() {
                    _index = i;
                    _zoomed = false;
                    _zoom.value = Matrix4.identity();
                  }),
                  itemBuilder: (context, i) => GestureDetector(
                    onDoubleTap: () => _toggleZoom(box.biggest),
                    child: InteractiveViewer(
                      transformationController: i == _index ? _zoom : null,
                      maxScale: 5,
                      panEnabled: _zoomed,
                      onInteractionEnd: (_) {
                        final zoomed = _zoom.value.getMaxScaleOnAxis() > 1.05;
                        if (zoomed != _zoomed) {
                          setState(() => _zoomed = zoomed);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: _Sheet(widget.items[i]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Text(item.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold)),
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 8),
              child: Text(
                  [
                    if (item.own) 'من تصميمك' else item.category,
                    if (item.region.isNotEmpty && item.region != 'عامة')
                      item.region,
                    'انقر مرتين للتقريب',
                  ].join('  •  '),
                  style:
                      const TextStyle(color: Colors.white60, fontSize: 11)),
            ),
            SizedBox(
              width: min(MediaQuery.sizeOf(context).width - 32, 420),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: item.accent,
                    foregroundColor: item.accent.computeLuminance() > 0.45
                        ? _night
                        : Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12)),
                icon: const Icon(Icons.edit),
                label: const Text('استخدام'),
                onPressed: () => done('use'),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
