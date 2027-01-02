import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../newspaper_model.dart';
import '../settings/store.dart';
import '../shapes.dart';
import '../shadow.dart';
import '../story/controls.dart';
import 'fx.dart';
import 'masks.dart';
import 'paths.dart';
import 'perspective.dart';

// لوحات أدوات العنصر المحدد أسفل صفحة الصحيفة

const dockTools = <(String, String, IconData)>[
  ('mask', 'القناع', Icons.interests),
  ('opacity', 'الشفافية', Icons.opacity),
  ('persp', 'المنظور', Icons.crop_rotate),
  ('position', 'الموضع', Icons.open_with),
  ('stroke', 'الحدود', Icons.crop_square),
  ('color', 'تلوين', Icons.palette),
  ('cut', 'القص', Icons.content_cut),
  ('path', 'المسار', Icons.gesture),
  ('fx', 'تأثيرات', Icons.auto_awesome),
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
    required this.pickImage,
    required this.maskMode,
    required this.setMaskMode,
    required this.node,
    required this.pickNode,
    required this.clipToPath,
    required this.cutout,
  });
  // وضع التحكم على الصفحة: shapes أو nodes أو draw أو image
  final String maskMode;
  final ValueChanged<String> setMaskMode;
  // العقدة المحددة: المسار ثم ترتيبها فيه
  final (int, int)? node;
  final ValueChanged<(int, int)?> pickNode;
  // قص صورة بالمسار المحدد: صورة تحته، أو صورة جديدة
  final ValueChanged<bool> clipToPath;
  final NewsDoc doc;
  final Json element;
  // الوسم يجمع تغييرات السحب الواحد في خطوة تراجع واحدة
  final void Function(String tag, VoidCallback change) edit;
  final VoidCallback close, duplicate, delete, reset;
  final Future<int?> Function() eyedropper;
  final ValueChanged<String> order; // front, up, down, back
  final ValueChanged<double> zoomView;
  final VoidCallback cropImage, straighten, cutout;
  final Future<String?> Function() pickImage;
}

class DockPanel extends StatefulWidget {
  const DockPanel(
      {super.key,
      required this.tool,
      required this.host,
      this.target,
      this.imageMode = false});
  final String tool;
  // فتح لوحة التلوين على هدف معين وعلى صفحة الصورة
  final String? target;
  final bool imageMode;
  final DockHost host;

  @override
  State<DockPanel> createState() => _DockPanelState();
}

