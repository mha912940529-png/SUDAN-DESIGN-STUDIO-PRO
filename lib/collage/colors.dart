import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../color_studio.dart';
import '../tools_data.dart';
import 'view.dart';

const collageStyleKey = 'collage_style';
const collagePalettesKey = 'collage_palettes';

// كل ما يخص ألوان الإطار ومظهره، دون الصور والشكل
const _styleKeys = [
  'line', 'line_grad', 'lineW', 'edge', 'edge_grad', 'edgeW', 'sep',
  'sep_grad', 'bg', 'bg_grad', 'gap', 'shadow', 'shadowColor', 'inner',
  'innerColor', 'rings', 'pieces', 'pieceW'
];

CollageData styleOf(CollageData d) => (jsonDecode(jsonEncode({
      for (final k in _styleKeys)
        if (d[k] != null) k: d[k]
    })) as Map)
        .cast<String, dynamic>();

void applyStyle(CollageData d, Map style) {
  final copy = (jsonDecode(jsonEncode(style)) as Map).cast<String, dynamic>();
  for (final k in _styleKeys) {
    copy[k] == null ? d.remove(k) : d[k] = copy[k];
  }
}

const pieceColors = [
  0xFFE53935, 0xFFFB8C00, 0xFFFDD835, 0xFF43A047, 0xFF00ACC1,
  0xFF1E88E5, 0xFF5E35B1, 0xFFD81B60
];

// مجموعات جاهزة: كل إطار في الشكل يأخذ لوناً منها بالترتيب
const pieceSets = <String, List<int>>{
  'قوس قزح': pieceColors,
  'دافئ': [0xFFB71C1C, 0xFFE53935, 0xFFFB8C00, 0xFFFFB300],
  'بارد': [0xFF0D47A1, 0xFF1E88E5, 0xFF00ACC1, 0xFF00897B],
  'ملكي': [0xFF4A148C, 0xFFD4AF37, 0xFF1A237E, 0xFFD4AF37],
  'ذهبي': [0xFF8D6708, 0xFFD4AF37, 0xFFF2D675, 0xFFB8860B],
  'باستيل': [0xFFF48FB1, 0xFF90CAF9, 0xFFA5D6A7, 0xFFFFCC80, 0xFFCE93D8],
  'أرضي': [0xFF5D4037, 0xFF8D6E63, 0xFF33691E, 0xFFBF8040],
};

const _targets = {
  'line': 'الخط',
  'edge': 'الحدود',
  'sep': 'الفواصل',
  'piece': 'إطار واحد',
  'bg': 'الخلفية',
  'shadowColor': 'الظل الخارجي',
  'innerColor': 'الظل الداخلي',
};

const _blendable = {'line', 'edge', 'sep', 'piece', 'bg'};

class CollageColors extends StatefulWidget {
  const CollageColors({
    super.key,
    required this.data,
    required this.slot,
    required this.slotCount,
    required this.target,
    required this.onTarget,
    required this.onStart,
    required this.onChange,
    required this.onLive,
    required this.onEnd,
  });
  final CollageData Function() data;
  final int? slot;
  final int slotCount;
  final String target;
  final ValueChanged<String> onTarget;
  // سحب المؤشرات: خطوة تراجع واحدة في البداية ثم حفظ في النهاية
  final VoidCallback onStart, onLive, onEnd;
  // تغيير يحفظ خطوة للتراجع
  final void Function(VoidCallback) onChange;

  @override
  State<CollageColors> createState() => _CollageColorsState();
}

class _CollageColorsState extends State<CollageColors> {
  List<Map<String, dynamic>> _palettes = [];
  int _stop = 0;

