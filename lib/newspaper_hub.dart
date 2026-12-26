import 'dart:io';
import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background_manager.dart';
import 'home_card.dart';
import 'newspaper_info.dart';
import 'newspaper_model.dart';
import 'newspaper_studio.dart';
import 'paper_templates.dart';
import 'template_io.dart';

// واجهة قسم الصحيفة والمجلات

const _blue = Color(0xFF0F52D9);
const _navy = Color(0xFF0B2A6F);
const _bg = Color(0xFFF1F5FD);
const _docs = 'paper_doc_';
const _times = 'paper_time_';

Widget _light(Widget child) => Theme(
      data: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _blue),
        useMaterial3: true,
      ),
      child: child,
    );

class NewspaperHub extends StatefulWidget {
  const NewspaperHub({super.key});

  @override
  State<NewspaperHub> createState() => _NewspaperHubState();
}

class _NewspaperHubState extends State<NewspaperHub> {
  SharedPreferences? _prefs;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _prefs = prefs);
  }

  Future<void> _go(Widget page) async {
    await Navigator.push(
        context, MaterialPageRoute<void>(builder: (_) => page));
    await _reload();
  }

  Future<void> _create(bool magazine) async {
    final doc = await Navigator.push<NewsDoc>(context,
        MaterialPageRoute(builder: (_) => IssueForm(magazine: magazine)));
    if (doc != null && mounted) {
      await _go(NewspaperStudio(template: doc.encode()));
    }
  }

  // المشاريع المحفوظة، الأحدث أولاً
  List<String> get _projects {
    final prefs = _prefs;
    if (prefs == null) return const [];
    int time(String name) => prefs.getInt('$_times$name') ?? 0;
    return [
      for (final k in prefs.getKeys())
        if (k.startsWith(_docs)) k.substring(_docs.length),
    ]..sort((a, b) {
        final byTime = time(b).compareTo(time(a));
        return byTime != 0 ? byTime : a.compareTo(b);
      });
  }

  Future<String?> _askName(String title, String initial) {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, controller.text.trim()),
              child: const Text('موافق')),
        ],
      ),
    );
  }

  void _message(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> _project(String action, String name) async {
    final prefs = _prefs!;
    final data = prefs.getString('$_docs$name')!;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (action == 'copy') {
      var copy = 'نسخة من $name';
      for (var i = 2; prefs.containsKey('$_docs$copy'); i++) {
        copy = 'نسخة $i من $name';
      }
      await prefs.setString('$_docs$copy', data);
      await prefs.setInt('$_times$copy', now);
    } else if (action == 'rename') {
      final next = await _askName('الاسم الجديد', name);
      if (next == null || next.isEmpty || next == name) return;
      if (prefs.containsKey('$_docs$next')) {
        _message('يوجد مشروع بهذا الاسم');
        return;
      }
      await prefs.setString('$_docs$next', data);
      await prefs.setInt('$_times$next', now);
      await prefs.remove('$_docs$name');
      await prefs.remove('$_times$name');
    } else if (action == 'delete') {
      final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('حذف «$name»؟'),
          content: const Text('لا يمكن استرجاع المشروع بعد حذفه'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('إلغاء')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('حذف')),
          ],
        ),
      );
      if (yes != true) return;
      await prefs.remove('$_docs$name');
      await prefs.remove('$_times$name');
    }
    await _reload();
  }

  // صفّا الأيقونات بنفس تصميم الواجهة الرئيسية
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

  List<Widget> _sections(double u) {
    Widget small(String label, IconData icon, int color, int ink,
            VoidCallback onTap) =>
        HomeCard(
            u: u,
            label: label,
            icon: icon,
            colors: [Color(color), Color(color)],
            content: Color(ink),
            arrow: false,
            onTap: onTap);
    Widget item(String label, IconData icon, int a, int b, VoidCallback tap) =>
        HomeCard(
            u: u,
            label: label,
            icon: icon,
            colors: [Color(a), Color(b)],
            onTap: tap);
    return [
      _row(u, 190, [
        (
          100,
          small('صفحة فارغة', Icons.note_add, 0xFFBFDEFF, 0xFF0D47A1,
              () => _go(NewspaperStudio(template: NewsDoc().encode())))
        ),
        (
          100,
          small('متابعة\nآخر عمل', Icons.history, 0xFFFFDDB8, 0xFF9A4A00,
              () => _go(const NewspaperStudio()))
        ),
        (
          245,
          item('صحيفة جديدة', Icons.add_circle, 0xFF1AA7FF, 0xFF4A14D9,
              () => _create(false))
        ),
      ]),
      _row(u, 170, [
        (
          1,
          item('مجلة جديدة', Icons.menu_book, 0xFFB026E8, 0xFF6A11B8,
              () => _create(true))
        ),
        (
          1,
          item('القوالب الجاهزة', Icons.dashboard, 0xFF5BD35B, 0xFF1E9E3A,
              () => _go(const PaperGallery()))
        ),
      ]),
    ];
  }

  Widget _preview(String name) {
    try {
      final doc = NewsDoc()..load(_prefs!.getString('$_docs$name')!);
      return SizedBox(width: 44, height: 60, child: PaperPreview(doc));
    } catch (_) {
      return const SizedBox(
          width: 44, height: 60, child: Icon(Icons.description));
    }
  }

  @override
  Widget build(BuildContext context) {
    final projects = _projects;
    return _light(Builder(
      builder: (context) => Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          title: const Text('الصحيفة والمجلات'),
          backgroundColor: Colors.white,
          foregroundColor: _navy,
        ),
        body: LayoutBuilder(
          builder: (context, box) {
            final u = min(box.maxWidth, 600.0) / 941;
            return ListView(
              padding: const EdgeInsets.symmetric(vertical: 12),
              children: [
                ..._sections(u),
            const SizedBox(height: 14),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text('مشاريعي المحفوظة',
                  style: TextStyle(
                      color: _navy,
                      fontSize: 17,
                      fontWeight: FontWeight.bold)),
            ),
            if (projects.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('لا توجد مشاريع محفوظة بعد',
                    textAlign: TextAlign.center),
              ),
            for (final name in projects)
              Card(
                color: Colors.white,
                margin:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                child: ListTile(
                  leading: _preview(name),
                  title: Text(name),
                  onTap: () => _go(NewspaperStudio(
                      template: _prefs!.getString('$_docs$name'), name: name)),
                  trailing: PopupMenuButton<String>(
                    onSelected: (a) => _project(a, name),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'copy', child: Text('حفظ نسخة')),
                      PopupMenuItem(
                          value: 'rename', child: Text('إعادة تسمية')),
                      PopupMenuItem(value: 'delete', child: Text('حذف')),
                    ],
                  ),
                ),
              ),
              ],
            );
          },
        ),
      ),
    ));
  }
}

