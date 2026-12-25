import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'background_manager.dart';
import 'color_studio.dart';
import 'element_library.dart';
import 'contour.dart';
import 'photo_ops.dart';
import 'photo_render.dart';
import 'project_storage.dart';
import 'shapes.dart';
import 'smart_cutout.dart';
import 'tools_data.dart';

const cropShapeNames = <String, String>{
  'rect': 'مستطيل',
  'rounded': 'دائري الحواف',
  'circle': 'دائرة',
  'triangle': 'مثلث',
  'diamond': 'معين',
  'pentagon': 'خماسي',
  'hexagon': 'سداسي',
  'octagon': 'ثماني',
  'star': 'نجمة',
  'star6': 'نجمة سداسية',
  'star8': 'نجمة ثمانية',
  'burst': 'انفجار',
  'seal': 'ختم',
  'heart': 'قلب',
  'drop': 'قطرة',
  'cloud': 'سحابة',
  'flower': 'زهرة',
  'shield': 'درع',
  'arch': 'قوس',
  'semicircle': 'نصف دائرة',
  'parallelogram': 'متوازي',
  'trapezoid': 'شبه منحرف',
  'cut_corners': 'زوايا مقصوصة',
  'bubble': 'فقاعة كلام',
  'leaf': 'ورقة',
  'crown': 'تاج',
  'house': 'بيت',
  'arrow': 'سهم',
};

Path _cropOutline(String shape, Size size) =>
    shapePath(shape, size, size.shortestSide * 0.04);

// يقص المنطقة المحددة، وما خارج الشكل يصبح شفافاً
Future<Pixels> cutPixels(Pixels p, Rect crop, String shape) async {
  final cut = await cropPixels(p, crop);
  if (shape == 'rect') return cut;
  return paintPixels(cut, cut.w, cut.h, (canvas, image) {
    canvas
      ..clipPath(_cropOutline(
          shape, Size(cut.w.toDouble(), cut.h.toDouble())))
      ..drawImage(image, Offset.zero, Paint());
  });
}

typedef _Step = ({Pixels base, Recipe recipe});

const _gold = Color(0xFFFFC53D);
const _card = Color(0xFF1B2233);

const _categories = <(String, String, IconData)>[
  ('crop', 'القص', Icons.crop),
  ('resize', 'المقاس', Icons.photo_size_select_large),
  ('position', 'التموضع', Icons.open_with),
  ('mask', 'الأقنعة', Icons.interests),
  ('filters', 'الفلاتر', Icons.filter_vintage),
  ('effects', 'المؤثرات', Icons.auto_awesome),
  ('adjust', 'الضبط', Icons.tune),
  ('color', 'الألوان', Icons.palette),
  ('light', 'الإضاءة', Icons.light_mode),
  ('detail', 'التفاصيل', Icons.details),
  ('rotate', 'التدوير', Icons.rotate_90_degrees_cw),
  ('flip', 'القلب', Icons.flip),
  ('border', 'الحدود', Icons.filter_frames),
  ('draw', 'الرسم', Icons.brush),
  ('background', 'الخلفية', Icons.auto_fix_high),
];

const _adjustIcons = <String, IconData>{
  'brightness': Icons.brightness_6,
  'contrast': Icons.contrast,
  'saturation': Icons.water_drop,
  'exposure': Icons.exposure,
  'gamma': Icons.gradient,
  'fade': Icons.blur_linear,
  'temperature': Icons.thermostat,
  'tint': Icons.colorize,
  'vibrance': Icons.vibration,
  'hue': Icons.color_lens,
  'highlights': Icons.wb_sunny,
  'shadows': Icons.nights_stay,
  'whites': Icons.circle_outlined,
  'blacks': Icons.circle,
  'dehaze': Icons.cloud_off,
  'sharpness': Icons.change_history,
  'clarity': Icons.hd,
  'blur': Icons.blur_on,
  'vignette': Icons.vignette,
};

class PhotoStudio extends StatefulWidget {
  const PhotoStudio({
    super.key,
    required this.path,
    required this.original,
    this.standalone = false,
    this.tab = 'filters',
  });
  final String path;
  final String original;
  // من قسم تعديل الصور: علامة التأكيد تنقل إلى محرر التصميم
  final bool standalone;
  final String tab; // القسم المفتوح أولاً

  @override
  State<PhotoStudio> createState() => _PhotoStudioState();
}

class _PhotoStudioState extends State<PhotoStudio> {
  Pixels? _base; // الأصل بعد العمليات الهندسية
  Pixels? _small; // نسخة مصغرة للمعاينة
  Recipe _recipe = Recipe();
  Pixels? _second; // صورة التعريض المزدوج
  ui.Image? _shown;
  ui.Image? _before;
  final _undo = <_Step>[];
  final _redo = <_Step>[];
  bool _busy = true;
  bool _rendering = false;
  bool _again = false;
  bool _compare = false;

  late String _cat = widget.tab;
  String _shape = 'rect';
  bool _maskTouched = false;
  String _adjust = 'brightness';
  String _effect = '';
  String _filterGroup = 'الكل';
  Map<String, ui.Image> _thumbs = {};
  Set<String> _favorites = {};

