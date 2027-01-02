import 'dart:convert';

import 'package:flutter/material.dart';

import '../color_studio.dart';
import 'page_header.dart';

// استديو رأس الصفحة: الشكل والنص والألوان والمقاسات

class HeaderResult {
  const HeaderResult(this.data, {required this.allPages});
  final HeaderData data;
  final bool allPages;
}

class HeaderStudio extends StatefulWidget {
  const HeaderStudio({super.key, required this.initial});
  final HeaderData initial;

  @override
  State<HeaderStudio> createState() => _HeaderStudioState();
}

class _HeaderStudioState extends State<HeaderStudio> {
  late HeaderData d = _copy(widget.initial);
  final _undo = <String>[], _redo = <String>[];
  String _tab = 'styles';
  String _target = 'c1';
  // إعادة بناء حقول النص بعد التراجع
  int _version = 0;

  static HeaderData _copy(HeaderData data) =>
      (jsonDecode(jsonEncode(data)) as Map).cast<String, dynamic>();

  void _step() {
    _undo.add(jsonEncode(d));
    if (_undo.length > 40) _undo.removeAt(0);
    _redo.clear();
  }

  void _change(VoidCallback change) => setState(() {
        _step();
        change();
      });

  void _travel(List<String> from, List<String> to) {
    if (from.isEmpty) return;
    setState(() {
      to.add(jsonEncode(d));
      d = (jsonDecode(from.removeLast()) as Map).cast<String, dynamic>();
      _version++;
    });
  }

  // تغيير الشكل يبقي النص والألوان التي اختارها المستخدم
  void _style(int i) => _change(() {
        final style = headerStyles[i];
        if (style.gold != headerStyles[d['style'] as int].gold) {
          final colors = headerPalettes[style.gold ? 'ذهبي' : 'أزرق']!;
          for (final (n, k) in ['c1', 'c2', 'c3', 'plate'].indexed) {
            d[k] = colors[n];
          }
        }
        d['style'] = i;
        d['plateW'] = style.width;
      });

  void _done(bool all) =>
      Navigator.pop(context, HeaderResult(d, allPages: all));

  Widget _chip(String key, String label, VoidCallback onTap,
          {bool on = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: ChoiceChip(
          key: ValueKey('header-$key'),
          label: Text(label, style: const TextStyle(fontSize: 12)),
          visualDensity: VisualDensity.compact,
          selected: on,
          onSelected: (_) => onTap(),
        ),
      );

  Widget _slider(
          String key, String label, double min, double max, double other) =>
      Row(children: [
        const SizedBox(width: 12),
        SizedBox(
            width: 96,
            child: Text(label, style: const TextStyle(fontSize: 12))),
        Expanded(
          child: Slider(
            key: ValueKey('header-$key'),
            value: ((d[key] ?? other) as num).toDouble().clamp(min, max),
            min: min,
            max: max,
            onChangeStart: (_) => _step(),
            onChanged: (v) => setState(() => d[key] = v),
          ),
        ),
      ]);

  Widget _field(String key, String label) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        child: TextFormField(
          key: ValueKey('header-field-$key-$_version'),
          initialValue: (d[key] ?? '') as String,
          decoration: InputDecoration(
              labelText: label,
              isDense: true,
              border: const OutlineInputBorder()),
          onTap: _step,
          onChanged: (v) => setState(() => d[key] = v),
        ),
      );

