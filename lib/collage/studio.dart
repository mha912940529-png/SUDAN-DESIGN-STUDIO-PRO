import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../project_storage.dart';
import 'colors.dart';
import 'layouts.dart';
import 'view.dart';

const collageDraftKey = 'collage_draft';

// يختار صورة أو عدة صور ويحفظها داخل التطبيق
Future<List<String>> pickPhotos({required bool many}) async {
  final picker = ImagePicker();
  final files = many
      ? await picker.pickMultiImage(maxWidth: 1600)
      : [
          if (await picker.pickImage(
                  source: ImageSource.gallery, maxWidth: 1600)
              case final one?)
            one
        ];
  final stamp = DateTime.now().microsecondsSinceEpoch;
  return [
    for (var i = 0; i < files.length; i++)
      await ProjectStorage.saveFile(
          'images', 'collage_${stamp}_$i.jpg', await files[i].readAsBytes())
  ];
}

// استديو الإطارات. يعيد البيانات عند «تم» حين يُفتح من محرر
class CollageStudio extends StatefulWidget {
  const CollageStudio({super.key, this.initial});
  final CollageData? initial;

  @override
  State<CollageStudio> createState() => _CollageStudioState();
}

class _CollageStudioState extends State<CollageStudio> {
  late CollageData d = widget.initial == null
      ? newCollage()
      : _copy(widget.initial!);
  final _undo = <String>[], _redo = <String>[];
  final _shot = GlobalKey();
  String _tab = 'shapes';
  String _target = 'line';
  int? _slot, _swapFrom;
  double _side = 1;
  double _pinchZoom = 1;
  bool _clean = false;

  bool get _standalone => widget.initial == null;

  static CollageData _copy(CollageData data) =>
      (jsonDecode(jsonEncode(data)) as Map).cast<String, dynamic>();

  @override
  void initState() {
    super.initState();
    if (_standalone) _restore();
  }

  // العمل المستقل يُحفظ تلقائياً ويعود عند فتح الاستديو
  Future<void> _restore() async {
    final text =
        (await SharedPreferences.getInstance()).getString(collageDraftKey);
    if (text == null || !mounted) return;
    setState(() => d = (jsonDecode(text) as Map).cast<String, dynamic>());
  }

  Future<void> _keep() async {
    if (!_standalone) return;
    await (await SharedPreferences.getInstance())
        .setString(collageDraftKey, jsonEncode(d));
  }

  void _step() {
    final now = jsonEncode(d);
    if (_undo.isEmpty || _undo.last != now) _undo.add(now);
    if (_undo.length > 60) _undo.removeAt(0);
    _redo.clear();
  }

  void _change(VoidCallback f) {
    _step();
    setState(f);
    _keep();
  }

  void _travel(List<String> from, List<String> to) {
    if (from.isEmpty) return;
    to.add(jsonEncode(d));
    setState(() {
      d = (jsonDecode(from.removeLast()) as Map).cast<String, dynamic>();
      _slot = _swapFrom = null;
    });
    _keep();
  }

