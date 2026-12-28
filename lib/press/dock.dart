import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../newspaper_model.dart';
import '../shapes.dart';
import '../story/controls.dart';
import 'perspective.dart';

// لوحات أدوات العنصر المحدد أسفل صفحة الصحيفة

const dockTools = <(String, String, IconData)>[
  ('opacity', 'الشفافية', Icons.opacity),
  ('persp', 'المنظور', Icons.crop_rotate),
  ('position', 'الموضع', Icons.open_with),
  ('stroke', 'الحدود', Icons.crop_square),
  ('color', 'الألوان', Icons.palette),
  ('cut', 'القص', Icons.content_cut),
];

// ما تحتاجه اللوحات من المحرر
class DockHost {
  const DockHost({
    required this.doc,
    required this.element,
    required this.edit,
    required this.close,
    required this.eyedropper,
    required this.duplicate,
    required this.delete,
    required this.order,
    required this.zoomView,
    required this.cropImage,
    required this.straighten,
    required this.reset,
  });
  final NewsDoc doc;
  final Json element;
  // الوسم يجمع تغييرات السحب الواحد في خطوة تراجع واحدة
  final void Function(String tag, VoidCallback change) edit;
  final VoidCallback close, duplicate, delete, reset;
  final Future<int?> Function() eyedropper;
  final ValueChanged<String> order; // front, up, down, back
  final ValueChanged<double> zoomView;
  final VoidCallback cropImage, straighten;
}

class DockPanel extends StatefulWidget {
  const DockPanel({super.key, required this.tool, required this.host});
  final String tool;
  final DockHost host;

  @override
  State<DockPanel> createState() => _DockPanelState();
}

class _DockPanelState extends State<DockPanel> {
  static const favouritesKey = 'fav_colors';
  String _tab = 'move';
  String _target = 'color';
  double _step = 1; // مم
  List<int> _favourites = const [];