  Rect _crop = const Rect.fromLTWH(0, 0, 1, 1);
  double? _ratio;
  bool _lock = true;
  int _corner = -1;
  double _scale = 1, _dx = 0, _dy = 0, _turn = 0, _straighten = 0;
  MaskSpec _mask = MaskSpec();
  String _border = 'solid';
  double _borderWidth = 0.04, _borderRadius = 0;
  int _borderColor = 0xFFFFFFFF;
  final _strokes = <Stroke>[];
  int _ink = 0xFFE74C3C;
  double _pen = 0.015;
  bool _erasing = false;
  double _tolerance = 30;

  @override
  void initState() {
    super.initState();
    _load(widget.path);
    SharedPreferences.getInstance().then((prefs) {
      if (!mounted) return;
      setState(() => _favorites =
          (prefs.getStringList('photo_favorites') ?? const []).toSet());
    });
  }

  @override
  void dispose() {
    _shown?.dispose();
    _before?.dispose();
    for (final t in _thumbs.values) {
      t.dispose();
    }
    super.dispose();
  }

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  // ───── التحميل والمعاينة ─────

  Future<void> _load(String path) async {
    try {
      final pixels = await decodePixels(await File(path).readAsBytes());
      if (!mounted) return;
      _before = await toImage(shrink(pixels, 900));
      await _setBase(pixels);
    } catch (e) {
      _say('تعذر فتح الصورة: $e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _setBase(Pixels base) async {
    _base = base;
    _small = shrink(base, 900);
    _crop = const Rect.fromLTWH(0, 0, 1, 1);
    _ratio = null;
    _shape = 'rect';
    _maskTouched = false;
    for (final t in _thumbs.values) {
      t.dispose();
    }
    _thumbs = {};
    await _refresh();
    if (_cat == 'filters') await _makeThumbs();
  }

  // يعالج المعاينة في الخلفية، وإن تغيرت القيم أثناءها يعيد مرة واحدة
  Future<void> _refresh() async {
    if (_rendering) {
      _again = true;
      return;
    }
    _rendering = true;
    try {
      do {
        _again = false;
        final small = _small;
        if (small == null) break;
        final out = _recipe.isEmpty
            ? small
            : await compute(render,
                (base: small, recipe: _recipe.copy(), second: _second));
        final image = await toImage(out);
        if (!mounted) {
          image.dispose();
          return;
        }
        setState(() {
          _shown?.dispose();
          _shown = image;
        });
      } while (_again);
    } catch (e) {
      _say('تعذرت المعالجة: $e');
    } finally {
      _rendering = false;
    }
  }

  Future<void> _makeThumbs() async {
    final small = _small;
    if (small == null || _thumbs.isNotEmpty) return;
    final tiny = shrink(small, 90);
    final made = <String, ui.Image>{};
    for (final f in filters) {
      made[f.id] = await toImage(await compute(render,
          (base: tiny, recipe: Recipe(filter: f.id), second: null)));
      if (!mounted || !identical(small, _small)) return;
    }
    setState(() => _thumbs = made);
  }

  // ───── التاريخ ─────

  void _remember() {
    _undo.add((base: _base!, recipe: _recipe.copy()));
    if (_undo.length > 12) _undo.removeAt(0);
    _redo.clear();
  }

  Future<void> _travel(List<_Step> from, List<_Step> to) async {
    if (from.isEmpty || _busy) return;
    to.add((base: _base!, recipe: _recipe.copy()));
    final step = from.removeLast();
    _recipe = step.recipe.copy();
    setState(() => _busy = true);
    await _setBase(step.base);
    if (mounted) setState(() => _busy = false);
  }

  // الصورة كاملة الدقة بعد تطبيق الوصفة
  Future<Pixels> _full() async => _recipe.isEmpty
      ? _base!
      : await compute(
          render, (base: _base!, recipe: _recipe.copy(), second: _second));

  // عملية تغيّر الأصل نفسه: قص أو تدوير أو قناع...
  Future<void> _bake(Future<Pixels> Function(Pixels p) job) async {
    if (_busy || _base == null) return;
    setState(() => _busy = true);
    try {
      final next = await job(await _full());
      if (!mounted) return;
      _remember();
      _recipe = Recipe();
      _effect = '';
      await _setBase(next);
    } catch (e) {
      _say('فشلت العملية: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ───── الحفظ والمشاركة ─────

  Future<String> _store(Uint8List bytes, String ext) => ProjectStorage.saveFile(
      'images', '${DateTime.now().microsecondsSinceEpoch}.$ext', bytes);

  Future<void> _export(Future<void> Function(Pixels p) job) async {
    if (_busy || _base == null) return;
    setState(() => _busy = true);
    try {
      await job(await _pending(await _full()));
    } catch (e) {
      _say('تعذر: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // ما عُدّل ولم يُضغط زر تثبيته يُطبق أيضاً عند «تم» والحفظ والمشاركة
  Future<Pixels> _pending(Pixels p) async {
    var out = p;
    if (_scale != 1 || _dx != 0 || _dy != 0 || _turn != 0) {
      out = await placePixels(out, _scale, _dx, _dy, _turn);
    }
    if (_straighten != 0) out = await turnPixels(out, degrees: _straighten);
    if (_strokes.isNotEmpty) out = await drawPixels(out, List.of(_strokes));
    if (_maskTouched) out = await maskPixels(out, _mask);
    if (_crop != const Rect.fromLTWH(0, 0, 1, 1) || _shape != 'rect') {
      out = await cutPixels(out, _crop, _shape);
    }
    return out;
  }

  Future<void> _save(String kind) => _export((p) async {
        final png = kind == 'png';
        final bytes = png
            ? await pngOf(p)
            : await compute(jpgOf, (p, int.parse(kind)));
        final path = await FilePicker.platform.saveFile(
            fileName:
                'image_${DateTime.now().millisecondsSinceEpoch}.${png ? 'png' : 'jpg'}',
            bytes: bytes);
        if (path != null) _say('تم الحفظ');
      });

  Future<void> _toLibrary() => _export((p) async {
        await addElement(await pngOf(p));
        _say('أضيفت إلى مكتبة العناصر');
      });

  Future<void> _share() => _export((p) async {
        final path = await _store(await pngOf(p), 'png');
        await Share.shareXFiles([XFile(path, mimeType: 'image/png')]);
      });

  Future<void> _done() => _export((p) async {
        final path = await _store(await pngOf(p), 'png');
        if (mounted) Navigator.pop(context, (path: path, w: p.w, h: p.h));
      });

  Future<void> _leave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('الخروج دون حفظ؟'),
        content: const Text('ستفقد التعديلات على هذه الصورة'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('متابعة التعديل')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('خروج')),
        ],
      ),
    );
    if (leave != true || !mounted) return;
    setState(() {
      _undo.clear();
      _recipe = Recipe();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.pop(context);
    });
  }

  // ───── إدخال القيم ─────

  Future<(double, double?)?> _askPair(String title, String initial) async {
    final controller = TextEditingController(text: initial);
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: const Text('موافق')),
        ],
      ),
    );
    if (text == null) return null;
    final parts = text.split(RegExp('[x×:*]'));
    final a = double.tryParse(parts[0].trim());
    final b = parts.length > 1 ? double.tryParse(parts[1].trim()) : null;
    if (a == null || a <= 0 || (b != null && b <= 0)) {
      _say('قيمة غير صالحة');
      return null;
    }
    return (a, b);
  }

