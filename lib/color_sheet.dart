import 'package:flutter/material.dart';

import 'color_studio.dart';
import 'tools_data.dart';

// نافذة الألوان: ألوان مرتبة بالعائلات، وألوان متراكبة (تدرجات) جاهزة أو من صنعك

class ColorChoice {
  const ColorChoice.solid(int color)
      : colors = const [],
        solid = color,
        type = 'linear',
        angle = 90;
  const ColorChoice.blend(this.colors, {this.type = 'linear', this.angle = 90})
      : solid = null;
  final int? solid;
  final List<int> colors; // لونان أو ثلاثة
  final String type;
  final double angle;
}

Gradient blendGradient(List<int> colors, String type) {
  final list = [for (final c in colors) Color(c)];
  return switch (type) {
    'radial' => RadialGradient(colors: list, radius: 0.75),
    'sweep' => SweepGradient(colors: [...list, list.first]),
    _ => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: list),
  };
}

Future<ColorChoice?> pickColors(BuildContext context, {bool blend = false}) =>
    showModalBottomSheet<ColorChoice>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ColorSheet(blend ? 1 : 0),
    );

class _ColorSheet extends StatefulWidget {
  const _ColorSheet(this.tab);
  final int tab;

  @override
  State<_ColorSheet> createState() => _ColorSheetState();
}

class _ColorSheetState extends State<_ColorSheet> {
  final _own = <int>[0xFF0F52D9, 0xFF00C9FF];
  String _type = 'linear';
  double _angle = 90;

  void _done(ColorChoice choice) => Navigator.pop(context, choice);

  Widget _solids() => ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (final family in colorFamilies.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(width: 62, child: Text(family.key)),
                  for (final c in family.value)
                    Expanded(
                      child: InkWell(
                        onTap: () => _done(ColorChoice.solid(c)),
                        child: Container(
                          height: 36,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                              color: Color(c),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.black12)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          OutlinedButton.icon(
            onPressed: () async {
              final c = await pickColorStudio(context);
              if (c != null && mounted) _done(ColorChoice.solid(c));
            },
            icon: const Icon(Icons.tune),
            label: const Text('استوديو الألوان (HEX و RGB)'),
          ),
        ],
      );

  Widget _box(List<int> colors, {required Widget child}) => Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
            gradient: blendGradient(colors, _type),
            borderRadius: BorderRadius.circular(10)),
        child: child,
      );

  Widget _blends() => ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Wrap(
            spacing: 6,
            children: [
              for (final t in const {
                'linear': 'خطي',
                'radial': 'دائري',
                'sweep': 'زاوي',
              }.entries)
                ChoiceChip(
                    label: Text(t.value),
                    selected: _type == t.key,
                    onSelected: (_) => setState(() => _type = t.key)),
              ChoiceChip(
                  label: const Text('أفقي'),
                  selected: _angle == 0,
                  onSelected: (on) => setState(() => _angle = on ? 0 : 90)),
            ],
          ),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1.7,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            children: [
              for (final b in colorBlends.entries)
                InkWell(
                  onTap: () => _done(
                      ColorChoice.blend(b.value, type: _type, angle: _angle)),
                  child: _box(b.value,
                      child: Text(b.key,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              shadows: [Shadow(blurRadius: 4)]))),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Text('اصنع ألوانك المتراكبة (المس الدائرة لتغيير لونها)'),
          Row(
            children: [
              for (var i = 0; i < _own.length; i++)
                IconButton(
                  tooltip: 'اللون ${i + 1}',
                  icon: CircleAvatar(backgroundColor: Color(_own[i])),
                  onPressed: () async {
                    final c = await pickColorStudio(context, _own[i]);
                    if (c != null && mounted) setState(() => _own[i] = c);
                  },
                ),
              TextButton(
                onPressed: () => setState(() => _own.length == 2
                    ? _own.add(0xFFFFC107)
                    : _own.removeLast()),
                child: Text(_own.length == 2 ? 'لون ثالث' : 'لونان فقط'),
              ),
            ],
          ),
          SizedBox(height: 40, child: _box(_own, child: const SizedBox())),
          const SizedBox(height: 6),
          FilledButton(
            onPressed: () => _done(ColorChoice.blend(List.of(_own),
                type: _type, angle: _angle)),
            child: const Text('استخدم ألواني المتراكبة'),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: DefaultTabController(
          length: 2,
          initialIndex: widget.tab,
          child: Column(
            children: [
              const TabBar(tabs: [Tab(text: 'الألوان'), Tab(text: 'متراكبة')]),
              Expanded(child: TabBarView(children: [_solids(), _blends()])),
            ],
          ),
        ),
      );
}