  DockHost get host => widget.host;
  Json get e => host.element;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      setState(() => _favourites = [
            for (final c in prefs.getStringList(favouritesKey) ?? const [])
              int.parse(c)
          ]);
    });
  }

  void _set(String key, Object? value, [String? tag]) => host.edit(
      tag ?? key, () => value == null ? e.remove(key) : e[key] = value);

  Widget _chips(Map<String, String> items, String current,
          ValueChanged<String> pick, String name) =>
      SizedBox(
        height: 36,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          children: [
            for (final item in items.entries)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: ChoiceChip(
                  key: ValueKey('dock-$name-${item.key}'),
                  visualDensity: VisualDensity.compact,
                  label: Text(item.value, style: const TextStyle(fontSize: 11)),
                  selected: current == item.key,
                  onSelected: (_) => pick(item.key),
                ),
              ),
          ],
        ),
      );

  Widget _bar(String key, String label, IconData icon, double min, double max,
          {double other = 0, double step = 1, String Function(double)? show}) =>
      ValueBar(
        key: ValueKey('dock-bar-$key'),
        icon: icon,
        label: label,
        value: num_(e, key, other),
        min: min,
        max: max,
        step: step,
        show: show?.call(num_(e, key, other)),
        onChanged: (v) => _set(key, v),
      );

  Widget _icon(String key, IconData icon, String tip, VoidCallback onTap) =>
      IconButton(
          key: ValueKey('dock-$key'),
          tooltip: tip,
          visualDensity: VisualDensity.compact,
          onPressed: onTap,
          icon: Icon(icon, color: const Color(0xFF8FB8FF)));

  // ───── الشفافية ─────

  Widget _opacity() {
    final value = (num_(e, 'opacity', 1) * 100).round();
    return ListView(padding: EdgeInsets.zero, children: [
      Center(
          child: Text('$value%',
              key: const ValueKey('dock-opacity-value'),
              style: const TextStyle(fontSize: 22))),
      _bar('opacity', 'الشفافية', Icons.opacity, 0, 1,
          other: 1, step: 0.01, show: (v) => '${(v * 100).round()}%'),
      _chips({for (var i = 0; i <= 100; i += 10) '$i': '$i%'}, '$value',
          (v) => _set('opacity', int.parse(v) / 100), 'opacity'),
    ]);
  }

  // ───── المنظور ─────

  Widget _perspective() => ListView(padding: EdgeInsets.zero, children: [
        const Center(
            child: Text('اسحب الدوائر الأربع على الصفحة، أو اختر شكلاً',
                style: TextStyle(fontSize: 12))),
        const SizedBox(height: 6),
        PickRow([
          for (final (i, p) in perspectivePresets.entries.indexed)
            PickTile(
              key: ValueKey('dock-persp-$i'),
              label: p.key,
              preview: CustomPaint(
                  size: const Size(30, 24), painter: _QuadIcon(p.value)),
              onTap: () => _set('persp', List<double>.of(p.value), 'preset$i'),
            ),
          PickTile(
            key: const ValueKey('dock-persp-reset'),
            label: 'RESET',
            icon: Icons.restart_alt,
            onTap: () => _set('persp', null, 'persp-reset'),
          ),
          if (e['type'] == 'image')
            PickTile(
              key: const ValueKey('dock-straighten'),
              label: 'تصحيح ميل',
              icon: Icons.document_scanner,
              onTap: host.straighten,
            ),
        ]),
      ]);

  // ───── الموضع ─────

  double get _stepPt => _step * ptPerMm;

  void _move(double dx, double dy) => host.edit('move', () {
        e['x'] = num_(e, 'x') + dx * _stepPt;
        e['y'] = num_(e, 'y') + dy * _stepPt;
      });

  void _align(String how) => host.edit('align$how', () {
        final doc = host.doc;
        final w = num_(e, 'w'), h = num_(e, 'h');
        switch (how) {
          case 'right':
            e['x'] = doc.w - pageMargin - w;
          case 'center':
            e['x'] = (doc.w - w) / 2;
          case 'left':
            e['x'] = pageMargin;
          case 'top':
            e['y'] = pageMargin;
          case 'middle':
            e['y'] = (doc.h - h) / 2;
          case 'bottom':
            e['y'] = doc.h - pageMargin - h;
        }
      });

  // المقاس من المركز
  void _scale(double k) => host.edit('scale', () {
        beginTransform(e);
        final w = num_(e, 'w'), h = num_(e, 'h');
        final nw = (w * k).clamp(minSide, 3000.0).toDouble();
        final real = nw / w;
        e['x'] = num_(e, 'x') + (w - nw) / 2;
        e['y'] = num_(e, 'y') + (h - h * real) / 2;
        e['w'] = nw;
        e['h'] = h * real;
        if (e['type'] == 'text') {
          e['size'] = (num_(e, 'size', 14) * real).clamp(4.0, 300.0).toDouble();
        }
      });

  Widget _coordinate(String key, String label) {
    final mm = (num_(e, key) / ptPerMm * 10).round() / 10;
    return SizedBox(
      width: 120,
      child: TextFormField(
        key: ValueKey('dock-$key-$mm-${identityHashCode(e)}'),
        initialValue: '$mm',
        keyboardType:
            const TextInputType.numberWithOptions(decimal: true, signed: true),
        textDirection: TextDirection.ltr,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
            isDense: true, labelText: label, border: const OutlineInputBorder()),
        onFieldSubmitted: (v) {
          final n = double.tryParse(v.replaceAll(',', '.'));
          if (n != null) _set(key, n * ptPerMm, 'type$key');
        },
      ),
    );
  }

  Widget _position() {
    final body = switch (_tab) {
      'move' => [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _icon('move-left', Icons.keyboard_arrow_left, 'يسار',
                () => _move(-1, 0)),
            Column(mainAxisSize: MainAxisSize.min, children: [
              _icon('move-up', Icons.keyboard_arrow_up, 'أعلى',
                  () => _move(0, -1)),
              _icon('move-down', Icons.keyboard_arrow_down, 'أسفل',
                  () => _move(0, 1)),
            ]),
            _icon('move-right', Icons.keyboard_arrow_right, 'يمين',
                () => _move(1, 0)),
          ]),
          _chips(const {'0.5': '0.5 مم', '1': '1 مم', '5': '5 مم', '10': '10 مم'},
              _step == 0.5 ? '0.5' : '${_step.round()}',
              (v) => setState(() => _step = double.parse(v)), 'step'),
          Wrap(alignment: WrapAlignment.center, children: [
            _icon('align-right', Icons.align_horizontal_right, 'محاذاة يمين',
                () => _align('right')),
            _icon('align-center', Icons.align_horizontal_center, 'وسط أفقي',
                () => _align('center')),
            _icon('align-left', Icons.align_horizontal_left, 'محاذاة يسار',
                () => _align('left')),
            _icon('align-top', Icons.align_vertical_top, 'محاذاة أعلى',
                () => _align('top')),
            _icon('align-middle', Icons.align_vertical_center, 'وسط رأسي',
                () => _align('middle')),
            _icon('align-bottom', Icons.align_vertical_bottom, 'محاذاة أسفل',
                () => _align('bottom')),
          ]),
          const SizedBox(height: 8),
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _coordinate('x', 'X (مم)'),
            _coordinate('y', 'Y (مم)'),
          ]),
        ],
      'rotate' => [
          _bar('angle', 'الزاوية', Icons.rotate_right, -180, 360,
              show: (v) => '${v.round()}°'),
          _chips(const {
            '-90': '−90°',
            '-15': '−15°',
            '-1': '−1°',
            '0': 'صفر',
            '1': '+1°',
            '15': '+15°',
            '90': '+90°',
          }, '', (v) {
            final by = double.parse(v);
            _set('angle', by == 0 ? 0.0 : (num_(e, 'angle') + by) % 360,
                'turn$v');
          }, 'turn'),
        ],
      'zoom' => [
          const Center(child: Text('حجم العنصر')),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _icon('smaller', Icons.remove_circle_outline, 'تصغير',
                () => _scale(1 / 1.05)),
            Text(
                '${(num_(e, 'w') / ptPerMm).round()} × ${(num_(e, 'h') / ptPerMm).round()} مم',
                textDirection: TextDirection.rtl),
            _icon('bigger', Icons.add_circle_outline, 'تكبير',
                () => _scale(1.05)),
          ]),
          const Center(child: Text('تكبير العرض')),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _icon('view-out', Icons.zoom_out, 'إبعاد',
                () => host.zoomView(1 / 1.25)),
            _icon('view-fit', Icons.fit_screen, 'الصفحة كاملة',
                () => host.zoomView(0)),
            _icon('view-in', Icons.zoom_in, 'تقريب', () => host.zoomView(1.25)),
          ]),
        ],
      _ => [
          PickRow([
            for (final (key, label, icon) in const [
              ('front', 'للمقدمة', Icons.flip_to_front),
              ('up', 'للأمام', Icons.arrow_upward),
              ('down', 'للخلف', Icons.arrow_downward),
              ('back', 'للمؤخرة', Icons.flip_to_back),
            ])
              PickTile(
                  key: ValueKey('dock-order-$key'),
                  label: label,
                  icon: icon,
                  onTap: () => host.order(key)),
          ]),
          PickRow([
            PickTile(
                key: const ValueKey('dock-duplicate'),
                label: 'نسخ',
                icon: Icons.copy,
                onTap: host.duplicate),
            PickTile(
                key: const ValueKey('dock-flipx'),
                label: 'قلب أفقي',
                icon: Icons.flip,
                onTap: () => _set('flipX', e['flipX'] != true, 'flipX')),
            PickTile(
                key: const ValueKey('dock-flipy'),
                label: 'قلب رأسي',
                icon: Icons.swap_vert,
                onTap: () => _set('flipY', e['flipY'] != true, 'flipY')),
            PickTile(
                key: const ValueKey('dock-lock'),
                label: e['locked'] == true ? 'فك القفل' : 'قفل',
                icon: e['locked'] == true ? Icons.lock : Icons.lock_open,
                onTap: () => _set('locked', e['locked'] != true, 'lock')),
            PickTile(
                key: const ValueKey('dock-delete'),
                label: 'حذف',
                icon: Icons.delete,
                onTap: host.delete),
          ]),
        ],
    };
    return Column(children: [
      _chips(const {
        'move': 'تحريك',
        'rotate': 'تدوير',
        'zoom': 'تكبير',
        'order': 'الطبقات',
      }, _tab, (v) => setState(() => _tab = v), 'tab'),
      Expanded(child: ListView(padding: EdgeInsets.zero, children: body)),
    ]);
  }

  // ───── الحدود ─────

  Widget _stroke() => ListView(padding: EdgeInsets.zero, children: [
        _bar('border', 'السماكة', Icons.line_weight, 0, 30, step: 0.5),
        _chips(
            const {'solid': 'متصلة', 'dashed': 'متقطعة', 'double': 'مزدوجة'},
            (e['borderStyle'] ?? 'solid') as String,
            (v) => host.edit('style$v', () {
                  e['borderStyle'] = v;
                  if (num_(e, 'border') <= 0) e['border'] = 3.0;
                }),
            'line'),
        Swatches(
          current: (e['borderColor'] ?? 0xFF000000) as int,
          onPick: (c) => host.edit('borderColor', () {
            e['borderColor'] = c;
            if (num_(e, 'border') <= 0) e['border'] = 3.0;
          }),
        ),
        _bar('radius', 'استدارة', Icons.rounded_corner, 0, 80),
        _bar('innerShadow', 'ظل داخلي', Icons.filter_center_focus, 0, 30),
        SwitchListTile(
          key: const ValueKey('dock-outer-shadow'),
          dense: true,
          title: const Text('ظل خارجي'),
          value: e['shadowOn'] == true,
          onChanged: (v) => _set('shadowOn', v),
        ),
        if (e['shadowOn'] == true) ...[
          _bar('shadowBlur', 'نعومته', Icons.blur_on, 0, 40, other: 6),
          _bar('shadowDist', 'بعده', Icons.straighten, 0, 40, other: 10),
          _bar('shadowAngle', 'اتجاهه', Icons.explore, 0, 360,
              other: 45, show: (v) => '${v.round()}°'),
          _bar('shadowOpacity', 'قوته', Icons.opacity, 0, 1,
              other: 0.45, step: 0.05, show: (v) => '${(v * 100).round()}%'),
        ],
      ]);

  // ───── الألوان ─────

  Map<String, String> get _targets => switch (e['type']) {
        'text' => {'color': 'النص', 'bg': 'خلفية النص'},
        'image' => {'tint': 'صبغة الصورة'},
        'clipping' => {'color': 'لون التمييز', 'paper': 'لون الورق'},
        'backdrop' => {'color': 'الأساسي', 'color2': 'الثاني'},
        _ => {'color': 'لون العنصر'},
      };

  void _paint(String target, int color) => host.edit('paint$target', () {
        e[target] = color;
        if (target == 'color') {
          e.remove('gradient');
          e.remove('accentBlend');
          e.remove('accentImage');
        }
        if (target == 'bg') e.remove('bgGradient');
        if (target == 'paper') e.remove('paperBlend');
      });

  void _blend(String target, List<int>? colors) =>
      host.edit('blend$target', () {
        if (target == 'color' && e['type'] != 'clipping') {
          if (colors == null) {
            e.remove('gradient');
            e.remove('color3');
            return;
          }
          e['gradient'] = true;
          e['color'] = colors.first;
          e['color2'] = colors.last;
          colors.length > 2 ? e['color3'] = colors[1] : e.remove('color3');
          return;
        }
        final key = switch (target) {
          'bg' => 'bgGradient',
          'paper' => 'paperBlend',
          _ => 'accentBlend',
        };
        if (colors == null) {
          e.remove(key);
        } else {
          e[key] = key == 'bgGradient'
              ? colors
              : {'colors': colors, 'type': 'linear', 'angle': 45, 'mid': 0.5};
          if (target == 'color') e.remove('accentImage');
        }
      });

  Future<void> _keep(int color) async {
    final next = [color, ..._favourites.where((c) => c != color)]
        .take(20)
        .toList();
    setState(() => _favourites = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(favouritesKey, [for (final c in next) '$c']);
  }

  Widget _color() {
    final targets = _targets;
    final target = targets.containsKey(_target) ? _target : targets.keys.first;
    final current = (e[target] ??
        (target == 'paper' ? 0xFFFFFFFF : e['color'] ?? 0xFF000000)) as int;
    final blends = target == 'color' && e['type'] != 'backdrop' ||
        target == 'bg' ||
        target == 'paper';
    return Column(children: [
      SizedBox(
        height: 36,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          for (final t in targets.entries)
            if (targets.length > 1 || e['type'] == 'image')
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: ChoiceChip(
                  key: ValueKey('dock-target-${t.key}'),
                  visualDensity: VisualDensity.compact,
                  label: Text(t.value, style: const TextStyle(fontSize: 11)),
                  selected: target == t.key,
                  onSelected: (_) => setState(() => _target = t.key),
                ),
              ),
          _icon('eyedropper', Icons.colorize, 'لون من الصورة', () async {
            final c = await host.eyedropper();
            if (c != null) _paint(target, c);
          }),
          _icon('keep', Icons.favorite_border, 'حفظ في المفضلة',
              () => _keep(current)),
          if (e['type'] == 'image')
            _icon('untint', Icons.format_color_reset, 'بدون صبغة',
                () => _set('tint', null)),
          for (final c in _favourites)
            InkWell(
              key: ValueKey('dock-fav-$c'),
              onTap: () => _paint(target, c),
              child: Container(
                width: 28,
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                    color: Color(c),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.amber)),
              ),
            ),
        ]),
      ),
      if (target == 'tint' && e['tint'] != null)
        _bar('tintAmount', 'قوة الصبغة', Icons.tune, 0, 1,
            other: 0.4, step: 0.05, show: (v) => '${(v * 100).round()}%'),
      Expanded(
        child: ColorPanel(
          key: ValueKey('dock-colors-$target'),
          color: current,
          onColor: (c) => _paint(target, c),
          onBlend: blends ? (colors) => _blend(target, colors) : null,
        ),
      ),
    ]);
  }

  // ───── القص ─────

  Widget _cut() => ListView(padding: EdgeInsets.zero, children: [
        if (e['type'] == 'image')
          Center(
            child: FilledButton.icon(
              key: const ValueKey('dock-free-crop'),
              onPressed: host.cropImage,
              icon: const Icon(Icons.crop),
              label: const Text('قص حر من استوديو الصور'),
            ),
          ),
        const SizedBox(height: 6),
        PickRow([
          PickTile(
              key: const ValueKey('dock-shape-none'),
              label: 'بدون',
              icon: Icons.block,
              on: e['clipShape'] == null,
              onTap: () => _set('clipShape', null)),
          for (final shape in const [
            'circle', 'rounded', 'triangle', 'diamond', 'hexagon', 'star', //
            'heart', 'arch', 'shield', 'bubble',
          ])
            PickTile(
              key: ValueKey('dock-shape-$shape'),
              label: shapeGroups.values
                  .firstWhere((g) => g.containsKey(shape))[shape]!,
              on: e['clipShape'] == shape,
              preview: CustomPaint(
                  size: const Size.square(26), painter: _ShapeIcon(shape)),
              onTap: () => _set('clipShape', shape),
            ),
          PickTile(
              key: const ValueKey('dock-shape-all'),
              label: 'كل الأشكال',
              icon: Icons.grid_view,
              onTap: () async {
                final shape = await pickShape(context);
                if (shape != null && mounted) _set('clipShape', shape);
              }),
        ]),
        Center(
          child: TextButton.icon(
            key: const ValueKey('dock-reset'),
            onPressed: host.reset,
            icon: const Icon(Icons.restart_alt),
            label: const Text('إعادة العنصر لأصله'),
          ),
        ),
      ]);

  @override
  Widget build(BuildContext context) => Theme(
        data: ThemeData(
            brightness: Brightness.dark,
            fontFamily: 'Cairo',
            colorSchemeSeed: activeColor),
        child: Material(
          color: panelColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          child: Column(children: [
            SizedBox(
              height: 34,
              child: Row(children: [
                IconButton(
                  key: const ValueKey('dock-back'),
                  tooltip: 'رجوع',
                  padding: EdgeInsets.zero,
                  onPressed: host.close,
                  icon: const Icon(Icons.arrow_back),
                ),
                Text(dockTools.firstWhere((t) => t.$1 == widget.tool).$2,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
                const Spacer(),
                TextButton(
                  key: const ValueKey('dock-reset-all'),
                  onPressed: host.reset,
                  child: const Text('إعادة الأصل',
                      style: TextStyle(fontSize: 11)),
                ),
              ]),
            ),
            Expanded(
              child: switch (widget.tool) {
                'opacity' => _opacity(),
                'persp' => _perspective(),
                'position' => _position(),
                'stroke' => _stroke(),
                'color' => _color(),
                _ => _cut(),
              },
            ),
          ]),
        ),
      );
}

class _QuadIcon extends CustomPainter {
  const _QuadIcon(this.p);
  final List<double> p;

  @override
  void paint(Canvas canvas, Size size) {
    final quad = quadOf(p, size.width, size.height);
    canvas.drawPath(
        Path()..addPolygon(quad, true),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Colors.white);
    for (final c in quad) {
      canvas.drawCircle(c, 2.5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(_QuadIcon old) => old.p != p;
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