  void _message(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Map<String, dynamic>? get _photo => _slot == null
      ? null
      : (photosOf(d)['$_slot'] as Map?)?.cast<String, dynamic>();

  int get _count => layoutById(d['layout'] as String?).slots(0.016).length;

  void _put(int slot, String path) =>
      d['photos']['$slot'] = <String, dynamic>{'path': path};

  Future<void> _pickOne(int slot) async {
    final files = await pickPhotos(many: false);
    if (files.isEmpty || !mounted) return;
    _change(() => _put(slot, files.first));
  }

  // عدة صور دفعة واحدة: تملأ الخانات الفارغة، وإن قلت تكررت
  Future<void> _fill() async {
    final files = await pickPhotos(many: true);
    if (files.isEmpty || !mounted) return;
    _change(() {
      final empty = [
        for (var i = 0; i < _count; i++)
          if (d['photos']['$i'] == null) i
      ];
      final into = empty.isEmpty ? List.generate(_count, (i) => i) : empty;
      for (final (n, slot) in into.indexed) {
        _put(slot, files[n % files.length]);
      }
    });
  }

  void _shuffle() => _change(() {
        final all = [...photosOf(d).values]..shuffle();
        final keys = [...photosOf(d).keys];
        d['photos'] = <String, dynamic>{
          for (var i = 0; i < keys.length; i++) keys[i]: all[i]
        };
      });

  void _surprise() {
    final random = Random();
    const colors = [
      0xFF1F2A8C, 0xFFD4AF37, 0xFF0B6E4F, 0xFFD92D20, 0xFF6A1BB2,
      0xFF111111, 0xFFE64980, 0xFF1098AD
    ];
    _change(() {
      d['layout'] =
          collageLayouts[random.nextInt(collageLayouts.length)].id;
      d['line'] = colors[random.nextInt(colors.length)];
      d['line_grad'] = <String, dynamic>{
        'colors': [d['line'], colors[random.nextInt(colors.length)]],
        'type': 'linear',
        'angle': random.nextInt(360).toDouble(),
      };
      d['pieces'] = <String, dynamic>{};
      d['gap'] = 0.01 + random.nextDouble() * 0.015;
      _slot = null;
    });
  }

  // لون الإطار من متوسط لون الصورة الأولى
  Future<void> _colorFromPhoto() async {
    final paths = collagePhotos(d).toList();
    if (paths.isEmpty) return _message('أضف صورة أولاً');
    final codec = await ui.instantiateImageCodec(
        await File(paths.first).readAsBytes(),
        targetWidth: 24,
        targetHeight: 24);
    final image = (await codec.getNextFrame()).image;
    final data = (await image.toByteData())!.buffer.asUint8List();
    image.dispose();
    var r = 0, g = 0, b = 0;
    for (var i = 0; i < data.length; i += 4) {
      r += data[i];
      g += data[i + 1];
      b += data[i + 2];
    }
    final n = data.length ~/ 4;
    if (!mounted) return;
    final base =
        HSLColor.fromColor(Color.fromARGB(255, r ~/ n, g ~/ n, b ~/ n));
    _change(() {
      d['line'] = base
          .withSaturation(min(1, base.saturation + 0.3))
          .withLightness(0.32)
          .toColor()
          .value;
      d['line_grad'] = <String, dynamic>{
        'colors': [d['line'], base.withLightness(0.62).toColor().value],
        'type': 'linear',
        'angle': 120.0,
      };
    });
  }

  Future<Uint8List> _capture() async {
    setState(() => _clean = true);
    await WidgetsBinding.instance.endOfFrame;
    for (final path in collagePhotos(d)) {
      if (mounted && File(path).existsSync()) {
        await precacheImage(FileImage(File(path)), context);
      }
    }
    await WidgetsBinding.instance.endOfFrame;
    final boundary =
        _shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2048 / _side);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (mounted) setState(() => _clean = false);
    return data!.buffer.asUint8List();
  }

  Future<void> _export() async {
    try {
      final bytes = await _capture();
      final path = await FilePicker.platform.saveFile(
          fileName: 'frame_${DateTime.now().millisecondsSinceEpoch}.png',
          bytes: bytes);
      if (path != null && mounted) _message('تم حفظ الصورة');
    } catch (e) {
      if (mounted) {
        setState(() => _clean = false);
        _message('تعذر التصدير: $e');
      }
    }
  }

  void _tapAt(Offset point) {
    final slots = collageSlots(d, _side);
    final hit = slots.lastIndexWhere((s) => s.contains(point));
    if (hit < 0) return setState(() => _slot = _swapFrom = null);
    final from = _swapFrom;
    if (from != null) {
      _change(() {
        final a = d['photos']['$from'], b = d['photos']['$hit'];
        b == null
            ? (d['photos'] as Map).remove('$from')
            : d['photos']['$from'] = b;
        if (a != null) d['photos']['$hit'] = a;
        _swapFrom = null;
        _slot = hit;
      });
      return;
    }
    // في تبويب الألوان اللمس يختار القطعة للتلوين فقط
    if (_tab == 'colors') {
      return setState(() {
        _slot = hit;
        _target = 'piece';
      });
    }
    setState(() {
      _slot = hit;
      _tab = 'photos';
    });
    if (d['photos']['$hit'] == null) _pickOne(hit);
  }

