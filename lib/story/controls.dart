import 'dart:math';

import 'package:flutter/material.dart';

import '../color_studio.dart';
import '../settings/store.dart';
import '../tools_data.dart';

// قطع لوحات التحكم المدمجة أسفل المحرر

// ألوان اللوحات تتبع المظهر: تلقائي أو فاتح أو غامق
Color get panelColor => Pal.surface;
Color get tileColor => Pal.soft;
const activeColor = Color(0xFF1E6BFF);
Color get chromeFg => Color(Pal.dark ? 0xFFFFFFFF : 0xFF0B1F5C);
Color get chromeMuted => chromeFg.withOpacity(0.7);
Color get chromeAccent => Color(Pal.dark ? 0xFF8FB8FF : 0xFF0F52D9);

// لوحة بعنوان وسهم رجوع، تبقى صغيرة حتى يظل التصميم ظاهراً
class PanelShell extends StatelessWidget {
  const PanelShell(
      {super.key,
      required this.title,
      required this.onBack,
      required this.child,
      this.height = 190});
  final String title;
  final VoidCallback onBack;
  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) => Material(
        color: panelColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        child: SizedBox(
          height: min(height, MediaQuery.of(context).size.height * 0.38) + 36,
          child: Column(children: [
            SizedBox(
              height: 36,
              child: Row(children: [
                IconButton(
                  key: const ValueKey('panel-back'),
                  tooltip: 'رجوع',
                  padding: EdgeInsets.zero,
                  onPressed: onBack,
                  icon: Icon(Icons.arrow_back, color: chromeAccent, size: 22),
                ),
                Text(title,
                    style: TextStyle(
                        color: chromeFg,
                        fontWeight: FontWeight.w800,
                        fontSize: 13)),
              ]),
            ),
            Expanded(child: child),
          ]),
        ),
      );
}

// مربع صغير بأيقونة أو معاينة واسم
class PickTile extends StatelessWidget {
  const PickTile(
      {super.key,
      required this.label,
      required this.onTap,
      this.icon,
      this.preview,
      this.on = false,
      this.width = 62,
      this.height = 58});
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Widget? preview;
  final bool on;
  final double width, height;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(3),
        child: Material(
          color: on ? activeColor.withOpacity(0.18) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: SizedBox(
              width: width,
              height: height,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (preview != null)
                    Expanded(
                        child: Padding(
                            padding: const EdgeInsets.fromLTRB(5, 5, 5, 1),
                            child: Center(child: preview))),
                  if (icon != null)
                    Icon(icon,
                        size: 20,
                        color: on ? chromeAccent : chromeFg),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: on ? chromeAccent : chromeFg,
                            fontSize: 10)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class PickRow extends StatelessWidget {
  const PickRow(this.children, {super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Row(children: children),
      );
}

// مؤشر بقيمة ظاهرة وزري زيادة ونقصان
class ValueBar extends StatelessWidget {
  const ValueBar(
      {super.key,
      required this.icon,
      required this.label,
      required this.value,
      required this.min,
      required this.max,
      required this.onChanged,
      this.step,
      this.show});
  final IconData icon;
  final String label;
  final double value, min, max;
  final double? step;
  final String? show;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(min, max).toDouble();
    final by = step ?? (max - min) / 50;
    Widget button(IconData i, String tip, double delta) => InkResponse(
          radius: 18,
          onTap: () => onChanged((v + delta).clamp(min, max).toDouble()),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Icon(i,
                size: 22,
                color: chromeAccent,
                semanticLabel: '$label $tip'),
          ),
        );
    return SizedBox(
      height: 36,
      child: Row(children: [
        const SizedBox(width: 10),
        Icon(icon, size: 17, color: chromeMuted),
        const SizedBox(width: 6),
        SizedBox(
            width: 52,
            child: Text(label,
                maxLines: 1,
                style: TextStyle(color: chromeFg, fontSize: 11))),
        button(Icons.remove_circle_outline, 'أقل', -by),
        Expanded(
          child: SliderTheme(
            data: const SliderThemeData(
                trackHeight: 3,
                thumbShape: RoundSliderThumbShape(enabledThumbRadius: 8),
                overlayShape: RoundSliderOverlayShape(overlayRadius: 14)),
            child: Slider(min: min, max: max, value: v, onChanged: onChanged),
          ),
        ),
        button(Icons.add_circle_outline, 'أكثر', by),
        SizedBox(
          width: 44,
          child: Text(show ?? '${v.round()}',
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
              style: TextStyle(color: chromeMuted, fontSize: 11)),
        ),
      ]),
    );
  }
}

// دوائر ألوان صغيرة في سطر
class Swatches extends StatelessWidget {
  const Swatches(
      {super.key, required this.onPick, this.current, this.colors = palette});
  final ValueChanged<int> onPick;
  final int? current;
  final List<int> colors;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 34,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          children: [
            for (final c in colors)
              InkWell(
                key: ValueKey('swatch-$c'),
                onTap: () => onPick(c),
                child: Container(
                  width: 28,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: Color(c),
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: c == current ? Colors.amber : chromeFg.withOpacity(0.38),
                        width: c == current ? 3 : 1),
                  ),
                ),
              ),
          ],
        ),
      );
}

// لوحة ألوان مصغرة: سريعة، درجات بالمؤشرات، وألوان مركبة
class ColorPanel extends StatefulWidget {
  const ColorPanel(
      {super.key, required this.color, required this.onColor, this.onBlend});
  final int color;
  final ValueChanged<int> onColor;
  // null يعني أن هذا العنصر لا يقبل الألوان المركبة
  final void Function(List<int>? colors)? onBlend;

  @override
  State<ColorPanel> createState() => _ColorPanelState();
}

