import 'package:flutter/material.dart';

import '../background_manager.dart';
import '../photo_studio.dart';
import '../settings/store.dart';
import '../shapes.dart';
import '../story/controls.dart';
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
                      // لون متوسط حتى تظهر القصاصة البيضاء
                  color: Color(Pal.dark ? 0xFF24262B : 0xFFE3E5EE),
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

// أسماء أقسام المحرر وفروعها
const _titles = {
  'texts': 'النصوص',
  'font': 'الخط',
  'accent': 'لون التمييز',
  'paper': 'لون الورق',
  'photo': 'الصورة',
  'fade': 'شفافية القصاصة',
  'accent-colors': 'ألوان التمييز',
  'accent-mix': 'تحكم التراكب',
  'accent-image': 'العنصر بصورة',
  'accent-alpha': 'شفافية التمييز',
  'paper-colors': 'ألوان الورق',
  'paper-mix': 'تحكم التراكب',
  'paper-tint': 'درجة اللون',
  'paper-filter': 'فلترة الورق',
  'photo-shape': 'شكل القص',
  'photo-size': 'الحجم والموضع',
  'photo-alpha': 'شفافية الصورة',
};

const _quickShapes = [
  'rect',
  'rounded',
  'circle',
  'capsule_v',
  'triangle',
  'diamond',
  'hexagon',
  'star',
  'heart',
  'arch',
  'shield',
  'bubble',
];