class PaperGallery extends StatefulWidget {
  const PaperGallery({super.key});

  @override
  State<PaperGallery> createState() => _PaperGalleryState();
}

class _PaperGalleryState extends State<PaperGallery> {
  static const _own = 'paper_tpl_';
  SharedPreferences? _prefs;
  String _filter = 'all';
  String _query = '';
  String _category = 'كل الأقسام';
  String _region = 'كل الدول';
  List<String> _recent = [];
  // تُبنى معاينات قوالب المستخدم مرة واحدة
  final _mine = <String, NewsDoc>{};
  Set<String> _favorites = {};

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

  Future<void> _favorite(String name) async {
    setState(() => _favorites.contains(name)
        ? _favorites.remove(name)
        : _favorites.add(name));
    await _prefs?.setStringList('paper_favorites', _favorites.toList());
  }

  Future<void> _preview(
      String name, NewsDoc doc, String Function() create, bool own) async {
    final action = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(name),
        content: SizedBox(
          width: 320,
          height: 440,
          child: PaperPreview(doc),
        ),
        actions: [
          if (own)
            TextButton(
                onPressed: () => Navigator.pop(ctx, 'share'),
                child: const Text('تصدير')),
          if (own)
            TextButton(
                onPressed: () => Navigator.pop(ctx, 'delete'),
                child: const Text('حذف القالب')),
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, 'use'),
              child: const Text('استخدام')),
        ],
      ),
    );
    if (!mounted) return;
    if (action == 'share') {
      final folder = await getTemporaryDirectory();
      final file = File('${folder.path}/template_${name.hashCode}.json');
      await file.writeAsString(packTemplate(name, create()));
      await Share.shareXFiles([XFile(file.path)], text: name);
    } else if (action == 'use') {
      _recent = [name, ..._recent.where((n) => n != name)].take(8).toList();
      await _prefs?.setStringList('paper_recent', _recent);
      if (!mounted) return;
      await Navigator.push(
          context,
          MaterialPageRoute<void>(
              builder: (_) => NewspaperStudio(template: create())));
    } else if (action == 'delete') {
      await _prefs?.remove('$_own$name');
      setState(() => _mine.remove(name));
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

  @override
  Widget build(BuildContext context) {
    final categoryOf = {for (final t in paperTemplates) t.name: t.category};
    final regionOf = {for (final t in paperTemplates) t.name: t.region};
    // (الاسم، المعاينة، المحتوى، هل هو من قوالبي)
    final all = <(String, NewsDoc Function(), String Function(), bool)>[
      for (final e in _mine.entries)
        (e.key, () => e.value, () => e.value.encode(), true),
      for (final t in paperTemplates)
        (t.name, () => t.preview, t.create, false),
    ];
    final shown = [
      for (final t in all)
        if (t.$1.contains(_query) &&
            (_category == 'كل الأقسام' ||
                (!t.$4 && categoryOf[t.$1] == _category)) &&
            (_region == 'كل الدول' ||
                (!t.$4 && regionOf[t.$1] == _region)) &&
            (_filter == 'all' ||
                (_filter == 'recent' && _recent.contains(t.$1)) ||
                (_filter == 'mine' && t.$4) ||
                (_filter == 'fav' && _favorites.contains(t.$1))))
          t,
    ];
    return _light(Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: Text('قوالب الصحف والمجلات (${all.length})'),
        actions: [
          IconButton(
              tooltip: 'استيراد قالب',
              icon: const Icon(Icons.file_open),
              onPressed: _import),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: TextField(
              decoration: const InputDecoration(
                  hintText: 'ابحث عن قالب', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => _query = v.trim()),
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final f in const {
                'all': 'الكل',
                'mine': 'قوالبي',
                'fav': 'المفضلة',
                'recent': 'الأخيرة',
              }.entries)
                ChoiceChip(
                  label: Text(f.value),
                  selected: _filter == f.key,
                  onSelected: (_) => setState(() => _filter = f.key),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            alignment: WrapAlignment.center,
            children: [
              for (final r in const ['كل الدول', 'سودانية', 'عربية', 'أجنبية'])
                ChoiceChip(
                  label: Text(r),
                  visualDensity: VisualDensity.compact,
                  selected: _region == r,
                  onSelected: (_) => setState(() => _region = r),
                ),
            ],
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                for (final c in {'كل الأقسام', ...categoryOf.values})
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ChoiceChip(
                      label: Text(c),
                      selected: _category == c,
                      onSelected: (_) => setState(() => _category = c),
                    ),
                  ),
              ],
            ),
          ),
          if (shown.isEmpty)
            Padding(
              padding: const EdgeInsets.all(30),
              child: Text(
                  _query.isNotEmpty ||
                          _category != 'كل الأقسام' ||
                          _region != 'كل الدول'
                      ? 'لا يوجد قالب يطابق البحث'
                      : _filter == 'recent'
                      ? 'القوالب التي تستخدمها تظهر هنا'
                      : _filter == 'mine'
                      ? 'احفظ قالبك من المحرر: المزيد ثم «حفظ كقالب»'
                      : 'اضغط النجمة على أي قالب لإضافته هنا',
                  textAlign: TextAlign.center),
            ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(10),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.62,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10),
              itemCount: shown.length,
              itemBuilder: (context, i) {
                final (name, doc, create, own) = shown[i];
                return Card(
                  color: Colors.white,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _preview(name, doc(), create, own),
                    child: Column(
                      children: [
                        Expanded(child: PaperPreview(doc())),
                        Row(
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8),
                                child: Text(name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                              ),
                            ),
                            IconButton(
                              tooltip: 'المفضلة $name',
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                  _favorites.contains(name)
                                      ? Icons.star
                                      : Icons.star_border,
                                  color: Colors.amber),
                              onPressed: () => _favorite(name),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ));
  }
}