  // ───── القص ─────

  // أكبر بعد للإطار منسوباً للصورة هو الذي يحدد مقدار التكبير
  double get _cropZoom =>
      (1 / max(_crop.width, _crop.height)).clamp(1.0, 5.0).toDouble();

  void _zoomCrop(double zoom) => setState(() {
        final k = (1 / zoom) / max(_crop.width, _crop.height);
        final w = _crop.width * k, h = _crop.height * k;
        _crop = Rect.fromLTWH(
            (_crop.center.dx - w / 2).clamp(0.0, 1 - w).toDouble(),
            (_crop.center.dy - h / 2).clamp(0.0, 1 - h).toDouble(),
            w,
            h);
      });

  void _setRatio(double? ratio) {
    final p = _base!;
    setState(() {
      _ratio = ratio;
      if (ratio == null) {
        _crop = const Rect.fromLTWH(0, 0, 1, 1);
        return;
      }
      final k = ratio * p.h / p.w; // العرض ÷ الارتفاع بعد التطبيع
      final w = min(1.0, k);
      final h = w / k;
      _crop = Rect.fromLTWH((1 - w) / 2, (1 - h) / 2, w, h);
    });
  }

  void _cropStart(Offset p, Size size) {
    final corners = [
      _crop.topLeft,
      _crop.topRight,
      _crop.bottomLeft,
      _crop.bottomRight,
    ];
    _corner = -1;
    for (var i = 0; i < 4; i++) {
      final c = Offset(corners[i].dx * size.width, corners[i].dy * size.height);
      if ((c - p).distance < 40) _corner = i;
    }
  }

  void _cropDrag(Offset delta, Size size) {
    final dx = delta.dx / size.width;
    final dy = delta.dy / size.height;
    setState(() {
      if (_corner < 0) {
        final left = (_crop.left + dx).clamp(0.0, 1 - _crop.width).toDouble();
        final top = (_crop.top + dy).clamp(0.0, 1 - _crop.height).toDouble();
        _crop = Rect.fromLTWH(left, top, _crop.width, _crop.height);
        return;
      }
      final isLeft = _corner == 0 || _corner == 2;
      final isTop = _corner < 2;
      final ax = isLeft ? _crop.right : _crop.left;
      final ay = isTop ? _crop.bottom : _crop.top;
      final maxW = isLeft ? ax : 1 - ax;
      final maxH = isTop ? ay : 1 - ay;
      var w = (_crop.width + (isLeft ? -dx : dx))
          .clamp(min(0.05, maxW), maxW)
          .toDouble();
      var h = (_crop.height + (isTop ? -dy : dy))
          .clamp(min(0.05, maxH), maxH)
          .toDouble();
      if (_ratio != null) {
        final k = _ratio! * _base!.h / _base!.w;
        h = w / k;
        if (h > maxH) {
          h = maxH;
          w = h * k;
        }
      }
      _crop = Rect.fromLTWH(isLeft ? ax - w : ax, isTop ? ay - h : ay, w, h);
    });
  }

  // ───── المعاينة ─────