class _ColorPanelState extends State<ColorPanel> {
  int _tab = 0;
  late HSVColor _hsv = HSVColor.fromColor(Color(
      widget.color >> 24 == 0 ? 0xFF2D7FF9 : widget.color));
  final _own = <int>[0xFF6C5CE7, 0xFF00C6FF];
  int _slot = 0;

  void _set(int c) {
    setState(() => _hsv = HSVColor.fromColor(Color(c)));
    widget.onColor(c);
  }

  // مؤشر خلفيته التدرج الذي يتحكم فيه
  Widget _track(String label, List<Color> colors, double value,
          ValueChanged<double> change) =>
      SizedBox(
        height: 30,
        child: Row(children: [
          const SizedBox(width: 10),
          SizedBox(
              width: 46,
              child: Text(label,
                  style: TextStyle(color: chromeFg, fontSize: 11))),
          Expanded(
            child: Stack(alignment: Alignment.center, children: [
              Container(
                height: 12,
                margin: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                    gradient: LinearGradient(colors: colors),
                    borderRadius: BorderRadius.circular(8)),
              ),
              SliderTheme(
                data: const SliderThemeData(
                    trackHeight: 0.1,
                    activeTrackColor: Colors.transparent,
                    inactiveTrackColor: Colors.transparent,
                    thumbColor: Colors.white,
                    thumbShape: RoundSliderThumbShape(enabledThumbRadius: 9),
                    overlayShape: RoundSliderOverlayShape(overlayRadius: 14)),
                child: Slider(value: value.clamp(0, 1), onChanged: change),
              ),
            ]),
          ),
          const SizedBox(width: 6),
        ]),
      );

  void _move(HSVColor c) {
    setState(() => _hsv = c);
    widget.onColor(c.toColor().value);
  }

  Widget _mix() {
    final full = _hsv.withSaturation(1).withValue(1).toColor();
    return ListView(padding: EdgeInsets.zero, children: [
      _track(
          'اللون',
          [for (var h = 0; h <= 360; h += 60) HSVColor.fromAHSV(1, h % 360, 1, 1).toColor()],
          _hsv.hue / 360,
          (v) => _move(_hsv
              .withHue(min(359.9, v * 360))
              .withSaturation(max(0.05, _hsv.saturation)))),
      _track('التشبع', [Colors.white, full], _hsv.saturation,
          (v) => _move(_hsv.withSaturation(v))),
      _track('الإضاءة', [Colors.black, full], _hsv.value,
          (v) => _move(_hsv.withValue(v))),
      _track('الشفافية', [Colors.transparent, _hsv.withAlpha(1).toColor()],
          _hsv.alpha, (v) => _move(_hsv.withAlpha(max(0.05, v)))),
      Center(
        child: TextButton.icon(
          onPressed: () async {
            final c = await pickColorStudio(context, _hsv.toColor().value);
            if (c != null && mounted) _set(c);
          },
          icon: const Icon(Icons.tag, size: 16),
          label: Text(hexOf(_hsv.toColor().value),
              textDirection: TextDirection.ltr),
        ),
      ),
    ]);
  }

  Widget _dot(List<int> colors, VoidCallback tap, {Key? key, String? name}) =>
      InkWell(
        key: key,
        onTap: tap,
        child: Column(children: [
          Container(
            width: 36,
            height: 36,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: chromeFg.withOpacity(0.5)),
              gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [for (final c in colors) Color(c)]),
            ),
          ),
          if (name != null)
            Text(name,
                style: TextStyle(color: chromeMuted, fontSize: 9)),
        ]),
      );

  Widget _blends() => ListView(padding: EdgeInsets.zero, children: [
        PickRow([
          for (final (i, b) in colorBlends.entries.indexed)
            _dot(b.value, () => widget.onBlend!(b.value),
                key: ValueKey('blend-$i'), name: b.key),
        ]),
        const SizedBox(height: 4),
        Row(children: [
          const SizedBox(width: 10),
          Text('مزيجك', style: TextStyle(color: chromeFg, fontSize: 11)),
          for (var i = 0; i < 2; i++)
            Container(
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: _slot == i ? Colors.amber : Colors.transparent,
                      width: 2)),
              child: _dot([_own[i], _own[i]], () => setState(() => _slot = i)),
            ),
          const Spacer(),
          FilledButton(
              onPressed: () => widget.onBlend!(List.of(_own)),
              child: const Text('دمج')),
          IconButton(
              tooltip: 'بدون ألوان مركبة',
              onPressed: () => widget.onBlend!(null),
              icon: Icon(Icons.format_color_reset, color: chromeFg)),
        ]),
        Swatches(onPick: (c) => setState(() => _own[_slot] = c)),
      ]);

  @override
  Widget build(BuildContext context) {
    final tabs = [
      'سريعة',
      'درجات',
      if (widget.onBlend != null) 'مركبة',
    ];
    return Column(children: [
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (final (i, t) in tabs.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: InkWell(
              onTap: () => setState(() => _tab = i),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                    color: _tab == i ? activeColor : tileColor,
                    borderRadius: BorderRadius.circular(14)),
                child: Text(t,
                    style: TextStyle(
                        color: _tab == i ? Colors.white : chromeFg,
                        fontSize: 11)),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 6),
      Expanded(
        child: switch (_tab.clamp(0, tabs.length - 1)) {
          0 => ListView(padding: EdgeInsets.zero, children: [
              for (var row = 0; row < 3; row++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Swatches(
                    current: widget.color,
                    onPick: _set,
                    colors: row == 0
                        ? palette
                        : [
                            for (final f in colorFamilies.values)
                              f[row == 1 ? 1 : 3]
                          ],
                  ),
                ),
            ]),
          1 => _mix(),
          _ => _blends(),
        },
      ),
    ]);
  }
}