  CollageData get d => widget.data();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = (await SharedPreferences.getInstance())
            .getStringList(collagePalettesKey) ??
        [];
    if (!mounted) return;
    setState(() => _palettes = [
          for (final t in list) (jsonDecode(t) as Map).cast<String, dynamic>()
        ]);
  }

  Future<void> _store() async => (await SharedPreferences.getInstance())
      .setStringList(
          collagePalettesKey, [for (final p in _palettes) jsonEncode(p)]);

  void _message(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  // موضع اللون المختار: خريطة ومفتاحا اللون والتدرج
  (Map, String, String)? _place({bool create = false}) {
    final t = widget.target;
    if (t.startsWith('ring')) {
      final i = int.parse(t.substring(4));
      final rings = ringsOf(d);
      return i < rings.length ? (rings[i], 'c', 'grad') : null;
    }
    if (t != 'piece') return (d, t, '${t}_grad');
    final slot = widget.slot;
    if (slot == null) return null;
    var piece = pieceOf(d, slot);
    if (piece == null) {
      piece = <String, dynamic>{'c': d['line']};
      if (create) {
        d['pieces'] ??= <String, dynamic>{};
        (d['pieces'] as Map)['$slot'] = piece;
      }
    }
    return (piece, 'c', 'grad');
  }

  int get _color {
    final p = _place();
    return p == null ? 0 : (p.$1[p.$2] ?? 0) as int;
  }

  Map? get _grad {
    final p = _place();
    return p == null ? null : p.$1[p.$3] as Map?;
  }

  void _set(int color) => widget.onChange(() {
        final p = _place(create: true)!;
        final old = (p.$1[p.$2] ?? 0) as int;
        // يبقى مقدار الشفافية الذي ضبطه المستخدم
        final alpha = old == 0 ? 0xFF000000 : old & 0xFF000000;
        p.$1[p.$2] = alpha | (color & 0x00FFFFFF);
        p.$1.remove(p.$3);
      });

  void _editGrad(void Function(Map grad, List colors) edit) =>
      widget.onChange(() {
        final p = _place(create: true)!;
        var grad = p.$1[p.$3] as Map?;
        if (grad == null) {
          var first = (p.$1[p.$2] ?? 0) as int;
          if (first == 0) first = 0xFF1F2A8C;
          p.$1[p.$2] = first;
          grad = <String, dynamic>{
            'colors': <dynamic>[first],
            'type': 'linear',
            'angle': 45.0,
          };
          p.$1[p.$3] = grad;
        }
        edit(grad, grad['colors'] as List);
      });

  void _opacity(double v) {
    final p = _place(create: true)!;
    final alpha = (v * 255).round().clamp(0, 255);
    int tone(int c) => (c & 0x00FFFFFF) | (alpha << 24);
    p.$1[p.$2] = tone((p.$1[p.$2] ?? 0) as int);
    final grad = p.$1[p.$3] as Map?;
    if (grad != null) {
      grad['colors'] = [for (final c in grad['colors'] as List) tone(c as int)];
    }
  }

  Widget _chip(String key, String label, VoidCallback onTap,
          {bool on = false, IconData? icon}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: ActionChip(
          key: ValueKey('collage-$key'),
          avatar: icon == null ? null : Icon(icon, size: 16),
          label: Text(label, style: const TextStyle(fontSize: 11)),
          visualDensity: VisualDensity.compact,
          backgroundColor:
              on ? Theme.of(context).colorScheme.primaryContainer : null,
          onPressed: onTap,
        ),
      );

  Widget _slider(String key, String label, double value, double max,
          ValueChanged<double> onChanged) =>
      Row(children: [
        const SizedBox(width: 12),
        SizedBox(
            width: 82,
            child: Text(label, style: const TextStyle(fontSize: 12))),
        Expanded(
          child: Slider(
            key: ValueKey('collage-$key'),
            value: value.clamp(0, max),
            max: max,
            onChangeStart: (_) => widget.onStart(),
            onChanged: (v) {
              onChanged(v);
              widget.onLive();
            },
            onChangeEnd: (_) => widget.onEnd(),
          ),
        ),
      ]);

  List<Widget> _editor() {
    final t = widget.target;
    if (t == 'piece' && widget.slot == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(10),
          child: Text('المس إطاراً في المعاينة لتلوينه وحده',
              textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
        )
      ];
    }
    final grad = _grad;
    final color = _color;
    final colors = (grad?['colors'] as List?)?.cast<int>();
    final ring = t.startsWith('ring') ? int.parse(t.substring(4)) : null;
    return [
      Wrap(alignment: WrapAlignment.center, children: [
        for (final c in {...pieceColors, ...palette})
          InkWell(
            key: ValueKey('swatch-$c'),
            onTap: () => _set(c),
            customBorder: const CircleBorder(),
            child: Container(
              width: 30,
              height: 30,
              margin: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: Color(c),
                shape: BoxShape.circle,
                border: Border.all(
                    color: color != 0 && c == color | 0xFF000000
                        ? Colors.amber
                        : Colors.grey.withOpacity(0.6),
                    width: color != 0 && c == color | 0xFF000000 ? 3 : 1),
              ),
            ),
          ),
      ]),
      Wrap(alignment: WrapAlignment.center, children: [
        _chip('custom', 'لون مخصص', () async {
          final c = await pickColorStudio(
              context, color == 0 ? 0xFF1F2A8C : color | 0xFF000000);
          if (c != null && mounted) _set(c);
        }, icon: Icons.colorize),
        if (const {'sep', 'bg'}.contains(t))
          _chip('none', 'بدون', () => widget.onChange(() {
                d[t] = 0;
                d.remove('${t}_grad');
              }), icon: Icons.block, on: color == 0),
        if (t == 'piece' && pieceOf(d, widget.slot!) != null)
          _chip('piece-clear', 'مثل الباقي',
              () => widget.onChange(
                  () => (d['pieces'] as Map).remove('${widget.slot}')),
              icon: Icons.restart_alt),
        if (ring != null)
          _chip('ring-remove', 'حذف الطبقة', () {
            widget.onTarget('edge');
            widget.onChange(() => (d['rings'] as List).removeAt(ring));
          }, icon: Icons.delete_outline),
      ]),
      _slider(
          'opacity',
          'الشفافية',
          color == 0 ? 0 : Color(color).opacity,
          1,
          (v) => _opacity(v)),
      if (ring != null && ring < ringsOf(d).length)
        _slider('ring-width', 'سماكة الطبقة', cNum(ringsOf(d)[ring], 'w'),
            0.03, (v) => (d['rings'] as List)[ring]['w'] = v),
      if (t == 'piece')
        _slider(
            'tint',
            'صبغ الصورة',
            cNum(pieceOf(d, widget.slot!) ?? const {}, 'tint'),
            0.8,
            (v) => _place(create: true)!.$1['tint'] = v),
      if (_blendable.contains(t)) ...[
        const Text('التدرج', style: TextStyle(fontSize: 12)),
        Wrap(
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (colors != null)
              for (final (i, c) in colors.indexed)
                InkWell(
                  key: ValueKey('collage-stop-$i'),
                  onTap: () async {
                    setState(() => _stop = i);
                    final picked =
                        await pickColorStudio(context, c | 0xFF000000);
                    if (picked != null && mounted) {
                      _editGrad((g, list) => list[i] =
                          (c & 0xFF000000) | (picked & 0x00FFFFFF));
                    }
                  },
                  child: Container(
                    width: 30,
                    height: 30,
                    margin: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                        color: Color(c),
                        shape: BoxShape.circle,
                        border: Border.all(
                            width: 2,
                            color: i == _stop ? Colors.amber : Colors.grey)),
                  ),
                ),
            if (colors == null || colors.length < 5)
              _chip('stop-add', 'أضف لون', () {
                _editGrad((g, list) {
                  final last = HSLColor.fromColor(Color(list.last as int));
                  list.add(last.withHue((last.hue + 70) % 360).toColor().value);
                });
              }, icon: Icons.add),
            if (colors != null && colors.length > 2)
              _chip('stop-remove', 'حذف لون',
                  () => _editGrad((g, list) => list.removeLast()),
                  icon: Icons.remove),
          ],
        ),
        if (grad != null) ...[
          Wrap(alignment: WrapAlignment.center, children: [
            for (final type in const {
              'linear': 'خطي',
              'radial': 'دائري',
              'sweep': 'زاوي'
            }.entries)
              _chip('grad-${type.key}', type.value,
                  () => _editGrad((g, _) => g['type'] = type.key),
                  on: grad['type'] == type.key),
          ]),
          if (grad['type'] == 'linear')
            _slider('grad-angle', 'اتجاه التدرج', cNum(grad, 'angle', 45),
                360, (v) => _grad!['angle'] = v),
        ],
      ],
    ];
  }

  void _colorPieces(List<int> colors) => widget.onChange(() {
        d['pieces'] = <String, dynamic>{
          for (var i = 0; i < widget.slotCount; i++)
            '$i': <String, dynamic>{'c': colors[i % colors.length]}
        };
      });

  // أول ما يظهر في اللوحة: تلوين كل إطار بلون
  List<Widget> _sets() => [
        const Padding(
          padding: EdgeInsets.all(4),
          child: Text('كل إطار بلون: اختر مجموعة، أو المس إطاراً ولوّنه وحده',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
        ),
        Wrap(alignment: WrapAlignment.center, children: [
          for (final (n, set) in pieceSets.entries.indexed)
            InkWell(
              key: ValueKey(n == 0 ? 'collage-rainbow' : 'collage-set-$n'),
              onTap: () => _colorPieces(set.value),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: SweepGradient(colors: [
                        for (final c in set.value) ...[Color(c), Color(c)]
                      ], stops: [
                        for (var i = 0; i < set.value.length; i++) ...[
                          i / set.value.length,
                          (i + 1) / set.value.length
                        ]
                      ]),
                    ),
                  ),
                  Text(set.key, style: const TextStyle(fontSize: 10)),
                ]),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(2),
            child: _chip(
                'pieces-clear',
                'لون موحد',
                () => widget
                    .onChange(() => d['pieces'] = <String, dynamic>{}),
                icon: Icons.format_color_reset),
          ),
        ]),
        if ((d['pieces'] as Map?)?.isNotEmpty ?? false)
          _slider('piece-width', 'عرض الإطار الملوّن',
              cNum(d, 'pieceW', 0.024), 0.05, (v) => d['pieceW'] = v),
      ];

  Future<void> _copy() async {
    await (await SharedPreferences.getInstance())
        .setString(collageStyleKey, jsonEncode(styleOf(d)));
    if (mounted) _message('تم نسخ التنسيق، الصقه في أي إطار');
  }

  Future<void> _paste() async {
    final text =
        (await SharedPreferences.getInstance()).getString(collageStyleKey);
    if (!mounted) return;
    if (text == null) return _message('انسخ تنسيق إطار أولاً');
    widget.onTarget('line');
    widget.onChange(() => applyStyle(d, jsonDecode(text) as Map));
  }

  Widget _dot(Map style) {
    final grad = (style['line_grad'] as Map?)?['colors'] as List?;
    final colors = [
      ...?grad?.cast<int>(),
      if (grad == null) style['line'] as int,
      style['edge'] as int,
    ];
    return CircleAvatar(
      child: DecoratedBox(
        decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [for (final c in colors) Color(c)])),
        child: const SizedBox.expand(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        ..._sets(),
        // عند لمس إطار تظهر ألوانه مباشرة
        if (widget.target == 'piece' && widget.slot != null) ...[
          Text('لون الإطار رقم ${widget.slot! + 1}',
              style: const TextStyle(fontSize: 12)),
          ..._editor(),
        ],
        const Divider(height: 12),
        Wrap(alignment: WrapAlignment.center, children: [
          for (final t in _targets.entries)
            _chip('target-${t.key}', t.value, () => widget.onTarget(t.key),
                on: widget.target == t.key),
          for (var i = 0; i < ringsOf(d).length; i++)
            _chip('target-ring$i', 'طبقة ${i + 1}',
                () => widget.onTarget('ring$i'),
                on: widget.target == 'ring$i'),
          if (ringsOf(d).length < 4)
            _chip('ring-add', 'طبقة حد', () {
              final n = ringsOf(d).length;
              widget.onChange(() {
                d['rings'] ??= <dynamic>[];
                (d['rings'] as List).add(<String, dynamic>{
                  'c': pieceColors[(n * 2 + 1) % pieceColors.length],
                  'w': 0.007,
                });
              });
              widget.onTarget('ring$n');
            }, icon: Icons.add_circle_outline),
        ]),
        if (!(widget.target == 'piece' && widget.slot != null)) ..._editor(),
        const Divider(height: 12),
        Wrap(alignment: WrapAlignment.center, children: [
          _chip('copy', 'نسخ التنسيق', _copy, icon: Icons.copy),
          _chip('paste', 'لصق التنسيق', _paste, icon: Icons.paste),
          _chip('save-palette', 'حفظ في المفضلة', () {
            setState(() {
              _palettes.insert(0, styleOf(d));
              if (_palettes.length > 24) _palettes.removeLast();
            });
            _store();
          }, icon: Icons.favorite),
        ]),
        Wrap(alignment: WrapAlignment.center, children: [
          for (final (i, p) in _palettes.indexed)
            Padding(
              padding: const EdgeInsets.all(3),
              child: InputChip(
                key: ValueKey('collage-palette-$i'),
                avatar: _dot(p),
                label: Text('${_palettes.length - i}',
                    style: const TextStyle(fontSize: 11)),
                onPressed: () {
                  widget.onTarget('line');
                  widget.onChange(() => applyStyle(d, p));
                },
                onDeleted: () {
                  setState(() => _palettes.removeAt(i));
                  _store();
                },
              ),
            ),
        ]),
      ]);
}