  Widget _preview() {
    final image = _compare ? _before : _shown;
    if (image == null) return const SizedBox();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: AspectRatio(
          aspectRatio: image.width / image.height,
          child: LayoutBuilder(
            builder: (context, box) {
              final size = box.biggest;
              Offset rel(Offset o) =>
                  Offset(o.dx / size.width, o.dy / size.height);
              Widget picture = RawImage(image: image, fit: BoxFit.fill);
              if (_cat == 'position' && !_compare) {
                picture = ClipRect(
                  child: Transform.translate(
                    offset: Offset(_dx * size.width, _dy * size.height),
                    child: Transform.rotate(
                      angle: _turn * pi / 180,
                      child: Transform.scale(scale: _scale, child: picture),
                    ),
                  ),
                );
              }
              if (_cat == 'rotate' && !_compare) {
                picture = Transform.rotate(
                    angle: _straighten * pi / 180, child: picture);
              }
              return GestureDetector(
                onPanStart: (d) {
                  if (_cat == 'crop') _cropStart(d.localPosition, size);
                  if (_cat == 'draw') {
                    setState(() => _strokes.add(Stroke(_ink, _pen)
                      ..points.add(rel(d.localPosition))));
                  }
                },
                onPanUpdate: (d) {
                  switch (_cat) {
                    case 'crop':
                      _cropDrag(d.delta, size);
                    case 'draw':
                      setState(() =>
                          _strokes.last.points.add(rel(d.localPosition)));
                    case 'mask':
                      setState(() {
                        _maskTouched = true;
                        _mask.center += rel(d.delta);
                      });
                    case 'position':
                      setState(() {
                        _dx += d.delta.dx / size.width;
                        _dy += d.delta.dy / size.height;
                      });
                  }
                },
                onTapUp: _cat == 'background' && _erasing
                    ? (d) {
                        final at = rel(d.localPosition);
                        _bake((p) => compute(
                            eraseAt, (p, at.dx, at.dy, _tolerance)));
                      }
                    : null,
                child: CustomPaint(
                  // المربعات تُظهر الأجزاء الشفافة
                  painter: CheckerPainter(),
                  foregroundPainter: _compare ? null : _overlay(),
                  child: picture,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  CustomPainter? _overlay() => switch (_cat) {
        'crop' => CropPainter(_crop, _shape),
        'mask' => MaskPainter(_mask),
        'draw' => StrokePainter(_strokes),
        _ => null,
      };

  // ───── عناصر اللوحة ─────

  Widget _slider(String label, double value, double min, double max,
          ValueChanged<double> onChanged,
          {VoidCallback? onStart, VoidCallback? onEnd, String? text}) =>
      Row(
        children: [
          SizedBox(
              width: 74,
              child: Text(label, style: const TextStyle(fontSize: 12))),
          Expanded(
            child: Slider(
              value: value.clamp(min, max).toDouble(),
              min: min,
              max: max,
              onChanged: onChanged,
              onChangeStart: onStart == null ? null : (_) => onStart(),
              onChangeEnd: onEnd == null ? null : (_) => onEnd(),
            ),
          ),
          SizedBox(
              width: 40,
              child: Text(text ?? '${value.round()}',
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: _gold))),
        ],
      );

  Widget _scroll(List<Widget> children, [double height = 40]) => SizedBox(
        height: height,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final c in children)
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3), child: c),
          ],
        ),
      );

