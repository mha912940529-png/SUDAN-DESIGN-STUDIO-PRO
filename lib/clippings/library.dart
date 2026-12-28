import 'package:flutter/material.dart';

import '../background_manager.dart';
import '../element_library.dart';
import '../font_manager.dart';
import '../newspaper_model.dart';
import 'catalog.dart';
import 'painter.dart';

// مكتبة القصاصات: تعيد رقم القالب المختار
Future<int?> pickClipping(BuildContext context) => Navigator.push(context,
    MaterialPageRoute<int>(builder: (_) => const ClippingsLibrary()));

class ClippingsLibrary extends StatefulWidget {
  const ClippingsLibrary({super.key});

  @override
  State<ClippingsLibrary> createState() => _ClippingsLibraryState();
}

class _ClippingsLibraryState extends State<ClippingsLibrary> {
  // التصنيفات ذات التصميم الزخرفي تظهر أولاً
  static final _order = [
    for (var i = 15; i < clipCategories.length; i++) i,
    for (var i = 0; i < 15; i++) i,
  ];
  int _category = _order.first;

  @override
  Widget build(BuildContext context) {
    final list = clipDesigns
        .skip(_category * clipsPerCategory)
        .take(clipsPerCategory)
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('قصاصات صحفية جاهزة')),
      body: Column(
        children: [
          SizedBox(
            height: 50,
            child: ListView(
              key: const ValueKey('clip-categories'),
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                for (final i in _order)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ChoiceChip(
                      label: Text(clipCategories[i].name),
                      selected: _category == i,
                      onSelected: (_) => setState(() => _category = i),
                    ),
                  ),
              ],
            ),
          ),
          Text('${list.length} قالباً'),
          Expanded(
            child: GridView.builder(
              key: ValueKey('clip-grid-$_category'),
              padding: const EdgeInsets.all(8),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent:
                      clipCategories[_category].strip ? 520 : 220,
                  childAspectRatio:
                      clipCategories[_category].strip ? 3 : 0.85,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8),
              itemCount: list.length,
              itemBuilder: (context, i) => InkWell(
                key: ValueKey('clip-${list[i].id}'),
                onTap: () => Navigator.pop(context, list[i].id),
                child: Semantics(
                  label: list[i].name,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF8D93A6),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    padding: const EdgeInsets.all(6),
                    child: Center(
                        child: ClippingThumb(
                            clippingElement(list[i].id, 0, 0, 320))),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ClippingThumb extends StatelessWidget {
  const ClippingThumb(this.element, {super.key});
  final Json element;

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: num_(element, 'w') / num_(element, 'h'),
        child: RepaintBoundary(
            child: CustomPaint(
                size: Size.infinite, painter: ClippingPainter(element))),
      );
}

const _labels = {
  'H': 'العنوان',
  'G': 'اسم الصفحة',
  'U': 'نص الدائرة',
  'S': 'العنوان الفرعي',
  'B': 'نص المتن',
  'K': 'عنوان الشريط',
  'O': 'نص الختم',
  'C': 'تعليق الصورة',
  'A': 'الاسم',
  'D': 'التاريخ',
  'N': 'الرقم',
  'T': 'الجدول (كل سطر: البند|القيمة)',
};

const _inks = [
  0xFFB3261E, 0xFF1A1A1A, 0xFF0B2A6F, 0xFF0F52D9, 0xFF13663A, //
  0xFF0F6C7A, 0xFF53209E, 0xFF7A1630, 0xFFC75A0A, 0xFF9A7410, 0xFFFFD54F,
];
const _papers = [
  0xFFFFFFFF, 0xFFFBF5E6, 0xFFEDEBE4, 0xFFE8D6AC, 0xFFD9C08F, //
  0xFFFDE9E4, 0xFFE8F1FB, 0xFFE9F5E6, 0xFF1C2333,
];

// محتوى القصاصة: النصوص والصورة والألوان والخط. يعيد نسخة معدلة عند الحفظ
class ClippingEditor extends StatefulWidget {
  const ClippingEditor(this.element, {super.key, this.pickPhoto});
  final Json element;
  final Future<String?> Function()? pickPhoto;

  @override
  State<ClippingEditor> createState() => _ClippingEditorState();
}

class _ClippingEditorState extends State<ClippingEditor> {
  late final Json _e = {
    ...widget.element,
    'texts': Map<String, dynamic>.from(
        (widget.element['texts'] ?? const {}) as Map),
  };
  late final ClipDesign _design = clipDesigns[(_e['design'] as num).toInt()];

  Future<void> _photo() async {
    final path = await (widget.pickPhoto ?? BackgroundManager.fromGallery)();
    if (path == null || !mounted) return;
    await ClipPhotos.instance.load(path);
    if (mounted) setState(() => _e['photo'] = path);
  }

  Widget _swatches(String title, String key, List<int> colors, int current) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in colors)
                InkWell(
                  key: ValueKey('clip-$key-$c'),
                  onTap: () => setState(() => _e[key] = c),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: Color(c),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: current == c ? Colors.blue : Colors.grey,
                          width: current == c ? 4 : 1),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final texts = _e['texts'] as Map<String, dynamic>;
    return Scaffold(
      appBar: AppBar(
        title: const Text('تعديل القصاصة'),
        actions: [
          TextButton.icon(
            key: const ValueKey('clip-save'),
            onPressed: () => Navigator.pop(context, _e),
            icon: const Icon(Icons.check),
            label: const Text('تم'),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            height: MediaQuery.sizeOf(context).height * 0.3,
            color: const Color(0xFF8D93A6),
            padding: const EdgeInsets.all(8),
            alignment: Alignment.center,
            child: ClippingThumb(_e),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_design.hasPhoto) ...[
                    if (_design.category.page)
                      const Text('مكان الدائرة: أضف شعارك أو صورتك'),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: _photo,
                            icon: const Icon(Icons.add_photo_alternate),
                            label: Text(_e['photo'] == null
                                ? 'إضافة صورة'
                                : 'تغيير الصورة'),
                          ),
                        ),
                        if (_e['photo'] != null)
                          IconButton(
                            tooltip: 'حذف الصورة',
                            onPressed: () => setState(() => _e.remove('photo')),
                            icon: const Icon(Icons.delete),
                          ),
                      ],
                    ),
                    SwitchListTile(
                      title: const Text('صورة أبيض وأسود'),
                      value: (_e['gray'] ?? _design.look.age) as bool,
                      onChanged: (v) => setState(() => _e['gray'] = v),
                    ),
                  ],
                  for (var i = 0; i < _design.blocks.length; i++)
                    if (_design.sample(i) != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TextFormField(
                          key: ValueKey('clip-text-$i'),
                          initialValue:
                              texts['$i'] as String? ?? _design.sample(i),
                          textDirection: TextDirection.rtl,
                          minLines: 1,
                          maxLines: 6,
                          decoration: InputDecoration(
                              labelText: _labels[_design.blocks[i].kind],
                              border: const OutlineInputBorder()),
                          onChanged: (v) => setState(() => texts['$i'] = v),
                        ),
                      ),
                  const Text('الخط'),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final f in FontManager.all)
                        ChoiceChip(
                          label: Text(f,
                              style: FontManager.style(f, const TextStyle())),
                          selected: (_e['font'] ?? _design.look.font) == f,
                          onSelected: (_) => setState(() => _e['font'] = f),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _swatches('لون التمييز', 'color', _inks, _e['color'] as int),
                  _swatches('لون الورق', 'paper', _papers,
                      (_e['paper'] ?? _design.look.paper) as int),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.save_alt),
                    label: const Text('حفظ PNG شفاف في عناصري'),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      await addElement(await renderClipping(_e));
                      messenger.showSnackBar(const SnackBar(
                          content: Text(
                              'حُفظت القصاصة في مكتبة العناصر: عناصري')));
                    },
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