class _DockPanelState extends State<DockPanel> {
  static const favouritesKey = 'fav_colors';
  String _tab = 'move';
  String _view = '2d';
  late String _target = widget.target ?? 'color';
  late bool _imageMode = widget.imageMode;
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
          {double other = 0,
          double step = 1,
          String Function(double)? show,
          ValueChanged<double>? change,
          double? value}) =>
      ValueBar(
        key: ValueKey('dock-bar-$key'),
        icon: icon,
        label: label,
        value: value ?? num_(e, key, other),
        min: min,
        max: max,
        step: step,
        show: show?.call(value ?? num_(e, key, other)),
        onChanged: change ?? (v) => _set(key, v),
      );

  Widget _icon(String key, IconData icon, String tip, VoidCallback onTap) =>
      IconButton(
          key: ValueKey('dock-$key'),
          tooltip: tip,
          visualDensity: VisualDensity.compact,
          onPressed: onTap,
          icon: Icon(icon, color: chromeAccent));

  // ───── القناع ─────

  String _group = 'أقواس';

  Map<String, dynamic>? get _maskData =>
      (e['mask'] as Map?)?.cast<String, dynamic>();

  void _shape(String? shape) => host.edit('shape$shape', () {
        e.remove('mask');
        shape == null ? e.remove('clipShape') : e['clipShape'] = shape;
      });

  void _apply(Map<String, dynamic> mask, String tag) => host.edit(tag, () {
        final old = _maskData;
        if (old?['feather'] != null) mask['feather'] = old!['feather'];
        e['mask'] = mask;
        e.remove('clipShape');
        e.remove('radius');
        // النص داخل الشكل: يملأ الشكل كاملاً
        if (e['type'] == 'text') e['auto'] ??= 'size';
      });

  // يعدل نسخة من المسارات ثم يحفظها
  void _paths(String tag, void Function(List<MaskContour>) change) =>
      host.edit(tag, () {
        final mask = _maskData!;
        final paths = contoursOf(mask);
        change(paths);
        e['mask'] = <String, dynamic>{...mask, 'paths': paths};
      });

  // مفاتيح الصورة التي داخل هذا العنصر
  String? get _inside => e['type'] == 'image'
      ? 'img'
      : e['fillImage'] != null
          ? 'fillImage'
          : e['paperImage'] != null
              ? 'paperImage'
              : null;

  Widget _mask() {
    final mode = host.maskMode;
    return Column(children: [
      _chips(const {
        'shapes': 'الأشكال',
        'image': 'الصورة',
        'nodes': 'النقاط',
        'draw': 'ارسم',
      }, mode, (v) {
        if (v == 'nodes' && _maskData == null) {
          // بلا قناع: يبدأ بمستطيل تعدل نقاطه
          _apply(
              maskOf('مستطيل', [polygon([0, 0, 1, 0, 1, 1, 0, 1])]), 'rect');
        }
        host.setMaskMode(v);
      }, 'mask'),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.only(top: 4),
          children: switch (mode) {
            'image' => _inImage(),
            'nodes' => _nodes(),
            'draw' => const [
                Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                      'ارسم الشكل بإصبعك فوق العنصر على الصفحة، '
                      'وعند رفع إصبعك يصير قناعاً. ثم عدّل نقاطه إن أردت.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12)),
                ),
              ],
            _ => _shapes(),
          },
        ),
      ),
    ]);
  }

  List<Widget> _shapes() {
    final mask = _maskData;
    return [
      _chips({for (final g in allMasks.keys) g: g}, _group,
          (v) => setState(() => _group = v), 'group'),
      const SizedBox(height: 4),
      PickRow([
        PickTile(
          key: const ValueKey('dock-mask-none'),
          label: 'بدون',
          icon: Icons.block,
          on: mask == null,
          onTap: () => _set('mask', null, 'mask-none'),
        ),
        for (final (i, m) in allMasks[_group]!.entries.indexed)
          PickTile(
            key: ValueKey('dock-mask-$i'),
            label: m.key,
            on: mask?['name'] == m.key,
            preview: CustomPaint(
                size: const Size(30, 26), painter: MaskIcon(m.key, m.value)),
            onTap: () => _apply(maskOf(m.key, m.value()), 'mask${m.key}'),
          ),
      ]),
      if (mask != null) ...[
        _bar('feather', 'تنعيم الحواف', Icons.blur_circular, 0, 20,
            change: (v) => host.edit(
                'feather', () => e['mask'] = {...mask, 'feather': v}),
            value: ((mask['feather'] ?? 0) as num).toDouble()),
        Center(
          child: FilterChip(
            key: const ValueKey('dock-mask-invert'),
            label: const Text('عكس القناع', style: TextStyle(fontSize: 11)),
            selected: mask['invert'] == true,
            onSelected: (v) => host.edit(
                'invert', () => e['mask'] = {...mask, 'invert': v}),
          ),
        ),
      ],
    ];
  }

  List<Widget> _inImage() {
    final key = _inside;
    return [
      Center(
        child: FilledButton.icon(
          key: const ValueKey('dock-mask-pick'),
          onPressed: () => _choose(e['type'] == 'image'
              ? 'path'
              : e['type'] == 'clipping'
                  ? 'paperImage'
                  : 'fillImage'),
          icon: const Icon(Icons.photo_library, size: 18),
          label: Text(key == null ? 'ضع صورة داخل الشكل' : 'استبدال الصورة'),
        ),
      ),
      if (key != null) ...[
        const Center(
            child: Text('اسحب لتحريك الصورة، وبإصبعين لتكبيرها',
                style: TextStyle(fontSize: 11))),
        _bar('${key}Zoom', 'تكبير', Icons.zoom_in, 0.5, 5,
            other: 1, step: 0.05, show: (v) => '${(v * 100).round()}%'),
        _bar('${key}X', 'يمين/يسار', Icons.swap_horiz, -1.5, 1.5, step: 0.02),
        _bar('${key}Y', 'أعلى/أسفل', Icons.swap_vert, -1.5, 1.5, step: 0.02),
        if (key == 'img')
          _bar('imgAngle', 'تدوير', Icons.rotate_right, -180, 180,
              show: (v) => '${v.round()}°'),
      ],
    ];
  }

  List<Widget> _nodes() {
    final mask = _maskData;
    if (mask == null) return const [];
    final picked = host.node;
    final paths = contoursOf(mask);
    final ok = picked != null &&
        picked.$1 < paths.length &&
        picked.$2 < paths[picked.$1].length;
    Widget tile(String key, String label, IconData icon, VoidCallback onTap) =>
        PickTile(
            key: ValueKey('dock-node-$key'),
            label: label,
            icon: icon,
            onTap: onTap);
    return [
      Center(
          child: Text(
              ok
                  ? 'اسحب النقطة، أو مقبضيها لضبط الانحناء'
                  : 'المس نقطة على الشكل لتعديلها',
              style: const TextStyle(fontSize: 11))),
      const SizedBox(height: 6),
      if (ok)
        PickRow([
          tile('add', 'نقطة جديدة', Icons.add_circle_outline,
              () => _paths('add', (p) => splitNode(p[picked.$1], picked.$2))),
          tile('smooth', 'ناعمة/حادة', Icons.gesture,
              () => _paths('smooth', (p) => toggleSmooth(p[picked.$1], picked.$2))),
          tile('delete', 'حذف النقطة', Icons.remove_circle_outline, () {
            if (paths[picked.$1].length <= 3) return;
            host.pickNode(null);
            _paths('delete', (p) => p[picked.$1].removeAt(picked.$2));
          }),
        ]),
    ];
  }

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

  void _quad(List<double>? p, String tag) => host.edit(tag, () {
        e.remove('tiltX');
        e.remove('tiltY');
        p == null ? e.remove('persp') : e['persp'] = p;
      });

  void _tilt(double x, double y, String tag) => host.edit(tag, () {
        e['tiltX'] = x;
        e['tiltY'] = y;
        if (x == 0 && y == 0) {
          e.remove('persp');
        } else {
          e['persp'] = tiltQuad(x, y, num_(e, 'w'), num_(e, 'h'));
        }
      });

  List<Widget> _flat() => [
        const Center(
            child: Text('اسحب الدوائر الأربع على الصفحة، أو اختر شكلاً',
                style: TextStyle(fontSize: 11))),
        const SizedBox(height: 4),
        PickRow([
          PickTile(
            key: const ValueKey('dock-persp-reset'),
            label: 'RESET',
            icon: Icons.restart_alt,
            onTap: () => _quad(null, 'persp-reset'),
          ),
          for (final (i, p) in perspectivePresets.entries.indexed)
            PickTile(
              key: ValueKey('dock-persp-$i'),
              label: p.key,
              preview: CustomPaint(
                  size: const Size(30, 24), painter: _QuadIcon(p.value)),
              onTap: () => _quad(List<double>.of(p.value), 'preset$i'),
            ),
          if (e['type'] == 'image')
            PickTile(
              key: const ValueKey('dock-straighten'),
              label: 'تصحيح ميل',
              icon: Icons.document_scanner,
              onTap: host.straighten,
            ),
        ]),
      ];

  static const _solids = <(String, double, double, double)>[
    ('مسطح', 0, 0, 0),
    ('طاولة', 40, 0, 0),
    ('باب يمين', 0, 35, 0),
    ('باب يسار', 0, -35, 0),
    ('طائر', 22, -28, 6),
    ('كتلة', 15, 20, 16),
  ];

  List<Widget> _solid() {
    final x = num_(e, 'tiltX'), y = num_(e, 'tiltY');
    return [
      PickRow([
        for (final (i, s) in _solids.indexed)
          PickTile(
            key: ValueKey('dock-solid-$i'),
            label: s.$1,
            preview: CustomPaint(
                size: const Size(30, 24),
                painter: _QuadIcon(tiltQuad(s.$2, s.$3, 30, 24))),
            onTap: () {
              _tilt(s.$2, s.$3, 'solid$i');
              _set('depth', s.$4, 'solid$i');
            },
          ),
      ]),
      _bar('tiltX', 'ميل رأسي', Icons.swap_vert, -60, 60,
          show: (v) => '${v.round()}°', change: (v) => _tilt(v, y, 'tiltX')),
      _bar('tiltY', 'ميل أفقي', Icons.swap_horiz, -60, 60,
          show: (v) => '${v.round()}°', change: (v) => _tilt(x, v, 'tiltY')),
      _bar('depth', 'العمق', Icons.view_in_ar, 0, 30),
      if (num_(e, 'depth') > 0)
        _directions('depth', num_(e, 'depthAngle', 45),
            (a) => _set('depthAngle', a ?? 45.0, 'depthAngle'),
            center: false),
    ];
  }

  static final _arrows = <double?, IconData>{
    225: Icons.north_west,
    270: Icons.north,
    315: Icons.north_east,
    180: Icons.west,
    null: Icons.blur_on,
    0: Icons.east,
    135: Icons.south_west,
    90: Icons.south,
    45: Icons.south_east,
  };

  // بوصلة 3×3: كل سهم في موضعه الحقيقي حتى مع اتجاه العربية
  Widget _directions(
          String name, double? current, ValueChanged<double?> pick,
          {bool center = true}) =>
      Center(
        child: SizedBox(
          width: 132,
          child: Wrap(textDirection: TextDirection.ltr, children: [
            for (final (i, d) in shadowDirections.indexed)
              SizedBox(
                width: 44,
                height: 34,
                child: !center && d.$2 == null
                    ? null
                    : IconButton(
                        key: ValueKey('dock-$name-dir-$i'),
                        tooltip: d.$1,
                        padding: EdgeInsets.zero,
                        style: IconButton.styleFrom(
                            backgroundColor: current == d.$2
                                ? activeColor
                                : Pal.soft),
                        onPressed: () => pick(d.$2),
                        icon: Icon(_arrows[d.$2],
                            size: 18,
                            color: current == d.$2 ? Colors.white : chromeFg),
                      ),
              ),
          ]),
        ),
      );

  List<Widget> _shade() {
    final on = e['shadowOn'] == true;
    return [
      SizedBox(
        height: 30,
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('اتجاه الظل', style: TextStyle(fontSize: 11)),
          if (on)
            TextButton.icon(
              key: const ValueKey('dock-shadow-off'),
              onPressed: () => _set('shadowOn', null),
              icon: const Icon(Icons.block, size: 16),
              label: const Text('بدون ظل', style: TextStyle(fontSize: 11)),
            ),
        ]),
      ),
      _directions(
          'shadow',
          on ? (e['shadowAngle'] as num?)?.toDouble() : -1,
          (a) => host.edit('shadowDir', () {
                e['shadowOn'] = true;
                a == null ? e.remove('shadowAngle') : e['shadowAngle'] = a;
              })),
      if (on) ...[
        _bar('shadowDist', 'بعده', Icons.straighten, 0, 40, other: 10),
        _bar('shadowBlur', 'نعومته', Icons.blur_on, 0, 40, other: 6),
        _bar('shadowOpacity', 'قوته', Icons.opacity, 0, 1,
            other: 0.45, step: 0.05, show: (v) => '${(v * 100).round()}%'),
      ],
    ];
  }

  Widget _perspective() => Column(children: [
        _chips(const {'2d': '2D منظور', '3d': '3D مجسم', 'shadow': 'الظل'},
            _view, (v) => setState(() => _view = v), 'view'),
        Expanded(
          child: ListView(
              padding: EdgeInsets.zero,
              children: switch (_view) {
                '2d' => _flat(),
                '3d' => _solid(),
                _ => _shade(),
              }),
        ),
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
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: SizedBox(
          height: 36,
          child: TextFormField(
            key: ValueKey('dock-$key-$mm-${identityHashCode(e)}'),
            initialValue: '$mm',
            style: const TextStyle(fontSize: 12),
            keyboardType: const TextInputType.numberWithOptions(
                decimal: true, signed: true),
            textDirection: TextDirection.ltr,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                prefixText: '$label  ',
                suffixText: 'مم',
                border: const OutlineInputBorder()),
            onFieldSubmitted: (v) {
              final n = double.tryParse(v.replaceAll(',', '.'));
              if (n != null) _set(key, n * ptPerMm, 'type$key');
            },
          ),
        ),
      ),
    );
  }

  Widget _small(String key, IconData icon, String tip, VoidCallback onTap) =>
      SizedBox(
        width: 34,
        height: 32,
        child: IconButton(
            key: ValueKey('dock-$key'),
            tooltip: tip,
            padding: EdgeInsets.zero,
            onPressed: onTap,
            icon: Icon(icon, size: 20, color: chromeAccent)),
      );

  // أسهم التحريك على شكل صليب، وبجانبها الخطوة والمحاذاة والموضع
  Widget _mover() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(children: [
          SizedBox(
            width: 102,
            height: 96,
            child: Stack(textDirection: TextDirection.ltr, children: [
              Positioned(
                  left: 34,
                  top: 0,
                  child: _small('move-up', Icons.keyboard_arrow_up, 'أعلى',
                      () => _move(0, -1))),
              Positioned(
                  left: 0,
                  top: 32,
                  child: _small('move-left', Icons.keyboard_arrow_left,
                      'يسار', () => _move(-1, 0))),
              Positioned(
                  left: 68,
                  top: 32,
                  child: _small('move-right', Icons.keyboard_arrow_right,
                      'يمين', () => _move(1, 0))),
              Positioned(
                  left: 34,
                  top: 64,
                  child: _small('move-down', Icons.keyboard_arrow_down,
                      'أسفل', () => _move(0, 1))),
            ]),
          ),
          Expanded(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              _chips(const {'0.5': '0.5', '1': '1', '5': '5', '10': '10'},
                  _step == 0.5 ? '0.5' : '${_step.round()}',
                  (v) => setState(() => _step = double.parse(v)), 'step'),
              FittedBox(
                child: Row(children: [
                  for (final (k, icon, tip) in const [
                    ('right', Icons.align_horizontal_right, 'محاذاة يمين'),
                    ('center', Icons.align_horizontal_center, 'وسط أفقي'),
                    ('left', Icons.align_horizontal_left, 'محاذاة يسار'),
                    ('top', Icons.align_vertical_top, 'محاذاة أعلى'),
                    ('middle', Icons.align_vertical_center, 'وسط رأسي'),
                    ('bottom', Icons.align_vertical_bottom, 'محاذاة أسفل'),
                  ])
                    _small('align-$k', icon, tip, () => _align(k)),
                ]),
              ),
              Row(children: [_coordinate('x', 'X'), _coordinate('y', 'Y')]),
            ]),
          ),
        ]),
      );

  Widget _position() {
    final body = switch (_tab) {
      'move' => [_mover()],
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
          const Center(
              child: Text('حجم العنصر', style: TextStyle(fontSize: 11))),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            _icon('smaller', Icons.remove_circle_outline, 'تصغير',
                () => _scale(1 / 1.05)),
            Text(
                '${(num_(e, 'w') / ptPerMm).round()} × ${(num_(e, 'h') / ptPerMm).round()} مم',
                textDirection: TextDirection.rtl),
            _icon('bigger', Icons.add_circle_outline, 'تكبير',
                () => _scale(1.05)),
          ]),
          const Center(
              child: Text('تكبير العرض', style: TextStyle(fontSize: 11))),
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

  // ───── المسار المنحني ─────

  Widget _path() {
    final mode = host.maskMode;
    return Column(children: [
      _chips(const {
        'shapes': 'الخط',
        'nodes': 'النقاط',
        'draw': 'ارسم',
        'use': 'قص صورة',
      }, mode, host.setMaskMode, 'path-mode'),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.only(top: 4),
          children: switch (mode) {
            'nodes' => _pathNodes(),
            'draw' => const [
                Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                      'ارسم المسار بإصبعك داخل المربع على الصفحة. '
                      'إذا رجعت لنقطة البداية يُغلق المسار.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12)),
                ),
              ],
            'use' => _pathUse(),
            _ => _pathLine(),
          },
        ),
      ),
    ]);
  }

  List<Widget> _pathLine() {
    const caps = {'none': 'بلا', 'arrow': 'سهم', 'dot': 'دائرة'};
    return [
      _bar('stroke', 'السماكة', Icons.line_weight, 0, 60, other: 6),
      _chips(
          const {
            'solid': 'متصل',
            'double': 'مزدوج',
            'dashed': 'متقطع',
            'dotted': 'منقط',
          },
          (e['line'] ?? 'solid') as String,
          (v) => _set('line', v),
          'path-line'),
      Swatches(
          current: e['color'] as int, onPick: (c) => _set('color', c)),
      _bar('lineShadow', 'ظل المسار', Icons.filter_drama, 0, 30),
      if (e['closed'] != true) ...[
        const Center(
            child: Text('طرف البداية', style: TextStyle(fontSize: 11))),
        _chips(caps, (e['startCap'] ?? 'none') as String,
            (v) => _set('startCap', v), 'path-start'),
        const Center(
            child: Text('طرف النهاية', style: TextStyle(fontSize: 11))),
        _chips(caps, (e['endCap'] ?? 'none') as String,
            (v) => _set('endCap', v), 'path-end'),
      ],
      SwitchListTile(
        key: const ValueKey('dock-path-fill'),
        dense: true,
        title: const Text('تعبئة داخل المسار'),
        value: (e['fill'] ?? 0) != 0,
        onChanged: (v) => _set('fill', v ? 0xFFFFE8A3 : null),
      ),
      if ((e['fill'] ?? 0) != 0)
        Swatches(current: e['fill'] as int, onPick: (c) => _set('fill', c)),
    ];
  }

  List<Widget> _pathNodes() {
    final nodes = nodesOf(e);
    final closed = e['closed'] == true;
    final at = host.node;
    final i = at != null && at.$2 < nodes.length ? at.$2 : null;
    void change(String tag, void Function(MaskContour) f) =>
        host.edit(tag, () {
          final c = nodesOf(e);
          f(c);
          e['nodes'] = c;
        });
    Widget tile(String key, String label, IconData icon, VoidCallback onTap) =>
        PickTile(
            key: ValueKey('dock-node-$key'),
            label: label,
            icon: icon,
            onTap: onTap);
    return [
      Center(
          child: Text(
              i != null
                  ? 'اسحب النقطة، أو مقبضيها لضبط الانحناء'
                  : 'المس نقطة على المسار لتعديلها',
              style: const TextStyle(fontSize: 11))),
      const SizedBox(height: 6),
      if (i != null)
        PickRow([
          tile('add', 'نقطة جديدة', Icons.add_circle_outline, () {
            // آخر المسار المفتوح: تضاف النقطة في القطعة التي قبلها
            final from = !closed && i == nodes.length - 1 ? i - 1 : i;
            change('add', (c) => splitNode(c, from));
          }),
          tile('smooth', 'ناعمة/حادة', Icons.gesture,
              () => change('smooth', (c) => toggleSmooth(c, i))),
          tile('delete', 'حذف النقطة', Icons.remove_circle_outline, () {
            if (nodes.length <= (closed ? 3 : 2)) return;
            host.pickNode(null);
            change('delete', (c) => c.removeAt(i));
          }),
        ]),
      SwitchListTile(
        key: const ValueKey('dock-path-closed'),
        dense: true,
        title: const Text('مسار مغلق'),
        value: closed,
        onChanged: (v) => _set('closed', v),
      ),
    ];
  }

  List<Widget> _pathUse() => [
        const Padding(
          padding: EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: Text(
              'تُقص الصورة على شكل المسار، ويبقى الخط إطاراً لها '
              '(اجعل سماكته صفراً لإخفائه).',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11)),
        ),
        Center(
          child: FilledButton.icon(
            key: const ValueKey('dock-path-clip'),
            onPressed: () => host.clipToPath(false),
            icon: const Icon(Icons.crop, size: 18),
            label: const Text('قص الصورة التي تحته'),
          ),
        ),
        Center(
          child: TextButton.icon(
            key: const ValueKey('dock-path-new'),
            onPressed: () => host.clipToPath(true),
            icon: const Icon(Icons.add_photo_alternate, size: 18),
            label: const Text('ضع صورة جديدة داخله'),
          ),
        ),
      ];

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
          e.remove('fillImage');
          e.remove('gradient');
          e.remove('accentBlend');
          e.remove('accentImage');
        }
        if (target == 'bg') e.remove('bgGradient');
        if (target == 'paper') {
          e.remove('paperBlend');
          e.remove('paperImage');
        }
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

  // المفتاح الذي تُحفظ فيه صورة هذا الهدف، أو null إن لم يقبل صورة
  String? _imageKey(String target) => switch ((e['type'], target)) {
        ('image', _) => 'path',
        ('clipping', 'color') => 'accentImage',
        ('clipping', 'paper') => 'paperImage',
        (_, 'color') => 'fillImage',
        _ => null,
      };

  Future<void> _choose(String key) async {
    final path = await host.pickImage();
    if (path == null || !mounted) return;
    host.edit('image$key', () {
      e[key] = path;
      if (key == 'accentImage') e.remove('accentBlend');
      if (key == 'path') forgetSize(e);
    });
  }

  Widget _picture(String key) {
    final has = e[key] != null;
    return ListView(padding: EdgeInsets.zero, children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        FilledButton.icon(
          key: const ValueKey('dock-image-pick'),
          onPressed: () => _choose(key),
          icon: const Icon(Icons.photo_library, size: 18),
          label: Text(has ? 'تغيير الصورة' : 'اختر من الاستديو'),
        ),
        if (has && key != 'path')
          TextButton.icon(
            key: const ValueKey('dock-image-remove'),
            onPressed: () => _set(key, null),
            icon: const Icon(Icons.close, size: 16),
            label: const Text('إزالة'),
          ),
      ]),
      if (!has)
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text('الصورة تأخذ شكل العنصر نفسه',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 11)),
        ),
      if (has && key != 'path') ...[
        _bar('${key}Zoom', 'تكبير', Icons.zoom_in, 0.5, 4,
            other: 1, step: 0.05, show: (v) => '${(v * 100).round()}%'),
        _bar('${key}X', 'يمين/يسار', Icons.swap_horiz, -1, 1, step: 0.05),
        _bar('${key}Y', 'أعلى/أسفل', Icons.swap_vert, -1, 1, step: 0.05),
        _bar('${key}Opacity', 'الشفافية', Icons.opacity, 0, 1,
            other: 1, step: 0.05, show: (v) => '${(v * 100).round()}%'),
      ],
    ]);
  }

  Widget _color() {
    final targets = _targets;
    final target = targets.containsKey(_target) ? _target : targets.keys.first;
    final current = (e[target] ??
        (target == 'paper' ? 0xFFFFFFFF : e['color'] ?? 0xFF000000)) as int;
    final blends = target == 'color' && e['type'] != 'backdrop' ||
        target == 'bg' ||
        target == 'paper';
    final imageKey = _imageKey(target);
    final picture = _imageMode && imageKey != null;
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
          if (imageKey != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: FilterChip(
                key: const ValueKey('dock-image-mode'),
                visualDensity: VisualDensity.compact,
                label: const Text('صورة', style: TextStyle(fontSize: 11)),
                avatar: const Icon(Icons.image, size: 16),
                selected: _imageMode,
                onSelected: (v) => setState(() => _imageMode = v),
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
      if (!picture && target == 'tint' && e['tint'] != null)
        _bar('tintAmount', 'قوة الصبغة', Icons.tune, 0, 1,
            other: 0.4, step: 0.05, show: (v) => '${(v * 100).round()}%'),
      Expanded(
        child: picture ? _picture(imageKey) : ColorPanel(
          key: ValueKey('dock-colors-$target'),
          color: current,
          onColor: (c) => _paint(target, c),
          onBlend: blends ? (colors) => _blend(target, colors) : null,
        ),
      ),
    ]);
  }

  // ───── التأثيرات ─────

  Fx? get _fxData => (e['fx'] as Map?)?.cast<String, dynamic>();

  void _fx(String key, Object? value) => host.edit('fx-$key', () {
        e['fx'] = <String, dynamic>{...?_fxData, key: value};
      });

  Future<void> _fxImage() async {
    final path = await host.pickImage();
    if (path != null && mounted) _fx('image', path);
  }

  Widget _fxPanel() {
    final fx = _fxData;
    final kind = fxKinds[fx?['type']];
    return ListView(padding: EdgeInsets.zero, children: [
      PickRow([
        PickTile(
            key: const ValueKey('dock-fx-none'),
            label: 'بدون',
            icon: Icons.block,
            on: kind == null,
            onTap: () => host.edit('fx', () => e.remove('fx'))),
        for (final entry in fxKinds.entries)
          PickTile(
              key: ValueKey('dock-fx-${entry.key}'),
              label: entry.value.name,
              icon: entry.value.icon,
              on: fx?['type'] == entry.key,
              // الصورة الثانية المختارة تبقى عند تبديل التأثير
              onTap: () => host.edit(
                  'fx',
                  () => e['fx'] = <String, dynamic>{
                        'type': entry.key,
                        if (fx?['image'] != null) 'image': fx!['image'],
                      })),
      ]),
      if (kind != null) ...[
        if (kind.image)
          Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
            FilledButton.icon(
              key: const ValueKey('dock-fx-image'),
              onPressed: _fxImage,
              icon: const Icon(Icons.add_photo_alternate, size: 18),
              label: Text(fx!['image'] == null
                  ? 'اختر الصورة الثانية'
                  : 'تغيير الصورة الثانية'),
            ),
            if (fx['image'] != null)
              TextButton(
                  onPressed: () => host.edit(
                      'fx',
                      () => e['fx'] = <String, dynamic>{...fx}
                        ..remove('image')),
                  child: const Text('إزالتها')),
          ]),
        if (kind.text)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextFormField(
              key: ValueKey('dock-fx-text-${e['id']}'),
              initialValue: (fx!['text'] ?? '') as String,
              textAlign: TextAlign.center,
              decoration: const InputDecoration(
                  isDense: true, hintText: 'اكتب الكلمة أو الرقم'),
              onChanged: (v) => _fx('text', v),
            ),
          ),
        for (final choice in kind.choices.entries)
          _chips(
              {for (final (i, n) in choice.value.indexed) '$i': n},
              '${fx![choice.key] ?? 0}',
              (v) => _fx(choice.key, int.parse(v)),
              'fx-${choice.key}'),
        for (final (key, label, min, max, _) in kind.bars)
          _bar('fx-$key', label, Icons.tune, min, max,
              step: max - min >= 8 ? 1 : (max > 4 ? 1 : 0.05),
              value: fxValue(fx!, key).clamp(min, max),
              show: (v) => max > 4 ? '${v.round()}' : '${(v * 100).round()}%',
              change: (v) => _fx(key, v)),
        for (final (key, label, _) in kind.colors) ...[
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11)),
          Wrap(alignment: WrapAlignment.center, children: [
            for (final c in const [
              0xFFFFFFFF, 0xFF111827, 0xFFD4AF37, 0xFFC0C0C0, 0xFFE53935, //
              0xFF1E88E5, 0xFF43A047, 0xFF8E24AA, 0xFFFF6D00, 0xFF5D4037,
            ])
              InkWell(
                key: ValueKey('dock-fx-$key-$c'),
                onTap: () => _fx(key, c),
                child: Container(
                  width: 27,
                  height: 27,
                  margin: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                      color: Color(c),
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: fxColor(fx!, key) == c
                              ? chromeAccent
                              : Colors.grey,
                          width: fxColor(fx, key) == c ? 3 : 1)),
                ),
              ),
          ]),
        ],
        if (kind.seed)
          Center(
            child: TextButton.icon(
              key: const ValueKey('dock-fx-seed'),
              onPressed: () =>
                  _fx('seed', ((fx!['seed'] ?? 7) as int) + 13),
              icon: const Icon(Icons.casino, size: 18),
              label: const Text('شكل آخر'),
            ),
          ),
      ],
    ]);
  }

  // ───── القص ─────

  Widget _cut() => ListView(padding: EdgeInsets.zero, children: [
        if (e['type'] == 'image') ...[
          Center(
            child: FilledButton.icon(
              key: const ValueKey('dock-cutout'),
              onPressed: host.cutout,
              icon: const Icon(Icons.content_cut),
              label: const Text('قص العنصر من الخلفية'),
            ),
          ),
          _bar('outline', 'حد حول العنصر', Icons.border_outer, 0, 24),
          if (num_(e, 'outline') > 0)
            Wrap(alignment: WrapAlignment.center, children: [
              for (final c in const [
                0xFFFFFFFF, 0xFF000000, 0xFFFFD600, 0xFFE53935, //
                0xFF1E88E5, 0xFF43A047, 0xFF8E24AA, 0xFFFF6D00,
              ])
                InkWell(
                  key: ValueKey('dock-outline-$c'),
                  onTap: () => _set('outlineColor', c),
                  child: Container(
                    width: 28,
                    height: 28,
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: (e['outlineColor'] ?? 0xFFFFFFFF) == c
                                ? chromeAccent
                                : Colors.grey,
                            width: 2)),
                  ),
                ),
            ]),
          _bar('cutShadow', 'ظل العنصر', Icons.wb_shade, 0, 1,
              step: 0.05, show: (v) => '${(v * 100).round()}%'),
        ],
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
              onTap: () => _shape(null)),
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
              onTap: () => _shape(shape),
            ),
          PickTile(
              key: const ValueKey('dock-shape-all'),
              label: 'كل الأشكال',
              icon: Icons.grid_view,
              onTap: () async {
                final shape = await pickShape(context);
                if (shape != null && mounted) _shape(shape);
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
            brightness: Pal.dark ? Brightness.dark : Brightness.light,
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
                'mask' => _mask(),
                'path' => _path(),
                'fx' => _fxPanel(),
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