// محتوى القصاصة وشكلها. يعيد نسخة معدلة عند الحفظ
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
  String? _at; // القسم المفتوح، والفرع بعد الشرطة

  void _back() => setState(() {
        final dash = _at!.indexOf('-');
        _at = dash < 0 ? null : _at!.substring(0, dash);
      });

  void _put(String key, Object? value) => setState(() {
        value == null ? _e.remove(key) : _e[key] = value;
      });

  double _value(String key, [double other = 1]) =>
      ((_e[key] ?? other) as num).toDouble();

  Future<String?> _gallery() async {
    final path = await (widget.pickPhoto ?? BackgroundManager.fromGallery)();
    if (path == null || !mounted) return null;
    await ClipPhotos.instance.load(path);
    return mounted ? path : null;
  }

  Future<void> _photo() async {
    final path = await _gallery();
    if (path == null) return;
    setState(() {
      _e['photo'] = path;
      _e.remove('photoOriginal');
    });
  }

  // القص الكامل من استوديو الصور
  Future<void> _crop() async {
    final original = (_e['photoOriginal'] ?? _e['photo']) as String;
    final result = await Navigator.push<({String path, int w, int h})>(
        context,
        MaterialPageRoute(
            builder: (_) => PhotoStudio(
                path: _e['photo'] as String,
                original: original,
                tab: 'crop')));
    if (result == null || !mounted) return;
    await ClipPhotos.instance.load(result.path);
    if (!mounted) return;
    setState(() {
      _e['photo'] = result.path;
      _e['photoOriginal'] = original;
    });
  }

  Widget _tile(String key, IconData icon, {String? label, VoidCallback? tap}) =>
      PickTile(
        key: ValueKey('clip-sec-$key'),
        label: label ?? _titles[key]!,
        icon: icon,
        width: 100,
        onTap: tap ?? () => setState(() => _at = key),
      );

  Widget _grid(List<Widget> tiles) => SingleChildScrollView(
        padding: const EdgeInsets.all(8),
        child: SizedBox(
          width: double.infinity,
          child: Wrap(alignment: WrapAlignment.center, children: tiles),
        ),
      );

  Widget _scroll(List<Widget> children) => ListView(
      padding: const EdgeInsets.symmetric(vertical: 8), children: children);

  Widget _bar(String key, String label, IconData icon, double min, double max,
          {double other = 1, bool percent = true}) =>
      ValueBar(
        key: ValueKey('clip-bar-$key'),
        icon: icon,
        label: label,
        value: _value(key, other),
        min: min,
        max: max,
        step: percent ? 0.05 : 5,
        show: percent
            ? '${(_value(key, other) * 100).round()}%'
            : '${_value(key, other).round()}',
        onChanged: (v) => _put(key, v),
      );

  Widget _chips(Map<Object, String> items, Object current,
          ValueChanged<Object> pick, String key) =>
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final item in items.entries)
            ChoiceChip(
              key: ValueKey('clip-$key-${item.key}'),
              visualDensity: VisualDensity.compact,
              label: Text(item.value, style: const TextStyle(fontSize: 12)),
              selected: current == item.key,
              onSelected: (_) => pick(item.key),
            ),
        ],
      );

  Widget _mix(String key) {
    final blend = _e[key] as Map?;
    if (blend == null) {
      return const Center(
          child: Padding(
        padding: EdgeInsets.all(16),
        child: Text('اختر ألواناً مركبة أولاً من لوحة الألوان (تبويب «مركبة»)',
            textAlign: TextAlign.center),
      ));
    }
    void change(String field, Object value) =>
        _put(key, <String, dynamic>{...blend.cast<String, dynamic>(), field: value});
    final angle = ((blend['angle'] ?? 45) as num).toDouble();
    final mid = ((blend['mid'] ?? 0.5) as num).toDouble();
    return _scroll([
      _chips(
          const {'linear': 'خطي', 'radial': 'دائري', 'sweep': 'زاوي'},
          (blend['type'] ?? 'linear') as String,
          (v) => change('type', v),
          'mode'),
      ValueBar(
          icon: Icons.rotate_right,
          label: 'الاتجاه',
          value: angle,
          min: 0,
          max: 360,
          step: 15,
          show: '${angle.round()}°',
          onChanged: (v) => change('angle', v)),
      ValueBar(
          icon: Icons.gradient,
          label: 'موضع المزج',
          value: mid,
          min: 0,
          max: 1,
          step: 0.05,
          show: '${(mid * 100).round()}%',
          onChanged: (v) => change('mid', v)),
      Center(
        child: TextButton.icon(
          onPressed: () => change('colors',
              List<dynamic>.from((blend['colors'] as List).reversed)),
          icon: const Icon(Icons.swap_horiz),
          label: const Text('اعكس الألوان'),
        ),
      ),
    ]);
  }

  Widget _colors(String colorKey, String blendKey, int current) => ColorPanel(
        key: ValueKey('clip-panel-$colorKey'),
        color: current,
        onColor: (c) => setState(() {
          _e[colorKey] = c;
          _e.remove(blendKey);
          _e.remove(colorKey == 'color' ? 'accentImage' : 'paperImage');
        }),
        onBlend: (colors) => setState(() {
          if (colors == null) {
            _e.remove(blendKey);
            return;
          }
          final old = (_e[blendKey] as Map?)?.cast<String, dynamic>();
          _e[blendKey] = <String, dynamic>{
            'type': 'linear',
            'angle': 45,
            'mid': 0.5,
            ...?old,
            'colors': colors,
          };
          _e.remove(colorKey == 'color' ? 'accentImage' : 'paperImage');
        }),
      );

  Widget _fonts() => SingleChildScrollView(
        padding: const EdgeInsets.all(8),
        child: LayoutBuilder(builder: (context, box) {
          final current = (_e['font'] ?? _design.look.font) as String;
          return Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (final f in FontManager.all)
                Padding(
                  padding: const EdgeInsets.all(2),
                  child: Material(
                    color: current == f ? activeColor : tileColor,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      key: ValueKey('clip-font-$f'),
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _put('font', f),
                      child: SizedBox(
                        width: (box.maxWidth - 16) / 4,
                        height: 30,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          // الاسم الطويل يصغر ليظهر كاملاً
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(f,
                                style: FontManager.style(
                                    f,
                                    TextStyle(
                                        fontSize: 11,
                                        color: current == f
                                            ? Colors.white
                                            : chromeFg))),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        }),
      );

  Widget _textFields() {
    final texts = _e['texts'] as Map<String, dynamic>;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(children: [
        for (var i = 0; i < _design.blocks.length; i++)
          if (_design.sample(i) != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextFormField(
                key: ValueKey('clip-text-$i'),
                initialValue: texts['$i'] as String? ?? _design.sample(i),
                textDirection: TextDirection.rtl,
                minLines: 1,
                maxLines: 6,
                decoration: InputDecoration(
                    labelText: _labels[_design.blocks[i].kind],
                    border: const OutlineInputBorder()),
                onChanged: (v) => setState(() => texts['$i'] = v),
              ),
            ),
      ]),
    );
  }

  Widget _home() => _grid([
        _tile('texts', Icons.text_fields),
        _tile('font', Icons.font_download),
        _tile('accent', Icons.palette),
        _tile('paper', Icons.description),
        if (_design.hasPhoto) _tile('photo', Icons.image),
        _tile('fade', Icons.opacity),
        _tile('save', Icons.save_alt, label: 'حفظ PNG شفاف', tap: () async {
          final messenger = ScaffoldMessenger.of(context);
          await addElement(await renderClipping(_e));
          messenger.showSnackBar(const SnackBar(
              content: Text('حُفظت القصاصة في مكتبة العناصر: عناصري')));
        }),
      ]);

  Widget _photoHome() {
    final has = _e['photo'] != null;
    return _grid([
      _tile('photo-pick', Icons.photo_library,
          label: has ? 'تغيير الصورة' : 'من الاستديو', tap: _photo),
      if (has) ...[
        _tile('photo-crop', Icons.crop, label: 'قص كامل', tap: _crop),
        _tile('photo-shape', Icons.category),
        _tile('photo-size', Icons.zoom_out_map),
        _tile('photo-alpha', Icons.opacity),
        _tile('photo-gray', Icons.filter_b_and_w,
            label: 'أبيض وأسود',
            tap: () => _put(
                'gray', !((_e['gray'] ?? _design.look.age) as bool))),
        _tile('photo-delete', Icons.delete,
            label: 'حذف الصورة', tap: () => _put('photo', null)),
      ],
      if (_design.category.page)
        const Padding(
            padding: EdgeInsets.all(8),
            child: Text('مكان الدائرة: أضف شعارك أو صورتك')),
    ]);
  }

  Widget _panel() {
    final paper = (_e['paper'] ?? _design.look.paper) as int;
    return switch (_at) {
      null => _home(),
      'texts' => _textFields(),
      'font' => _fonts(),
      'accent' => _grid([
          _tile('accent-colors', Icons.color_lens),
          _tile('accent-mix', Icons.gradient),
          _tile('accent-image', Icons.wallpaper),
          _tile('accent-alpha', Icons.opacity),
        ]),
      'accent-colors' => _colors('color', 'accentBlend', _e['color'] as int),
      'accent-mix' => _mix('accentBlend'),
      'accent-image' => _grid([
          _tile('accent-pick', Icons.add_photo_alternate,
              label: 'اختر صورة', tap: () async {
            final path = await _gallery();
            if (path != null) _put('accentImage', path);
          }),
          if (_e['accentImage'] != null)
            _tile('accent-clear', Icons.format_color_reset,
                label: 'رجوع للون', tap: () => _put('accentImage', null)),
        ]),
      'accent-alpha' => _scroll([
          _bar('accentOpacity', 'الشفافية', Icons.opacity, 0.05, 1),
        ]),
      'paper' => _grid([
          _tile('paper-colors', Icons.color_lens),
          _tile('paper-mix', Icons.gradient),
          _tile('paper-tint', Icons.tonality),
          _tile('paper-filter', Icons.filter_vintage),
        ]),
      'paper-colors' => _colors('paper', 'paperBlend', paper),
      'paper-mix' => _mix('paperBlend'),
      'paper-tint' => _scroll([
          _bar('paperStrength', 'درجة اللون', Icons.tonality, 0.05, 1),
          _bar('paperOpacity', 'شفافية الورق', Icons.opacity, 0, 1),
        ]),
      'paper-filter' => _scroll([
          _chips(paperFilters, (_e['filter'] ?? 'none') as String,
              (v) => _put('filter', v == 'none' ? null : v), 'filter'),
          const SizedBox(height: 8),
          if (_e['filter'] != null)
            _bar('filterAmount', 'قوة الفلتر', Icons.tune, 0.05, 1),
        ]),
      'photo' => _photoHome(),
      'photo-shape' => _grid([
          for (final shape in _quickShapes)
            PickTile(
              key: ValueKey('clip-shape-$shape'),
              label: shapeGroups.values
                  .firstWhere((g) => g.containsKey(shape))[shape]!,
              on: (_e['photoShape'] ?? 'rect') == shape,
              preview: CustomPaint(
                  size: const Size.square(28), painter: _ShapeIcon(shape)),
              onTap: () => _put('photoShape', shape),
            ),
          _tile('shapes-all', Icons.grid_view, label: 'كل الأشكال',
              tap: () async {
            final shape = await pickShape(context);
            if (shape != null && mounted) _put('photoShape', shape);
          }),
        ]),
      'photo-size' => _scroll([
          _bar('photoZoom', 'تكبير', Icons.zoom_in, 0.3, 4),
          _bar('photoW', 'العرض', Icons.swap_horiz, 0.3, 1.5),
          _bar('photoH', 'الارتفاع', Icons.swap_vert, 0.3, 1.5),
          _bar('photoX', 'يمين/يسار', Icons.open_with, -1, 1, other: 0),
          _bar('photoY', 'فوق/تحت', Icons.height, -1, 1, other: 0),
          _bar('photoAngle', 'تدوير', Icons.rotate_right, -180, 180,
              other: 0, percent: false),
          Wrap(alignment: WrapAlignment.center, spacing: 12, children: [
            TextButton.icon(
              onPressed: () => _put('photoFlip', _e['photoFlip'] != true),
              icon: const Icon(Icons.flip),
              label: const Text('قلب'),
            ),
            TextButton.icon(
              onPressed: () => setState(() {
                for (final k in const [
                  'photoZoom', 'photoW', 'photoH', 'photoX', 'photoY', //
                  'photoAngle', 'photoFlip',
                ]) {
                  _e.remove(k);
                }
              }),
              icon: const Icon(Icons.restart_alt),
              label: const Text('إعادة'),
            ),
          ]),
        ]),
      'photo-alpha' => _scroll([
          _bar('photoOpacity', 'الشفافية', Icons.opacity, 0.05, 1),
        ]),
      'fade' => _scroll([
          _chips({
            for (var i = 100; i >= 10; i -= 10) i: '$i%',
          }, (_value('opacity') * 100).round(),
              (v) => _put('opacity', (v as int) / 100), 'fade'),
          const SizedBox(height: 8),
          _bar('opacity', 'الشفافية', Icons.opacity, 0.05, 1),
        ]),
      _ => _home(),
    };
  }

  @override
  Widget build(BuildContext context) => PopScope(
        canPop: _at == null,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _back();
        },
        child: Scaffold(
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
              Expanded(
                flex: 5,
                child: Container(
                  // لون متوسط حتى تظهر القصاصة البيضاء
                  color: Color(Pal.dark ? 0xFF24262B : 0xFFE3E5EE),
                  padding: const EdgeInsets.all(8),
                  alignment: Alignment.center,
                  child: Opacity(
                    opacity: _value('opacity').clamp(0.05, 1),
                    child: ClippingThumb(_e),
                  ),
                ),
              ),
              Expanded(
                flex: 5,
                child: Theme(
                  data: ThemeData(
                      brightness:
                          Pal.dark ? Brightness.dark : Brightness.light,
                      colorSchemeSeed: activeColor),
                  child: Material(
                    color: panelColor,
                    child: Column(children: [
                      if (_at != null)
                        SizedBox(
                          height: 40,
                          child: Row(children: [
                            IconButton(
                              key: const ValueKey('panel-back'),
                              tooltip: 'رجوع',
                              padding: EdgeInsets.zero,
                              onPressed: _back,
                              icon: const Icon(Icons.arrow_back),
                            ),
                            Text(_titles[_at]!,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w800)),
                          ]),
                        ),
                      Expanded(child: _panel()),
                    ]),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class _ShapeIcon extends CustomPainter {
  const _ShapeIcon(this.shape);
  final String shape;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    canvas.drawPath(shapePath(shape, Size.square(side), side * 0.08),
        Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_ShapeIcon old) => old.shape != shape;
}