// نموذج بيانات العدد: يرجع مستنداً جديداً، أو البيانات فقط عند التعديل
class IssueForm extends StatefulWidget {
  const IssueForm({super.key, this.magazine = false, this.initial});
  final bool magazine;
  final Json? initial;

  @override
  State<IssueForm> createState() => _IssueFormState();
}

class _IssueFormState extends State<IssueForm> {
  static const _fields = {
    'tagline': 'الشعار النصي (تحت الاسم)',
    'title': 'عنوان العدد',
    'number': 'رقم العدد',
    'chief': 'رئيس التحرير',
    'editor': 'المحرر',
    'designer': 'المصمم',
    'printer': 'المطبعة',
  };

  late final Map<String, TextEditingController> _c = {
    for (final k in [
      'name',
      ..._fields.keys,
      'hijri',
    ])
      k: TextEditingController(text: widget.initial?[k] as String? ?? ''),
  };
  final _customW = TextEditingController(text: '210');
  final _customH = TextEditingController(text: '297');
  final _margin = TextEditingController(text: '8');
  final _safe = TextEditingController(text: '4');
  late DateTime _date =
      DateTime.tryParse(widget.initial?['date'] as String? ?? '') ??
          DateTime.now();
  late String _logo = widget.initial?['logo'] as String? ?? '';
  String _size = 'A4';
  bool _landscape = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (_c['hijri']!.text.isEmpty) _c['hijri']!.text = hijriDate(_date);
  }

  @override
  void dispose() {
    for (final c in [..._c.values, _customW, _customH, _margin, _safe]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
        context: context,
        initialDate: _date,
        firstDate: DateTime(2000),
        lastDate: DateTime(2100));
    if (date == null) return;
    setState(() {
      _date = date;
      _c['hijri']!.text = hijriDate(date);
    });
  }

  Future<void> _pickLogo() async {
    final path = await BackgroundManager.fromGallery();
    if (path != null && mounted) setState(() => _logo = path);
  }

  void _submit() {
    final info = <String, dynamic>{
      for (final e in _c.entries) e.key: e.value.text.trim(),
      'date': _date.toIso8601String().substring(0, 10),
      'logo': _logo,
      'magazine': widget.magazine,
    };
    if ((info['name'] as String).isEmpty) {
      setState(() => _error = 'اكتب الاسم أولاً');
      return;
    }
    if (widget.initial != null) {
      Navigator.pop(context, info);
      return;
    }
    var (w, h) = paperSizes[_size] ??
        (
          double.tryParse(_customW.text) ?? 0,
          double.tryParse(_customH.text) ?? 0
        );
    if (w < 50 || h < 50 || w > 1000 || h > 1000) {
      setState(() => _error = 'المقاس يجب أن يكون بين 50 و1000 مليمتر');
      return;
    }
    if (_landscape != (w > h)) {
      final t = w;
      w = h;
      h = t;
    }
    final margin = double.tryParse(_margin.text) ?? -1;
    final safe = double.tryParse(_safe.text) ?? -1;
    if (margin < 0 || safe < 0 || margin + safe > w / 4) {
      setState(() => _error = 'الهوامش غير صالحة');
      return;
    }
    final doc = NewsDoc();
    doc.data
      ..['size'] = _size == 'custom' ? 'مخصص' : _size
      ..['w'] = w * ptPerMm
      ..['h'] = h * ptPerMm
      ..['margin'] = margin * ptPerMm
      ..['safe'] = safe * ptPerMm
      ..['info'] = info;
    (doc.pages.first as List<dynamic>).addAll(buildMasthead(doc, info));
    Navigator.pop(context, doc);
  }

  Widget _field(String key, String label, [TextEditingController? controller]) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextField(
          key: ValueKey('issue-$key'),
          controller: controller ?? _c[key],
          decoration: InputDecoration(
              labelText: label,
              filled: true,
              fillColor: Colors.white,
              border: const OutlineInputBorder()),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final kind = widget.magazine ? 'المجلة' : 'الصحيفة';
    return _light(Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(title: Text('بيانات $kind')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _field('name', 'اسم $kind *'),
            Row(
              children: [
                if (_logo.isNotEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Image.file(File(_logo), width: 48, height: 48),
                  ),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickLogo,
                    icon: const Icon(Icons.image),
                    label: Text(_logo.isEmpty ? 'إضافة شعار' : 'تغيير الشعار'),
                  ),
                ),
                if (_logo.isNotEmpty)
                  IconButton(
                      tooltip: 'حذف الشعار',
                      onPressed: () => setState(() => _logo = ''),
                      icon: const Icon(Icons.delete)),
              ],
            ),
            const SizedBox(height: 8),
            for (final f in _fields.entries) _field(f.key, f.value),
            ListTile(
              tileColor: Colors.white,
              leading: const Icon(Icons.calendar_month),
              title: Text(gregorianDate(_date)),
              subtitle: const Text('اضغط لتغيير التاريخ'),
              onTap: _pickDate,
            ),
            const SizedBox(height: 8),
            _field('hijri', 'التاريخ الهجري (عدّله إن اختلف عن الرؤية)'),
            if (widget.initial == null) ...[
              const Text('المقاس'),
              Wrap(
                spacing: 6,
                children: [
                  for (final s in [...paperSizes.keys, 'custom'])
                    ChoiceChip(
                      label: Text(s == 'custom' ? 'مخصص' : s),
                      selected: _size == s,
                      onSelected: (_) => setState(() => _size = s),
                    ),
                ],
              ),
              if (_size == 'custom') ...[
                const SizedBox(height: 8),
                _field('w', 'العرض (مم)', _customW),
                _field('h', 'الطول (مم)', _customH),
              ],
              const Text('الاتجاه'),
              Wrap(
                spacing: 6,
                children: [
                  ChoiceChip(
                      label: const Text('طولي'),
                      selected: !_landscape,
                      onSelected: (_) => setState(() => _landscape = false)),
                  ChoiceChip(
                      label: const Text('عرضي'),
                      selected: _landscape,
                      onSelected: (_) => setState(() => _landscape = true)),
                ],
              ),
              const SizedBox(height: 8),
              _field('margin', 'الهوامش (مم)', _margin),
              _field('safe', 'المنطقة الآمنة داخل الهوامش (مم)', _safe),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(_error!,
                    style: const TextStyle(color: Colors.red),
                    textAlign: TextAlign.center),
              ),
            FilledButton(
              onPressed: _submit,
              child: Text(widget.initial == null ? 'إنشاء' : 'تحديث الترويسة'),
            ),
          ],
        ),
      ),
    ));
  }
}