  Widget _chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        onSelected: (_) => onTap(),
      );

  Widget _tile(IconData icon, String label, VoidCallback onTap,
          {bool active = false}) =>
      InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 72,
          decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: active ? _gold : Colors.transparent, width: 1.5)),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22, color: active ? _gold : Colors.white),
              const SizedBox(height: 2),
              FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(label, style: const TextStyle(fontSize: 11))),
            ],
          ),
        ),
      );

  Widget _apply(String label, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: FilledButton(
            onPressed: _busy ? null : onTap, child: Text(label)),
      );

  Widget _colors(int selected, ValueChanged<int> onPick) => _scroll([
        IconButton(
          tooltip: 'استوديو الألوان',
          icon: const Icon(Icons.colorize),
          onPressed: () async {
            final c = await pickColorStudio(context, selected);
            if (c != null && mounted) onPick(c);
          },
        ),
        for (final c in palette)
          InkWell(
            onTap: () => onPick(c),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: selected == c ? _gold : Colors.white24,
              child: CircleAvatar(radius: 13, backgroundColor: Color(c)),
            ),
          ),
      ]);

  // ───── لوحة كل قسم ─────

  List<Widget> _cropPanel() {
    final p = _base!;
    final ratios = <String, double?>{
      'حر': null,
      'الأصلي': p.w / p.h,
      '1:1': 1,
      '4:5': 4 / 5,
      '3:4': 3 / 4,
      '9:16': 9 / 16,
      '16:9': 16 / 9,
    };
    final w = (_crop.width * p.w).round(), h = (_crop.height * p.h).round();
    return [
      _scroll([
        for (final e in cropShapeNames.entries)
          InkWell(
            onTap: () {
              setState(() => _shape = e.key);
              // الأشكال المتناظرة تبدأ بمربع حتى لا تتمطط
              if (const ['circle', 'star', 'star6', 'star8', 'seal', 'burst',
                      'heart', 'octagon', 'flower'].contains(e.key)) {
                _setRatio(1);
              }
            },
            child: SizedBox(
              width: 58,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomPaint(
                    size: const Size.square(30),
                    painter: CropShapeIcon(e.key,
                        _shape == e.key ? Colors.amber : Colors.blueGrey),
                  ),
                  Text(e.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 9)),
                ],
              ),
            ),
          ),
      ], 52),
      _scroll([
        for (final e in ratios.entries)
          _chip(e.key, _ratio == e.value, () => _setRatio(e.value)),
        _chip('نسبة مخصصة', false, () async {
          final v = await _askPair('النسبة (العرض:الطول)', '3:2');
          if (v != null) _setRatio(v.$1 / (v.$2 ?? 1));
        }),
      ]),
      Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          TextButton.icon(
            onPressed: () async {
              final v =
                  await _askPair('المقاس بالبكسل (العرض×الطول)', '$w×$h');
              if (v == null) return;
              final cw = min(1.0, v.$1 / p.w);
              final ch = min(1.0, (v.$2 ?? v.$1) / p.h);
              setState(() {
                _ratio = null;
                _crop = Rect.fromLTWH((1 - cw) / 2, (1 - ch) / 2, cw, ch);
              });
            },
            icon: const Icon(Icons.straighten, size: 18),
            label: Text('$w × $h بكسل'),
          ),
          IconButton(
            tooltip: _lock ? 'النسبة مقفلة' : 'النسبة حرة',
            icon: Icon(_ratio != null ? Icons.lock : Icons.lock_open),
            onPressed: () => setState(() => _ratio =
                _ratio == null ? _crop.width * p.w / (_crop.height * p.h) : null),
          ),
          TextButton(
              onPressed: () => _setRatio(null), child: const Text('إعادة ضبط')),
        ],
      ),
      _slider('تكبير', _cropZoom, 1, 5, _zoomCrop,
          text: '${_cropZoom.toStringAsFixed(1)}×'),
      // معاينة الناتج بعد التكبير
      if (_shown != null)
        SizedBox(
          height: 90,
          child: Center(
            child: AspectRatio(
              aspectRatio: _crop.width * p.w / (_crop.height * p.h),
              child: CustomPaint(
                  painter: CropResultPainter(_shown!, _crop, _shape)),
            ),
          ),
        ),
      _apply('قص الآن', () => _bake((p) => cutPixels(p, _crop, _shape))),
    ];
  }

  List<Widget> _resizePanel() {
    final p = _base!;
    void toSide(int side) {
      final k = side / max(p.w, p.h);
      _bake((p) => resizePixels(p, (p.w * k).round(), (p.h * k).round()));
    }

    return [
      Text('المقاس الحالي: ${p.w} × ${p.h} بكسل'),
      const SizedBox(height: 8),
      _scroll([
        for (final side in const [2048, 1440, 1080, 720, 512])
          _chip('$side', max(p.w, p.h) == side, () => toSide(side)),
      ]),
      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('قفل النسبة'),
          Switch(value: _lock, onChanged: (v) => setState(() => _lock = v)),
          const SizedBox(width: 12),
          OutlinedButton(
            onPressed: () async {
              final v = await _askPair(
                  _lock ? 'العرض بالبكسل' : 'العرض×الطول بالبكسل',
                  _lock ? '${p.w}' : '${p.w}×${p.h}');
              if (v == null) return;
              final w = v.$1.round().clamp(1, 4000).toInt();
              final h = (_lock ? w * p.h / p.w : v.$2 ?? p.h.toDouble())
                  .round()
                  .clamp(1, 4000)
                  .toInt();
              await _bake((p) => resizePixels(p, w, h));
            },
            child: const Text('مقاس مخصص'),
          ),
        ],
      ),
    ];
  }

  List<Widget> _positionPanel() => [
        _slider('التكبير', _scale * 100, 20, 300,
            (v) => setState(() => _scale = v / 100)),
        _slider('الدوران', _turn, -180, 180, (v) => setState(() => _turn = v)),
        const Text('اسحب الصورة لتحريكها', style: TextStyle(fontSize: 11)),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
                onPressed: () => setState(() {
                      _scale = 1;
                      _turn = _dx = _dy = 0;
                    }),
                child: const Text('إعادة ضبط')),
            _apply('تثبيت الموضع', () async {
              await _bake((p) => placePixels(p, _scale, _dx, _dy, _turn));
              if (mounted) {
                setState(() {
                  _scale = 1;
                  _turn = _dx = _dy = 0;
                });
              }
            }),
          ],
        ),
      ];

  void _touchMask(VoidCallback change) => setState(() {
        _maskTouched = true;
        change();
      });

  List<Widget> _maskPanel() => [
        _scroll([
          for (final e in maskNames.entries)
            _chip(e.value, _mask.shape == e.key,
                () => _touchMask(() => _mask.shape = e.key)),
          _chip('كل الأشكال', !maskNames.containsKey(_mask.shape), () async {
            final shape = await pickShape(context);
            if (shape == null || !mounted) return;
            if (isLineShape(shape)) {
              _say('اختر شكلاً مغلقاً، الخطوط لا تصلح قناعاً');
              return;
            }
            _touchMask(() => _mask.shape = shape);
          }),
        ]),
        _slider('الحجم', _mask.size * 100, 10, 150,
            (v) => _touchMask(() => _mask.size = v / 100)),
        _slider('الدوران', _mask.angle, -180, 180,
            (v) => _touchMask(() => _mask.angle = v)),
        _slider('نعومة الحواف', _mask.feather * 100, 0, 100,
            (v) => _touchMask(() => _mask.feather = v / 100)),
        _slider('الشفافية', _mask.opacity * 100, 10, 100,
            (v) => _touchMask(() => _mask.opacity = v / 100)),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('عكس القناع'),
            Switch(
                value: _mask.invert,
                onChanged: (v) => _touchMask(() => _mask.invert = v)),
            TextButton(
                onPressed: () => setState(() {
                      _mask = MaskSpec();
                      _maskTouched = false;
                    }),
                child: const Text('إعادة ضبط')),
            _apply('تطبيق القناع', () => _bake((p) => maskPixels(p, _mask))),
          ],
        ),
      ];

  Future<void> _favorite(String id) async {
    setState(() => _favorites.contains(id)
        ? _favorites.remove(id)
        : _favorites.add(id));
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('photo_favorites', _favorites.toList());
  }

  void _setFilter(String id) {
    if (_recipe.filter == id) return;
    _remember();
    setState(() {
      _recipe.filter = id;
      _recipe.strength = 1;
    });
    _refresh();
  }

  List<Widget> _filterPanel() {
    final groups = <String>{'الكل', 'المفضلة', for (final f in filters) f.group};
    final list = [
      for (final f in filters)
        if (_filterGroup == 'الكل' ||
            (_filterGroup == 'المفضلة' && _favorites.contains(f.id)) ||
            f.group == _filterGroup)
          f,
    ];
    Widget card(String id, String name, ui.Image? thumb) => InkWell(
          onTap: () => _setFilter(id),
          onLongPress: id.isEmpty ? null : () => _favorite(id),
          child: SizedBox(
            width: 66,
            child: Column(
              children: [
                Container(
                  width: 62,
                  height: 62,
                  decoration: BoxDecoration(
                    color: _card,
                    border: Border.all(
                        color: _recipe.filter == id
                            ? _gold
                            : Colors.transparent,
                        width: 2),
                  ),
                  child: thumb == null
                      ? Icon(id.isEmpty ? Icons.block : Icons.image)
                      : RawImage(image: thumb, fit: BoxFit.cover),
                ),
                Text('${_favorites.contains(id) ? '★ ' : ''}$name',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10)),
              ],
            ),
          ),
        );
    return [
      _scroll([
        for (final g in groups)
          _chip(g, _filterGroup == g, () => setState(() => _filterGroup = g)),
      ]),
      const SizedBox(height: 4),
      _scroll([
        card('', 'بدون', null),
        for (final f in list) card(f.id, f.name, _thumbs[f.id]),
      ], 80),
      if (_recipe.filter.isNotEmpty)
        _slider('قوة الفلتر', _recipe.strength * 100, 0, 100, (v) {
          setState(() => _recipe.strength = v / 100);
          _refresh();
        }, onStart: _remember)
      else
        const Text('اضغط مطولاً على فلتر لإضافته للمفضلة',
            style: TextStyle(fontSize: 11, color: Colors.white54)),
    ];
  }

  Future<void> _addEffect(String id) async {
    if (_recipe.effects.any((e) => e.$1 == id)) {
      setState(() => _effect = id);
      return;
    }
    if (id == 'double') {
      final path = await BackgroundManager.fromGallery();
      if (path == null) return;
      final second =
          await decodePixels(await File(path).readAsBytes(), maxSide: 1600);
      if (!mounted) return;
      _second = second;
    }
    _remember();
    setState(() {
      _recipe.effects.add((id, 0.5));
      _effect = id;
    });
    await _refresh();
  }

  List<Widget> _effectPanel() {
    final active = _recipe.effects;
    final index = active.indexWhere((e) => e.$1 == _effect);
    void change(VoidCallback fn) {
      _remember();
      setState(fn);
      _refresh();
    }

    return [
      _scroll([
        for (final e in effects.entries)
          _chip(e.value, _effect == e.key, () => _addEffect(e.key)),
      ]),
      if (index >= 0) ...[
        _slider('الشدة', active[index].$2 * 100, 0, 100, (v) {
          setState(() => active[index] = (_effect, v / 100));
          _refresh();
        }, onStart: _remember),
      ],
      if (active.isNotEmpty) ...[
        const Text('المؤثرات المطبقة بالترتيب',
            style: TextStyle(fontSize: 11, color: Colors.white54)),
        for (var i = 0; i < active.length; i++)
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => setState(() => _effect = active[i].$1),
                  child: Text('${i + 1}. ${effects[active[i].$1]}',
                      style: TextStyle(
                          color: i == index ? _gold : Colors.white)),
                ),
              ),
              IconButton(
                tooltip: 'قدّم',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.arrow_upward, size: 18),
                onPressed: i == 0
                    ? null
                    : () => change(
                        () => active.insert(i - 1, active.removeAt(i))),
              ),
              IconButton(
                tooltip: 'احذف المؤثر',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.delete_outline, size: 18),
                onPressed: () => change(() {
                  active.removeAt(i);
                  _effect = '';
                }),
              ),
            ],
          ),
      ],
    ];
  }

  List<Widget> _adjustPanel(String group) {
    final list = adjustments.where((a) => a.group == group).toList();
    final current =
        list.firstWhere((a) => a.key == _adjust, orElse: () => list.first);
    final value = _recipe.adjust[current.key] ?? 0;
    return [
      _scroll([
        for (final a in list)
          _tile(_adjustIcons[a.key]!, a.label,
              () => setState(() => _adjust = a.key),
              active: a.key == current.key ||
                  (_recipe.adjust[a.key] ?? 0) != 0),
      ], 58),
      _slider(current.label, value, current.min, 100, (v) {
        setState(() => _recipe.adjust[current.key] = v.roundToDouble());
        _refresh();
      }, onStart: _remember),
      TextButton(
        onPressed: value == 0
            ? null
            : () {
                _remember();
                setState(() => _recipe.adjust.remove(current.key));
                _refresh();
              },
        child: const Text('إعادة ضبط هذه القيمة'),
      ),
    ];
  }

  List<Widget> _rotatePanel() => [
        _scroll([
          _tile(Icons.rotate_left, '90° يسار',
              () => _bake((p) => turnPixels(p, degrees: -90))),
          _tile(Icons.rotate_right, '90° يمين',
              () => _bake((p) => turnPixels(p, degrees: 90))),
          _tile(Icons.sync, '180°',
              () => _bake((p) => turnPixels(p, degrees: 180))),
        ], 58),
        _slider('تعديل الميل', _straighten, -45, 45,
            (v) => setState(() => _straighten = v)),
        _apply('تطبيق الزاوية', () async {
          final degrees = _straighten;
          setState(() => _straighten = 0);
          await _bake((p) => turnPixels(p, degrees: degrees));
        }),
      ];

  List<Widget> _flipPanel() => [
        _scroll([
          _tile(Icons.flip, 'قلب أفقي',
              () => _bake((p) => turnPixels(p, flipH: true))),
          _tile(Icons.swap_vert, 'قلب رأسي',
              () => _bake((p) => turnPixels(p, flipV: true))),
        ], 58),
      ];

  List<Widget> _borderPanel() => [
        _scroll([
          for (final e in borderStyles.entries)
            _chip(e.value, _border == e.key,
                () => setState(() => _border = e.key)),
        ]),
        _slider('السمك', _borderWidth * 100, 1, 15,
            (v) => setState(() => _borderWidth = v / 100)),
        _slider('استدارة', _borderRadius * 100, 0, 20,
            (v) => setState(() => _borderRadius = v / 100)),
        _colors(_borderColor, (c) => setState(() => _borderColor = c)),
        _apply(
            'أضف الإطار',
            () => _bake((p) => borderPixels(
                p, _border, _borderWidth, _borderRadius, _borderColor))),
      ];

  List<Widget> _drawPanel() => [
        _colors(_ink, (c) => setState(() => _ink = c)),
        _slider('سمك القلم', _pen * 1000, 3, 60,
            (v) => setState(() => _pen = v / 1000)),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
                onPressed: _strokes.isEmpty
                    ? null
                    : () => setState(_strokes.removeLast),
                child: const Text('مسح آخر خط')),
            _apply('تثبيت الرسم', () async {
              final strokes = List.of(_strokes);
              if (strokes.isEmpty) return;
              await _bake((p) => drawPixels(p, strokes));
              if (mounted) setState(_strokes.clear);
            }),
          ],
        ),
      ];

  List<Widget> _backgroundPanel() => [
        _apply(
            'إزالة الخلفية بالذكاء الاصطناعي',
            () => _bake((p) async =>
                decodePixels(await smartCutout(await pngOf(p))))),
        const SizedBox(height: 6),
        _apply(
            'إزالة الخلفية البيضاء تلقائياً',
            () => _bake((p) async {
                  final png = await compute(
                      removeWhiteBackground, await pngOf(p));
                  if (png == null) throw Exception('تعذرت المعالجة');
                  return decodePixels(png);
                })),
        const SizedBox(height: 6),
        _chip('مسح باللمس', _erasing,
            () => setState(() => _erasing = !_erasing)),
        if (_erasing) ...[
          const Text('المس اللون الذي تريد مسحه من الصورة'),
          _slider('الحساسية', _tolerance, 5, 100,
              (v) => setState(() => _tolerance = v)),
        ],
      ];

  List<Widget> _panel() => switch (_cat) {
        'crop' => _cropPanel(),
        'resize' => _resizePanel(),
        'position' => _positionPanel(),
        'mask' => _maskPanel(),
        'filters' => _filterPanel(),
        'effects' => _effectPanel(),
        'adjust' || 'color' || 'light' || 'detail' => _adjustPanel(_cat),
        'rotate' => _rotatePanel(),
        'flip' => _flipPanel(),
        'border' => _borderPanel(),
        'draw' => _drawPanel(),
        _ => _backgroundPanel(),
      };

  Widget _categoryBar() {
    Widget item((String, String, IconData) c) => Expanded(
          child: InkWell(
            onTap: () {
              setState(() {
                _cat = c.$1;
                _erasing = false;
              });
              if (c.$1 == 'filters') _makeThumbs();
            },
            child: SizedBox(
              height: 46,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(c.$3,
                      size: 22, color: _cat == c.$1 ? _gold : Colors.white),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(c.$2,
                        style: TextStyle(
                            fontSize: 10,
                            color: _cat == c.$1 ? _gold : Colors.white70)),
                  ),
                ],
              ),
            ),
          ),
        );
    return Container(
      color: const Color(0xFF11161F),
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Column(
        children: [
          Row(children: [for (final c in _categories.take(8)) item(c)]),
          Row(children: [
            for (final c in _categories.skip(8)) item(c),
            if (widget.standalone)
              item(('design', 'نص وطبقات', Icons.text_fields)),
          ]),
        ],
      ),
    );
  }

  Widget _action(IconData icon, String tip, VoidCallback? onTap) => IconButton(
        tooltip: tip,
        visualDensity: VisualDensity.compact,
        icon: Icon(icon),
        onPressed: onTap,
      );

  @override
  Widget build(BuildContext context) {
    final ready = _base != null && !_busy;
    final dirty = _undo.isNotEmpty || !_recipe.isEmpty;
    // «نص وطبقات» ليس لوحة: يعتمد الصورة وينتقل إلى محرر التصميم
    if (_cat == 'design') {
      _cat = 'filters';
      WidgetsBinding.instance.addPostFrameCallback((_) => _done());
    }
    return PopScope(
      canPop: !dirty,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _leave();
      },
      child: Theme(
        data: ThemeData(
          colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF1E6BFF), brightness: Brightness.dark),
          useMaterial3: true,
        ),
        child: Scaffold(
          backgroundColor: const Color(0xFF0B0F16),
          body: SafeArea(
            child: Column(
              children: [
                Row(
                  children: [
                    _action(Icons.arrow_back, 'رجوع',
                        () => Navigator.maybePop(context)),
                    const Spacer(),
                    _action(
                        Icons.undo,
                        'تراجع',
                        !ready || _undo.isEmpty
                            ? null
                            : () => _travel(_undo, _redo)),
                    _action(
                        Icons.redo,
                        'إعادة',
                        !ready || _redo.isEmpty
                            ? null
                            : () => _travel(_redo, _undo)),
                    GestureDetector(
                      onTapDown: (_) => setState(() => _compare = true),
                      onTapUp: (_) => setState(() => _compare = false),
                      onTapCancel: () => setState(() => _compare = false),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text('قبل',
                            style: TextStyle(
                                color: _compare ? _gold : Colors.white)),
                      ),
                    ),
                    _action(Icons.share, 'مشاركة', ready ? _share : null),
                    _action(Icons.bookmark_add, 'للعناصر',
                        ready ? _toLibrary : null),
                    PopupMenuButton<String>(
                      tooltip: 'حفظ في الهاتف',
                      enabled: ready,
                      icon: const Icon(Icons.download),
                      onSelected: _save,
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                            value: 'png', child: Text('PNG (يحفظ الشفافية)')),
                        PopupMenuItem(
                            value: '95', child: Text('JPG جودة عالية')),
                        PopupMenuItem(
                            value: '80', child: Text('JPG جودة متوسطة')),
                        PopupMenuItem(value: '60', child: Text('JPG حجم صغير')),
                      ],
                    ),
                    _action(Icons.check, 'تم', ready ? _done : null),
                  ],
                ),
                SizedBox(
                    height: 3,
                    child: _busy ? const LinearProgressIndicator() : null),
                Expanded(child: _preview()),
                if (_base != null)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height * 0.27),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: _panel(),
                      ),
                    ),
                  ),
                _categoryBar(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CropResultPainter extends CustomPainter {
  CropResultPainter(this.image, this.crop, this.shape);
  final ui.Image image;
  final Rect crop;
  final String shape;

  @override
  void paint(Canvas canvas, Size size) {
    if (shape != 'rect') canvas.clipPath(_cropOutline(shape, size));
    canvas.drawImageRect(
        image,
        Rect.fromLTWH(crop.left * image.width, crop.top * image.height,
            crop.width * image.width, crop.height * image.height),
        Offset.zero & size,
        Paint()..filterQuality = FilterQuality.medium);
  }

  @override
  bool shouldRepaint(CropResultPainter old) =>
      old.crop != crop || old.image != image || old.shape != shape;
}

class CropShapeIcon extends CustomPainter {
  CropShapeIcon(this.shape, this.color);
  final String shape;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    shape == 'rect'
        ? canvas.drawRect(Offset.zero & size, paint)
        : canvas.drawPath(_cropOutline(shape, size), paint);
  }

  @override
  bool shouldRepaint(CropShapeIcon old) =>
      old.shape != shape || old.color != color;
}

