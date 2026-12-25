import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'tools_data.dart';

// استوديو الألوان: لوحة جاهزة ودرجات و HSV و RGB و HEX وألوان محفوظة

const _savedKey = 'saved_colors';

// يقبل RRGGBB أو AARRGGBB مع # أو بدونها
int? parseHex(String text) {
  var hex = text.trim().replaceFirst('#', '');
  if (hex.length == 6) hex = 'FF$hex';
  if (hex.length != 8) return null;
  return int.tryParse(hex, radix: 16);
}

String hexOf(int color) {
  final full = color.toRadixString(16).padLeft(8, '0').toUpperCase();
  return '#${full.startsWith('FF') ? full.substring(2) : full}';
}

Future<int?> pickColorStudio(BuildContext context, [int initial = 0xFF0F52D9]) =>
    showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _ColorStudio(initial),
    );

class _ColorStudio extends StatefulWidget {
  const _ColorStudio(this.initial);
  final int initial;

  @override
  State<_ColorStudio> createState() => _ColorStudioState();
}

class _ColorStudioState extends State<_ColorStudio> {
  late int _color = widget.initial;
  late final _hex = TextEditingController(text: hexOf(widget.initial));
  List<int> _saved = [];

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      setState(() => _saved = [
            for (final s in prefs.getStringList(_savedKey) ?? const <String>[])
              int.parse(s),
          ]);
    });
  }

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  void _set(int color, {bool typed = false}) => setState(() {
        _color = color;
        if (!typed) _hex.text = hexOf(color);
      });

  Future<void> _store(VoidCallback change) async {
    setState(change);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_savedKey, [for (final c in _saved) '$c']);
  }

  Widget _dot(int c, {VoidCallback? onLongPress}) => InkWell(
        onTap: () => _set(c),
        onLongPress: onLongPress,
        child: CircleAvatar(
          radius: 16,
          backgroundColor: c == _color ? Colors.amber : Colors.grey,
          child: CircleAvatar(radius: 14, backgroundColor: Color(c)),
        ),
      );

  Widget _slider(String label, double value, double max,
          ValueChanged<double> onChanged) =>
      SizedBox(
        height: 34,
        child: Row(
          children: [
            SizedBox(width: 62, child: Text(label)),
            Expanded(
              child: Slider(
                  value: value.clamp(0, max).toDouble(),
                  max: max,
                  onChanged: onChanged),
            ),
            SizedBox(width: 36, child: Text('${value.round()}')),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final color = Color(_color);
    final hsv = HSVColor.fromColor(color);
    final a = (_color >> 24) & 255;
    final r = (_color >> 16) & 255;
    final g = (_color >> 8) & 255;
    final b = _color & 255;
    int argb(int a, int r, int g, int b) => (a << 24) | (r << 16) | (g << 8) | b;
    int fromHsv(HSVColor v) {
      final c = v.toColor();
      return argb(a, (c.r * 255).round(), (c.g * 255).round(),
          (c.b * 255).round());
    }

    int shade(double t) {
      final to = t < 0 ? 0 : 255;
      int mix(int v) => (v + (to - v) * t.abs()).round();
      return argb(a, mix(r), mix(g), mix(b));
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, 12 + MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            Container(
              height: 40,
              decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey)),
            ),
            Expanded(
              child: ListView(
                children: [
                  const SizedBox(height: 8),
                  for (final family in colorFamilies.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [for (final c in family) _dot(c)],
                      ),
                    ),
                  const SizedBox(height: 8),
                  const Text('درجات اللون'),
                  Wrap(
                    spacing: 6,
                    children: [
                      for (final t in const [
                        -0.6, -0.4, -0.2, 0.2, 0.4, 0.6, 0.8
                      ])
                        _dot(shade(t)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _slider('اللون', hsv.hue, 360,
                      (v) => _set(fromHsv(hsv.withHue(v)))),
                  _slider('التشبع', hsv.saturation * 100, 100,
                      (v) => _set(fromHsv(hsv.withSaturation(v / 100)))),
                  _slider('السطوع', hsv.value * 100, 100,
                      (v) => _set(fromHsv(hsv.withValue(v / 100)))),
                  _slider('أحمر', r.toDouble(), 255,
                      (v) => _set(argb(a, v.round(), g, b))),
                  _slider('أخضر', g.toDouble(), 255,
                      (v) => _set(argb(a, r, v.round(), b))),
                  _slider('أزرق', b.toDouble(), 255,
                      (v) => _set(argb(a, r, g, v.round()))),
                  _slider('العتامة', a * 100 / 255, 100,
                      (v) => _set(argb((v * 255 / 100).round(), r, g, b))),
                  TextField(
                    controller: _hex,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(labelText: 'HEX'),
                    onChanged: (text) {
                      final c = parseHex(text);
                      if (c != null) _set(c, typed: true);
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Expanded(child: Text('ألواني المحفوظة')),
                      TextButton.icon(
                        onPressed: _saved.contains(_color)
                            ? null
                            : () => _store(() => _saved.add(_color)),
                        icon: const Icon(Icons.add),
                        label: const Text('احفظ هذا اللون'),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final c in _saved)
                        _dot(c,
                            onLongPress: () => _store(() => _saved.remove(c))),
                    ],
                  ),
                  if (_saved.isNotEmpty)
                    const Text('اضغط مطولاً على لون محفوظ لحذفه',
                        style: TextStyle(fontSize: 11)),
                ],
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, _color),
              child: const Text('استخدم اللون'),
            ),
          ],
        ),
      ),
    );
  }
}