  Widget _preview() => Center(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: AspectRatio(
            aspectRatio: 1,
            child: LayoutBuilder(builder: (context, box) {
              _side = box.maxWidth;
              return GestureDetector(
                key: const ValueKey('collage-canvas'),
                behavior: HitTestBehavior.opaque,
                onTapUp: (t) => _tapAt(t.localPosition),
                // إصبع يحرك الصورة داخل خانتها، وإصبعان يكبرانها
                onScaleStart: (_) {
                  if (_photo == null) return;
                  _step();
                  _pinchZoom = cNum(_photo!, 'zoom', 1);
                },
                onScaleUpdate: (u) {
                  final photo = _photo;
                  if (photo == null) return;
                  final r = tightBounds(collageSlots(d, _side)[_slot!]);
                  setState(() {
                    final raw = d['photos']['$_slot'] as Map;
                    if (u.pointerCount > 1) {
                      raw['zoom'] = (_pinchZoom * u.scale).clamp(0.5, 5.0);
                    }
                    raw['dx'] =
                        (cNum(raw, 'dx') + u.focalPointDelta.dx / r.width)
                            .clamp(-2.0, 2.0);
                    raw['dy'] =
                        (cNum(raw, 'dy') + u.focalPointDelta.dy / r.height)
                            .clamp(-2.0, 2.0);
                  });
                },
                onScaleEnd: (_) => _keep(),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                      color: const Color(0x11808080),
                      borderRadius: BorderRadius.circular(8)),
                  child: RepaintBoundary(
                    key: _shot,
                    child: CollageView(d,
                        selected: _clean ? null : _slot, adding: !_clean),
                  ),
                ),
              );
            }),
          ),
        ),
      );

  Widget _slider(String key, String label, double min, double max,
          {double fallback = 0, Map? target}) =>
      Row(children: [
        const SizedBox(width: 12),
        SizedBox(
            width: 82,
            child: Text(label, style: const TextStyle(fontSize: 12))),
        Expanded(
          child: Slider(
            key: ValueKey('collage-$key'),
            value: cNum(target ?? d, key, fallback).clamp(min, max),
            min: min,
            max: max,
            onChangeStart: (_) => _step(),
            onChanged: (v) => setState(() {
              target == null ? d[key] = v : d['photos']['$_slot'][key] = v;
            }),
            onChangeEnd: (_) => _keep(),
          ),
        ),
      ]);

  Widget _action(String key, IconData icon, String label, VoidCallback onTap,
          {bool on = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: ActionChip(
          key: ValueKey('collage-$key'),
          avatar: Icon(icon, size: 18),
          label: Text(label, style: const TextStyle(fontSize: 12)),
          backgroundColor:
              on ? Theme.of(context).colorScheme.primaryContainer : null,
          onPressed: onTap,
        ),
      );

  List<Widget> _panel() {
    switch (_tab) {
      case 'shapes':
        final color = Theme.of(context).colorScheme.primary;
        return [
          Wrap(
            alignment: WrapAlignment.center,
            children: [
              for (final l in collageLayouts)
                InkWell(
                  key: ValueKey('layout-${l.id}'),
                  onTap: () => _change(() {
                    d['layout'] = l.id;
                    _slot = _swapFrom = null;
                  }),
                  child: Container(
                    width: 72,
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: d['layout'] == l.id
                            ? color.withOpacity(0.18)
                            : null),
                    child: Column(children: [
                      CustomPaint(
                          size: const Size(48, 48),
                          painter: LayoutIcon(l, color)),
                      Text(l.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 9)),
                    ]),
                  ),
                ),
            ],
          ),
        ];
      case 'photos':
        final photo = _photo;
        return [
          Wrap(alignment: WrapAlignment.center, children: [
            _action('fill', Icons.add_photo_alternate, 'عدة صور مرة واحدة', _fill),
            _action('shuffle', Icons.shuffle, 'خلط الصور', _shuffle),
            if (_slot != null)
              _action('pick', Icons.image,
                  photo == null ? 'صورة للخانة' : 'تغيير الصورة',
                  () => _pickOne(_slot!)),
            if (photo != null) ...[
              _action('swap', Icons.swap_horiz,
                  _swapFrom == null ? 'تبديل المكان' : 'المس الخانة الأخرى',
                  () => setState(() => _swapFrom = _slot),
                  on: _swapFrom != null),
              _action('flip', Icons.flip, 'قلب',
                  () => _change(() => d['photos']['$_slot']['flip'] =
                      photo['flip'] != true)),
              _action('remove', Icons.delete_outline, 'حذف',
                  () => _change(() => (d['photos'] as Map).remove('$_slot'))),
            ],
          ]),
          if (photo != null) ...[
            _slider('zoom', 'تكبير', 0.5, 5, fallback: 1, target: photo),
            _slider('dx', 'يمين/يسار', -2, 2, target: photo),
            _slider('dy', 'أعلى/أسفل', -2, 2, target: photo),
          ] else
            const Padding(
              padding: EdgeInsets.all(10),
              child: Text(
                  'المس خانة لإضافة صورتها، ثم اسحبها بإصبعك أو كبرها بإصبعين.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12)),
            ),
        ];
      case 'frame':
        return [
          _slider('lineW', 'سماكة الخط', 0, 0.03, fallback: 0.008),
          _slider('edgeW', 'الحد الخارجي', 0, 0.04, fallback: 0.014),
          _slider('gap', 'الفراغ', 0, 0.045, fallback: 0.016),
          _slider('shadow', 'الظل الخارجي', 0, 1),
          _slider('inner', 'الظل الداخلي', 0, 1),
          _slider('spread', 'تباعد القطع', 0, 0.35),
          _slider('spin', 'تدوير الشكل', -180, 180),
        ];
      case 'colors':
        return [
          Wrap(alignment: WrapAlignment.center, children: [
            _action('from-photo', Icons.auto_awesome, 'ألوان من الصورة',
                _colorFromPhoto),
          ]),
          CollageColors(
            data: () => d,
            slot: _slot != null && _slot! < _count ? _slot : null,
            slotCount: _count,
            target: _target,
            onTarget: (t) => setState(() => _target = t),
            onStart: _step,
            onChange: _change,
            onLive: () => setState(() {}),
            onEnd: _keep,
          ),
        ];
      default:
        return [
          Wrap(alignment: WrapAlignment.center, children: [
            for (final f in collageFilters.entries)
              _action('filter-${f.key}', Icons.filter_b_and_w, f.value.$1,
                  () => _change(() {
                        d['filter'] = f.key;
                        d['pop'] = false;
                      }),
                  on: d['filter'] == f.key && d['pop'] != true),
            _action('pop', Icons.color_lens, 'إبراز صورة الوسط',
                () => _change(() => d['pop'] = d['pop'] != true),
                on: d['pop'] == true),
            _action('surprise', Icons.casino, 'تصميم مفاجئ', _surprise),
          ]),
        ];
    }
  }

  @override
  Widget build(BuildContext context) {
    const tabs = {
      'shapes': (Icons.filter_vintage, 'الأشكال'),
      'photos': (Icons.photo_library, 'الصور'),
      'frame': (Icons.tune, 'الإطار'),
      'colors': (Icons.palette, 'الألوان'),
      'effects': (Icons.auto_awesome, 'تأثيرات'),
    };
    final tall = MediaQuery.of(context).size.height;
    return Scaffold(
      appBar: AppBar(
        title: const Text('الإطارات المنحنية', style: TextStyle(fontSize: 16)),
        actions: [
          IconButton(
              key: const ValueKey('collage-undo'),
              icon: const Icon(Icons.undo),
              onPressed: () => _travel(_undo, _redo)),
          IconButton(
              key: const ValueKey('collage-redo'),
              icon: const Icon(Icons.redo),
              onPressed: () => _travel(_redo, _undo)),
          IconButton(
              key: const ValueKey('collage-export'),
              tooltip: 'حفظ صورة PNG',
              icon: const Icon(Icons.download),
              onPressed: _export),
          if (!_standalone)
            TextButton(
                key: const ValueKey('collage-done'),
                onPressed: () => Navigator.pop(context, d),
                child: const Text('تم')),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(child: _preview()),
          Row(children: [
            for (final t in tabs.entries)
              Expanded(
                child: InkWell(
                  key: ValueKey('collage-tab-${t.key}'),
                  onTap: () => setState(() => _tab = t.key),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Column(children: [
                      Icon(t.value.$1,
                          color: _tab == t.key
                              ? Theme.of(context).colorScheme.primary
                              : null),
                      Text(t.value.$2, style: const TextStyle(fontSize: 11)),
                    ]),
                  ),
                ),
              ),
          ]),
          SizedBox(
            height: min(260, tall * 0.3),
            // لمس إطار آخر يعيد لوحة الألوان إلى أعلاها
            child: ListView(
                key: ValueKey(
                    'panel-$_tab-${_tab == 'colors' ? _slot : ''}'),
                children: _panel()),
          ),
        ]),
      ),
    );
  }
}