class CropPainter extends CustomPainter {
  CropPainter(this.crop, this.shape);
  final Rect crop;
  final String shape;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTRB(crop.left * size.width, crop.top * size.height,
        crop.right * size.width, crop.bottom * size.height);
    final outline = shape == 'rect'
        ? (Path()..addRect(r))
        : _cropOutline(shape, r.size).shift(r.topLeft);
    canvas.drawPath(
      Path.combine(PathOperation.difference,
          Path()..addRect(Offset.zero & size), outline),
      Paint()..color = Colors.black54,
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white;
    canvas.drawRect(r, line);
    if (shape != 'rect') canvas.drawPath(outline, line);
    // خطوط الأثلاث
    line
      ..strokeWidth = 0.7
      ..color = Colors.white60;
    for (var i = 1; i < 3; i++) {
      final x = r.left + r.width * i / 3, y = r.top + r.height * i / 3;
      canvas.drawLine(Offset(x, r.top), Offset(x, r.bottom), line);
      canvas.drawLine(Offset(r.left, y), Offset(r.right, y), line);
    }
    for (final c in [r.topLeft, r.topRight, r.bottomLeft, r.bottomRight]) {
      canvas.drawCircle(c, 9, Paint()..color = Colors.blueAccent);
    }
  }

  @override
  bool shouldRepaint(CropPainter old) =>
      old.crop != crop || old.shape != shape;
}

class MaskPainter extends CustomPainter {
  MaskPainter(this.mask);
  final MaskSpec mask;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = mask.path(size);
    final all = Path()..addRect(Offset.zero & size);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawPath(
      mask.invert
          ? outline
          : Path.combine(PathOperation.difference, all, outline),
      Paint()..color = Colors.black54,
    );
    canvas.drawPath(
        outline,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = _gold);
    canvas.restore();
  }

  @override
  bool shouldRepaint(MaskPainter old) => true;
}

class StrokePainter extends CustomPainter {
  StrokePainter(this.strokes);
  final List<Stroke> strokes;

  @override
  void paint(Canvas canvas, Size size) => paintStrokes(canvas, size, strokes);

  @override
  bool shouldRepaint(StrokePainter old) => true;
}
