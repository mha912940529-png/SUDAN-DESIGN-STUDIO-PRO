import 'package:flutter/material.dart';

// مقاسات التصميم: بطاقات تعرض الشكل الحقيقي، ومقاس مخصص بمعاينة مباشرة

class PageSize {
  const PageSize(this.name, this.icon, this.pxW, this.pxH, this.group);
  final String name, group;
  final IconData icon;
  final int pxW, pxH;

  // وحدات اللوحة: الضلع الأطول 800 حتى تبقى الخطوط والعناصر متناسقة
  double get w => pxW >= pxH ? 800 : 800 * pxW / pxH;
  double get h => pxH >= pxW ? 800 : 800 * pxH / pxW;
}

const pageSizes = <PageSize>[
  PageSize('ستوري', Icons.amp_stories, 1080, 1920, 'ستوري وحالة'),
  PageSize('حالة واتساب', Icons.chat, 1080, 1920, 'ستوري وحالة'),
  PageSize('غلاف ريلز', Icons.movie, 1080, 1920, 'ستوري وحالة'),
  PageSize('منشور مربع', Icons.crop_square, 1080, 1080, 'منشورات'),
  PageSize('منشور طولي', Icons.crop_portrait, 1080, 1350, 'منشورات'),
  PageSize('منشور عرضي', Icons.crop_landscape, 1920, 1080, 'منشورات'),
  PageSize('غلاف فيسبوك', Icons.panorama, 1640, 624, 'أغلفة'),
  PageSize('غلاف يوتيوب', Icons.ondemand_video, 2048, 1152, 'أغلفة'),
  PageSize('غلاف إكس', Icons.view_day, 1500, 500, 'أغلفة'),
  PageSize('صورة يوتيوب', Icons.smart_display, 1280, 720, 'أغلفة'),
  PageSize('A4 طولي', Icons.description, 2480, 3508, 'طباعة'),
  PageSize('A5 إعلان', Icons.article, 1748, 2480, 'طباعة'),
  PageSize('بطاقة عمل', Icons.badge, 1050, 600, 'طباعة'),
  PageSize('دعوة', Icons.mail, 1500, 2100, 'طباعة'),
];

Future<PageSize?> pickPageSize(BuildContext context) =>
    showModalBottomSheet<PageSize>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151A22),
      builder: (_) => const SizePicker(),
    );

class SizePicker extends StatefulWidget {
  const SizePicker({super.key});

  @override
  State<SizePicker> createState() => _SizePickerState();
}

class _SizePickerState extends State<SizePicker> {
  String _group = pageSizes.first.group;
  bool _custom = false;
  double _w = 1080, _h = 1920;

  static const _ink = Colors.white;

  Widget _shape(num w, num h, {Widget? child, bool on = false}) => Center(
        child: AspectRatio(
          aspectRatio: w / h,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: on
                      ? const [Color(0xFFEC008C), Color(0xFFF09819)]
                      : const [Color(0xFF6C5CE7), Color(0xFF2D7FF9)]),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white38),
            ),
            child: child,
          ),
        ),
      );

  Widget _chip(String label, bool on, VoidCallback tap) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: ChoiceChip(
            label: Text(label), selected: on, onSelected: (_) => tap()),
      );

  Widget _presets() => GridView.count(
        crossAxisCount: 3,
        padding: const EdgeInsets.all(10),
        childAspectRatio: 0.72,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: [
          for (final s in pageSizes)
            if (s.group == _group)
              InkWell(
                onTap: () => Navigator.pop(context, s),
                child: Column(children: [
                  Expanded(
                      child: _shape(s.pxW, s.pxH,
                          child: Icon(s.icon, color: _ink, size: 20))),
                  const SizedBox(height: 4),
                  Text(s.name,
                      maxLines: 1,
                      style: const TextStyle(color: _ink, fontSize: 12)),
                  Text('${s.pxW}×${s.pxH}',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                          color: Colors.white54, fontSize: 10)),
                ]),
              ),
        ],
      );

  Widget _slider(String label, double value, ValueChanged<double> change) =>
      Row(children: [
        SizedBox(
            width: 48,
            child: Text(label, style: const TextStyle(color: _ink))),
        IconButton(
            onPressed: () => change((value - 10).clamp(200, 4000)),
            icon: const Icon(Icons.remove_circle, color: _ink)),
        Expanded(
          child: Slider(
              min: 200, max: 4000, value: value, onChanged: change),
        ),
        IconButton(
            onPressed: () => change((value + 10).clamp(200, 4000)),
            icon: const Icon(Icons.add_circle, color: _ink)),
        SizedBox(
            width: 40,
            child: Text('${value.round()}',
                style: const TextStyle(color: _ink, fontSize: 12))),
      ]);

  Widget _customSize() => Padding(
        padding: const EdgeInsets.all(10),
        child: Column(children: [
          Expanded(child: _shape(_w, _h, on: true)),
          const SizedBox(height: 8),
          _slider('العرض', _w,
              (v) => setState(() => _w = v.roundToDouble())),
          _slider('الطول', _h,
              (v) => setState(() => _h = v.roundToDouble())),
          Row(children: [
            IconButton(
              tooltip: 'تبديل العرض والطول',
              onPressed: () => setState(() {
                final t = _w;
                _w = _h;
                _h = t;
              }),
              icon: const Icon(Icons.screen_rotation, color: _ink),
            ),
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.pop(
                    context,
                    PageSize('مخصص', Icons.tune, _w.round(), _h.round(),
                        'مخصص')),
                child: Text('استخدم ${_w.round()}×${_h.round()}'),
              ),
            ),
          ]),
        ]),
      );

  @override
  Widget build(BuildContext context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(context).size.height * 0.68,
          child: Column(children: [
            Row(children: [
              IconButton(
                  tooltip: 'رجوع',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, color: _ink)),
              const Text('مقاس التصميم',
                  style: TextStyle(
                      color: _ink,
                      fontWeight: FontWeight.bold,
                      fontSize: 16)),
            ]),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (final g in {for (final s in pageSizes) s.group})
                    _chip(
                        g,
                        !_custom && _group == g,
                        () => setState(() {
                              _group = g;
                              _custom = false;
                            })),
                  _chip('مقاس مخصص', _custom,
                      () => setState(() => _custom = true)),
                ],
              ),
            ),
            Expanded(child: _custom ? _customSize() : _presets()),
          ]),
        ),
      );
}