  Widget _styles() => GridView.builder(
        key: const ValueKey('header-grid'),
        padding: const EdgeInsets.all(8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisExtent: 40,
            mainAxisSpacing: 6,
            crossAxisSpacing: 8),
        itemCount: headerStyles.length,
        itemBuilder: (context, i) => InkWell(
          key: ValueKey('header-style-$i'),
          onTap: () => _style(i),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(
                  color:
                      d['style'] == i ? Colors.orange : Colors.grey.shade300,
                  width: d['style'] == i ? 2.5 : 1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: CustomPaint(
                painter: HeaderPainter({
                  ...d,
                  'style': i,
                  'plateW': headerStyles[i].width,
                  'title': '',
                  'showNumber': false,
                  'showSide': false,
                  'flipV': false,
                }),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );

  List<Widget> _text() => [
        _field('title', 'العنوان (مثل: رياضة، اقتصاد)'),
        SwitchListTile(
          key: const ValueKey('header-showNumber'),
          dense: true,
          title: const Text('رقم الصفحة'),
          value: d['showNumber'] == true,
          onChanged: (v) => _change(() => d['showNumber'] = v),
        ),
        if (d['showNumber'] == true) _field('number', 'الرقم'),
        SwitchListTile(
          key: const ValueKey('header-showSide'),
          dense: true,
          title: const Text('تاريخ أو اسم الصحيفة في الطرف'),
          value: d['showSide'] == true,
          onChanged: (v) => _change(() => d['showSide'] = v),
        ),
        if (d['showSide'] == true) _field('side', 'النص الجانبي'),
        Wrap(alignment: WrapAlignment.center, children: [
          for (final (i, f) in headerFonts.indexed)
            _chip('font-$i', f, () => _change(() => d['font'] = f),
                on: d['font'] == f),
        ]),
        _slider('scale', 'حجم العنوان', 0.6, 1.3, 1),
      ];

  List<Widget> _colors() {
    const targets = {
      'c1': 'الأساسي',
      'c2': 'الثانوي',
      'c3': 'المكمّل',
      'plate': 'خلفية العنوان',
      'textColor': 'لون العنوان',
    };
    final current = d[_target] as int?;
    return [
      const Padding(
        padding: EdgeInsets.all(4),
        child: Text('مجموعات جاهزة',
            textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
      ),
      Wrap(alignment: WrapAlignment.center, children: [
        for (final (n, set) in headerPalettes.entries.indexed)
          InkWell(
            key: ValueKey('header-palette-$n'),
            onTap: () => _change(() {
              for (final (i, k) in ['c1', 'c2', 'c3', 'plate'].indexed) {
                d[k] = set.value[i];
              }
              d.remove('textColor');
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Column(children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [
                        Color(set.value[0]),
                        Color(set.value[1])
                      ])),
                ),
                Text(set.key, style: const TextStyle(fontSize: 10)),
              ]),
            ),
          ),
      ]),
      const Divider(),
      Wrap(alignment: WrapAlignment.center, children: [
        for (final t in targets.entries)
          _chip('target-${t.key}', t.value,
              () => setState(() => _target = t.key),
              on: _target == t.key),
      ]),
      Wrap(alignment: WrapAlignment.center, children: [
        for (final c in const [
          0xFF000000, 0xFFFFFFFF, 0xFF0B3D91, 0xFF2E8BE0, 0xFF00ACC1, //
          0xFF0F5132, 0xFF23A06A, 0xFFFDD835, 0xFFD9A21B, 0xFFFF6D00,
          0xFFE53935, 0xFF9B0F0F, 0xFF8E24AA, 0xFF3D1A78, 0xFF795548,
          0xFFD9E1EA,
        ])
          InkWell(
            key: ValueKey('header-color-$c'),
            onTap: () => _change(() => d[_target] = c),
            child: Container(
              width: 30,
              height: 30,
              margin: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                  color: Color(c),
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: current == c ? Colors.orange : Colors.grey,
                      width: current == c ? 3 : 1)),
            ),
          ),
        IconButton(
          key: const ValueKey('header-custom'),
          icon: const Icon(Icons.colorize),
          onPressed: () async {
            final c = await pickColorStudio(context, current ?? 0xFF0B3D91);
            if (c != null && mounted) _change(() => d[_target] = c);
          },
        ),
      ]),
    ];
  }

  List<Widget> _shape() => [
        _slider('ratio', 'ارتفاع الرأس', 0.05, 0.2, 0.1),
        _slider('plateW', 'عرض خانة العنوان', 0.18, 0.7, styleOf(d).width),
        _slider('rail', 'سماكة الخط السفلي', 0, 1, 0.5),
        SwitchListTile(
          key: const ValueKey('header-flipV'),
          dense: true,
          title: const Text('قلبه ليصلح أسفل الصفحة'),
          value: d['flipV'] == true,
          onChanged: (v) => _change(() => d['flipV'] = v),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    const tabs = {
      'styles': 'الأشكال',
      'text': 'النص',
      'colors': 'الألوان',
      'shape': 'المقاس',
    };
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
            key: const ValueKey('header-back'),
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context)),
        title: const Text('رأس الصفحة', style: TextStyle(fontSize: 15)),
        actions: [
          IconButton(
              key: const ValueKey('header-undo'),
              icon: const Icon(Icons.undo),
              onPressed: () => _travel(_undo, _redo)),
          IconButton(
              key: const ValueKey('header-redo'),
              icon: const Icon(Icons.redo),
              onPressed: () => _travel(_redo, _undo)),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
            child: LayoutBuilder(
              builder: (context, box) => CustomPaint(
                key: const ValueKey('header-preview'),
                size: Size(box.maxWidth,
                    box.maxWidth * ((d['ratio'] ?? 0.1) as num)),
                painter: HeaderPainter(d),
              ),
            ),
          ),
          Wrap(alignment: WrapAlignment.center, children: [
            for (final t in tabs.entries)
              _chip('tab-${t.key}', t.value,
                  () => setState(() => _tab = t.key),
                  on: _tab == t.key),
          ]),
          Expanded(
            child: _tab == 'styles'
                ? _styles()
                : ListView(key: ValueKey('header-panel-$_tab'), children: [
                    ...switch (_tab) {
                      'text' => _text(),
                      'colors' => _colors(),
                      _ => _shape(),
                    }
                  ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
            child: Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('header-all'),
                  onPressed: () => _done(true),
                  icon: const Icon(Icons.auto_stories, size: 18),
                  label: const Text('كل الصفحات الداخلية',
                      style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  key: const ValueKey('header-done'),
                  onPressed: () => _done(false),
                  icon: const Icon(Icons.check, size: 18),
                  label:
                      const Text('هذه الصفحة', style: TextStyle(fontSize: 12)),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
