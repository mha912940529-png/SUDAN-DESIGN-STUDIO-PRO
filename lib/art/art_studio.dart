import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../background_manager.dart';
import '../photo_render.dart';
import '../project_storage.dart';
import '../settings/store.dart';
import '../shapes.dart';
import '../smart_cutout.dart';
import 'art_layers.dart';
import 'art_render.dart';

typedef ArtPick = Future<String?> Function(bool camera);
typedef ArtCutout = Future<Uint8List> Function(Uint8List bytes);

Future<String?> _pickPhoto(bool camera) =>
    camera ? BackgroundManager.fromCamera() : BackgroundManager.fromGallery();

const _knobs = <String, (String, IconData)>{
  'strength': ('قوة التأثير', Icons.bolt),
  'color': ('كثافة الألوان', Icons.invert_colors),
  'density': ('كثافة الرش', Icons.grain),
  'brush': ('حجم الفرشاة', Icons.brush),
  'detail': ('التفاصيل', Icons.details),
  'sharpness': ('الحدة', Icons.change_history),
  'abstraction': ('التجريد', Icons.blur_on),
  'spread': ('التوزيع', Icons.scatter_plot),
  'palette': ('الألوان', Icons.palette),
  'background': ('الخلفية', Icons.wallpaper),
  'personSize': ('حجم الشخص', Icons.photo_size_select_large),
  'personX': ('موضع الشخص', Icons.swap_horiz),
};

const _backColors = [
  0xFFF3E9D7, 0xFF111111, 0xFFE63946, 0xFFFFB703, 0xFF1B7F4B, 0xFF0F52D9,
  0xFF6A1FD0, 0xFFBFE3F0,
];

typedef _Step = (ArtStyle, ArtParams, List<ArtLayer>);

// استوديو التحويل الفني: صورة، ثم نمط، ثم ضبط، ثم تصدير
class ArtStudio extends StatefulWidget {
  const ArtStudio(
      {super.key,
      this.path,
      this.pick = _pickPhoto,
      this.cutout = smartCutout,
      this.previewSide = 900});
  final String? path;
  final ArtPick pick;
  final ArtCutout cutout;
  final int previewSide;

  @override
  State<ArtStudio> createState() => _ArtStudioState();
}

class _ArtStudioState extends State<ArtStudio> {
  ArtSource? _source;
  ui.Image? _result;
  final _extras = <ui.Image>[];
  ArtStyle _style = artStyles.first;
  ArtParams _params = const ArtParams();
  String _knob = 'density';
  String _group = artGroups.first;
  String? _status; // ما يجري الآن
  String? _cutError;
  String? _renderError;
  bool _original = false; // المقارنة بالأصل
  bool _rendering = false;
  bool _again = false;
  String? _path;
  // الطبقات المضافة: القائمة لا تعدل في مكانها بل تستبدل، ليصح التراجع
  List<ArtLayer> _layers = const [];
  bool _layersOpen = false;
  int? _picked; // رقم الطبقة المختارة
  int _nextId = 1;
  String _layerKnob = 'size';
  // صور الطبقات تبقى ما دام التراجع قد يرجع إليها
  final _layerImages = <ui.Image>[];
  ArtLayer? _gestureStart;
  Offset _gestureFocal = Offset.zero;
  // خطوات سابقة ولاحقة: النمط مع ضبطه وطبقاته
  final _undo = <_Step>[];
  final _redo = <_Step>[];
  String? _lastTag;
  DateTime _lastChange = DateTime(0);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final path = widget.path;
    if (path != null) _load(path);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _result?.dispose();
    _source?.photo.dispose();
    _source?.cutout?.dispose();
    for (final e in [..._extras, ..._layerImages]) {
      e.dispose();
    }
    super.dispose();
  }

  void _say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      // تطفو فوق أدوات الضبط حتى لا تغطيها
      ..showSnackBar(SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 210),
          duration: const Duration(seconds: 3),
          content: Text(text)));
  }

  Future<ui.Image> _decode(Uint8List bytes) async =>
      toImage(await decodePixels(bytes, maxSide: 2000));

  Future<void> _choose(bool camera) async {
    try {
      final path = await widget.pick(camera);
      if (path != null) await _load(path);
    } catch (e) {
      _say('تعذر فتح الصورة: $e');
    }
  }

  Future<void> _load(String path) async {
    _path = path;
    setState(() => _status = 'جارٍ فتح الصورة');
    try {
      final bytes = await File(path).readAsBytes();
      final photo = await _decode(bytes);
      if (!mounted) return;
      setState(() => _status = 'جارٍ فصل الشخص عن الخلفية');
      ui.Image? cut;
      String? error;
      try {
        cut = await _decode(await widget.cutout(bytes));
      } catch (e) {
        error = '$e'.replaceFirst('Exception: ', '');
      }
      final source = await ArtSource.create(photo, cut);
      if (!mounted) return;
      final old = _source;
      _undo.clear();
      _redo.clear();
      setState(() {
        _source = source;
        _cutError = error;
        _status = null;
        _result?.dispose();
        _result = null;
        // بدون قص تبقى أنماط الرسم متاحة
        if (cut == null && _style.subject) _select(_first('رسم فني'));
      });
      old?.photo.dispose();
      old?.cutout?.dispose();
      await _render();
    } catch (e) {
      if (!mounted) return;
      setState(() => _status = null);
      _say('تعذر فتح الصورة: $e');
    }
  }

  Future<void> _retryCutout() async {
    final path = _path;
    if (path != null) await _load(path);
  }

  ArtStyle _first(String group) => artStyles.firstWhere((s) => s.group == group);

  void _select(ArtStyle style) {
    _style = style;
    _group = style.group;
    if (!style.knobs.contains(_knob)) {
      _knob = style.knobs.contains('density') ? 'density' : style.knobs.first;
    }
  }

  void _chooseStyle(ArtStyle style) {
    if (style.subject && _source?.cutout == null) {
      _say('هذا النمط يحتاج فصل الشخص، ولم ينجح لهذه الصورة');
      return;
    }
    if (style.id == _style.id) return;
    _remember();
    setState(() => _select(style));
    _render();
  }

  // السحب المتواصل لنفس المؤشر يحسب خطوة واحدة
  void _remember([String? tag]) {
    final now = DateTime.now();
    final same = tag != null &&
        tag == _lastTag &&
        now.difference(_lastChange) < const Duration(milliseconds: 700);
    _lastTag = tag;
    _lastChange = now;
    if (same) return;
    _undo.add((_style, _params, _layers));
    if (_undo.length > 60) _undo.removeAt(0);
    _redo.clear();
  }

  void _travel(List<_Step> from, List<_Step> to) {
    if (from.isEmpty) return;
    to.add((_style, _params, _layers));
    final (style, params, layers) = from.removeLast();
    _lastTag = null;
    setState(() {
      _select(style);
      _params = params;
      _layers = layers;
    });
    _render();
  }

  void _change(ArtParams params) {
    _remember(_knob);
    setState(() => _params = params);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 220), _render);
  }

  // عملية رسم واحدة في كل مرة، وآخر إعداد هو الذي يظهر
  Future<void> _render() async {
    final source = _source;
    if (source == null || !mounted) return;
    if (_rendering) {
      _again = true;
      return;
    }
    if (_style.id == 'dx_photo' && _extras.isEmpty) {
      setState(() {
        _result?.dispose();
        _result = null;
        _renderError = 'أضف صورة ثانية ليتم دمجها داخل الشخص';
      });
      return;
    }
    setState(() {
      _rendering = true;
      _renderError = null;
    });
    final style = _style;
    try {
      final image = await renderArt(source, style, _params,
          maxSide: widget.previewSide, extras: _extras, layers: _layers);
      if (!mounted || source != _source) {
        image.dispose();
      } else {
        _result?.dispose();
        _result = image;
      }
    } catch (e) {
      _renderError = 'تعذر تطبيق النمط: $e';
    }
    if (!mounted) return;
    setState(() => _rendering = false);
    if (_again) {
      _again = false;
      await _render();
    }
  }

  Future<void> _addExtra() async {
    if (_extras.length >= 3) return _say('الحد ثلاث صور إضافية');
    try {
      final path = await widget.pick(false);
      if (path == null) return;
      final image = await _decode(await File(path).readAsBytes());
      if (!mounted) return image.dispose();
      setState(() => _extras.add(image));
      await _render();
    } catch (e) {
      _say('تعذر فتح الصورة: $e');
    }
  }

  void _clearExtras() {
    for (final e in _extras) {
      e.dispose();
    }
    setState(_extras.clear);
    _render();
  }

  // ───── الطبقات ─────

  ArtLayer? get _current {
    for (final l in _layers) {
      if (l.id == _picked) return l;
    }
    return null;
  }

  void _setLayers(List<ArtLayer> layers, [String? tag]) {
    _remember(tag);
    setState(() => _layers = layers);
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 120), _render);
  }

  void _edit(ArtLayer layer, [String? tag]) => _setLayers(
      [for (final l in _layers) l.id == layer.id ? layer : l], tag);

  void _add(ArtLayer layer) {
    _picked = _nextId++;
    _setLayers([..._layers, layer.copyWith(id: _picked)]);
  }

  Future<T?> _sheet<T>(String title, List<(T, IconData, String)> options) =>
      showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.of(ctx).size.height * 0.7),
            child: ListView(shrinkWrap: true, children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w800)),
              ),
              for (final (value, icon, label) in options)
                ListTile(
                    dense: true,
                    leading: Icon(icon),
                    title: Text(label),
                    onTap: () => Navigator.pop(ctx, value)),
            ]),
          ),
        ),
      );

  Future<ui.Image?> _layerImage({bool cut = false}) async {
    try {
      final path = await widget.pick(false);
      if (path == null) return null;
      var bytes = await File(path).readAsBytes();
      if (cut) {
        setState(() => _status = 'جارٍ قص الخلفية');
        bytes = await widget.cutout(bytes);
      }
      final image = await _decode(bytes);
      if (!mounted) {
        image.dispose();
        return null;
      }
      _layerImages.add(image);
      return image;
    } catch (e) {
      _say('تعذر فتح الصورة: ${'$e'.replaceFirst('Exception: ', '')}');
      return null;
    } finally {
      if (mounted) setState(() => _status = null);
    }
  }

  // لوحة جاهزة: خلفية دافئة وخريطة بغروب ومشهد داخل الشخص
  void _template() {
    if (_source?.cutout == null) {
      return _say('اللوحة الأفريقية تحتاج فصل الشخص، ولم ينجح لهذه الصورة');
    }
    _remember();
    final layers = africanLayers(_nextId);
    _nextId += layers.length;
    setState(() {
      _select(artStyles.firstWhere((s) => s.id == 'plain'));
      _group = _style.group;
      _params = _params.copyWith(
          background: 'desert', personSize: 0.88, personX: 0.56, color: 1.1);
      _layers = layers;
      _picked = layers.first.id;
    });
    _render();
  }

  Future<void> _addLayer() async {
    final kind = await _sheet('أضف طبقة', [
      ('template', Icons.auto_awesome, 'لوحة أفريقية جاهزة'),
      for (final e in artStickers.entries) (e.key, Icons.category, e.value),
      ('shape', Icons.interests, 'شكل من أشكال التطبيق'),
      ('full', Icons.landscape, 'مشهد داخل الشخص'),
      ('image', Icons.image, 'صورة من الهاتف كما هي'),
      ('cut', Icons.content_cut, 'صورة من الهاتف بعد قص خلفيتها'),
    ]);
    if (kind == null || !mounted) return;
    switch (kind) {
      case 'template':
        _template();
      case 'shape':
        final shape = await pickShape(context);
        if (shape != null && mounted) {
          _add(ArtLayer(id: 0, shape: shape, fill: 'sunset', size: 0.8));
        }
      case 'full':
        _add(const ArtLayer(
            id: 0, shape: 'full', fill: 'sunset', place: 'inside', fade: true));
      case 'image' || 'cut':
        final image = await _layerImage(cut: kind == 'cut');
        if (image != null) {
          _add(ArtLayer(id: 0, shape: 'image', photo: image, place: 'front'));
        }
      case 'africa':
        _add(const ArtLayer(id: 0, shape: 'africa', fill: 'sunset', size: 0.9));
      default:
        _add(ArtLayer(
            id: 0,
            shape: kind,
            color: kind == 'sun' ? 0xFFFFB703 : 0xFF1B0A05,
            size: 0.3,
            y: 0.3));
    }
  }

  Future<void> _chooseFill(ArtLayer l) async {
    final fill = await _sheet('تعبئة الشكل', [
      for (final e in artFills.entries) (e.key, Icons.format_color_fill, e.value)
    ]);
    if (fill == null || !mounted) return;
    var layer = l.copyWith(fill: fill);
    if (fill == 'photo') {
      final image = await _layerImage();
      if (image == null) return;
      layer = layer.copyWith(photo: image);
    }
    _edit(layer);
  }

  Future<void> _choosePlace(ArtLayer l) async {
    final place = await _sheet('مكان الطبقة', [
      for (final e in artPlaces.entries) (e.key, Icons.layers, e.value)
    ]);
    if (place != null) _edit(l.copyWith(place: place));
  }

  Future<void> _chooseBlend(ArtLayer l) async {
    final blend = await _sheet('طريقة الدمج', [
      for (final e in artBlends.entries) (e.key, Icons.blur_on, e.value.$1)
    ]);
    if (blend != null) _edit(l.copyWith(blend: blend));
  }

  void _move(ArtLayer l, int step) {
    final list = [..._layers];
    final i = list.indexWhere((x) => x.id == l.id);
    final j = i + step;
    if (j < 0 || j >= list.length) return;
    list.insert(j, list.removeAt(i));
    _setLayers(list);
  }

  Widget _layerPanel() {
    final l = _current;
    final full = l?.shape == 'full';
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (l != null) ...[
        SizedBox(
          height: 48,
          child: Row(children: [
            for (final (id, name) in [
              if (!full) ('size', 'الحجم'),
              if (!full) ('angle', 'الدوران'),
              ('opacity', 'الشفافية'),
            ])
              TextButton(
                style: TextButton.styleFrom(
                    minimumSize: const Size(44, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 6)),
                onPressed: () => setState(() => _layerKnob = id),
                child: Text(name,
                    style: TextStyle(
                        fontSize: 12,
                        color: (full ? 'opacity' : _layerKnob) == id
                            ? _accent
                            : _ink)),
              ),
            Expanded(child: _layerSlider(l, full ? 'opacity' : _layerKnob)),
          ]),
        ),
        if (l.fill == 'color' && l.shape != 'image')
          _row([
            for (final c in const [0xFF1B0A05, 0xFFFFFFFF, ..._backColors])
              _dot(c, l.color == c, () => _edit(l.copyWith(color: c))),
          ], height: 44),
        _row([
          if (l.shape != 'image')
            _item(Icons.format_color_fill, artFills[l.fill]!,
                () => _chooseFill(l),
                key: const ValueKey('layer-fill')),
          _item(Icons.flip_to_back, artPlaces[l.place]!, () => _choosePlace(l),
              key: const ValueKey('layer-place')),
          _item(Icons.delete_outline, 'حذف',
              () => _setLayers([..._layers]..removeWhere((x) => x.id == l.id)),
              key: const ValueKey('layer-delete')),
          _item(Icons.blur_on, 'دمج: ${artBlends[l.blend]!.$1}',
              () => _chooseBlend(l)),
          _item(Icons.gradient, 'تلاشي', () => _edit(l.copyWith(fade: !l.fade)),
              active: l.fade),
          if (!full)
            _item(Icons.flip, 'قلب', () => _edit(l.copyWith(flip: !l.flip))),
          _item(Icons.arrow_upward, 'للأمام', () => _move(l, 1)),
          _item(Icons.arrow_downward, 'للخلف', () => _move(l, -1)),
          _item(
              Icons.copy,
              'نسخ',
              () => _add(l.copyWith(
                  x: min(1, l.x + 0.08), y: min(1, l.y + 0.05)))),
        ]),
      ] else
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
              _layers.isEmpty
                  ? 'أضف شكلاً أو صورة، ثم حركها بإصبعك على العمل'
                  : 'اختر طبقة من الشريط لتعديلها',
              style: TextStyle(color: _ink)),
        ),
      const Divider(height: 1),
      _row([
        _item(Icons.add_circle, 'أضف طبقة', _addLayer,
            key: const ValueKey('layer-add'), active: true),
        for (final x in _layers)
          _item(x.shape == 'image' ? Icons.image : Icons.category, x.label,
              () => setState(() => _picked = x.id),
              key: ValueKey('layer-${x.id}'), active: x.id == _picked),
      ], key: const ValueKey('layer-list')),
    ]);
  }

  Widget _layerSlider(ArtLayer l, String knob) {
    final (value, low, high) = switch (knob) {
      'size' => (l.size, 0.03, 1.6),
      'angle' => (l.angle, -pi, pi),
      _ => (l.opacity, 0.05, 1.0),
    };
    return Slider(
      key: ValueKey('layer-slider-$knob'),
      value: value.clamp(low, high).toDouble(),
      min: low,
      max: high,
      onChanged: (v) => _edit(
          switch (knob) {
            'size' => l.copyWith(size: v),
            'angle' => l.copyWith(angle: v),
            _ => l.copyWith(opacity: v),
          },
          '$knob-${l.id}'),
    );
  }

  // السحب بإصبع يحرك الطبقة المختارة، وبإصبعين يكبرها ويدورها
  Widget _handle(Widget child) {
    if (!_layersOpen) return child;
    return LayoutBuilder(
      builder: (ctx, box) => GestureDetector(
        key: const ValueKey('layer-drag'),
        onScaleStart: (d) {
          final l = _current;
          _gestureStart = l == null || l.shape == 'full' ? null : l;
          _gestureFocal = d.localFocalPoint;
          if (_gestureStart != null) _remember();
        },
        onScaleUpdate: (d) {
          final start = _gestureStart;
          if (start == null) return;
          final move = d.localFocalPoint - _gestureFocal;
          final next = start.copyWith(
              x: (start.x + move.dx / box.maxWidth).clamp(0.0, 1.0).toDouble(),
              y: (start.y + move.dy / box.maxHeight).clamp(0.0, 1.0).toDouble(),
              size: (start.size * d.scale).clamp(0.03, 1.6).toDouble(),
              angle: start.angle + d.rotation);
          setState(() => _layers = [
                for (final l in _layers) l.id == next.id ? next : l
              ]);
          _render();
        },
        child: child,
      ),
    );
  }

  // ما لم يُصدّر من تعديلات، حتى لا يضيع بالرجوع
  _Step? _exported;
  bool get _unsaved =>
      (_layers.isNotEmpty || _undo.isNotEmpty) &&
      _exported != (_style, _params, _layers);

  Future<void> _leave() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تطلع بدون حفظ؟'),
        content: const Text('التعديلات والطبقات ما محفوظة وبتضيع'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('أكمل الشغل')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('اطلع')),
        ],
      ),
    );
    if (yes == true && mounted) Navigator.pop(context);
  }

  // ───── التصدير ─────

  Future<Uint8List?> _full(String format) async {
    final source = _source!;
    final side = min(2000, max(source.photo.width, source.photo.height));
    final image = await renderArt(source, _style, _params,
        maxSide: side, extras: _extras, layers: _layers);
    if (format == 'png') {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data!.buffer.asUint8List();
    }
    return compute(jpgOf, (await readPixels(image), 94));
  }

  Future<void> _export(String action) async {
    if (_source == null || _status != null) return;
    var format = 'png';
    if (action == 'save') {
      final picked = await showModalBottomSheet<String>(
        context: context,
        builder: (ctx) => SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final (id, title, note) in const [
              ('png', 'PNG', 'أعلى جودة، ويحفظ الشفافية'),
              ('jpg', 'JPG', 'حجم أصغر'),
            ])
              ListTile(
                  leading: const Icon(Icons.image),
                  title: Text(title),
                  subtitle: Text(note),
                  onTap: () => Navigator.pop(ctx, id)),
          ]),
        ),
      );
      if (picked == null) return;
      format = picked;
    }
    setState(() => _status = 'جارٍ تجهيز الصورة بالدقة الكاملة');
    try {
      final bytes = (await _full(format))!;
      final name = 'art_${DateTime.now().millisecondsSinceEpoch}.$format';
      if (action == 'save') {
        final path =
            await FilePicker.platform.saveFile(fileName: name, bytes: bytes);
        if (path != null) {
          _exported = (_style, _params, _layers);
          _say('تم الحفظ');
        }
      } else if (action == 'share') {
        final folder = await getTemporaryDirectory();
        final file = File('${folder.path}/$name');
        await file.writeAsBytes(bytes);
        await Share.shareXFiles([XFile(file.path, mimeType: 'image/png')]);
        _exported = (_style, _params, _layers);
      } else {
        final path = await ProjectStorage.saveFile('images', name, bytes);
        final size = await decodeImageFromList(bytes);
        final result = (path: path, w: size.width, h: size.height);
        size.dispose();
        if (mounted) Navigator.pop(context, result);
      }
    } catch (e) {
      _say('تعذر التصدير: $e');
    }
    if (mounted) setState(() => _status = null);
  }

  // ───── الواجهة ─────

  Color get _accent => Color(Pal.dark ? 0xFF4D8DFF : 0xFF0F52D9);
  Color get _ink => Color(Pal.dark ? 0xFFFFFFFF : 0xFF0B1F5C);

  Widget _item(IconData icon, String label, VoidCallback onTap,
      {bool active = false, Key? key, bool enabled = true}) {
    final color =
        !enabled ? _ink.withOpacity(0.35) : (active ? _accent : _ink);
    return InkResponse(
      key: key,
      onTap: onTap,
      radius: 34,
      child: SizedBox(
        width: 76,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: color),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: color)),
            ),
            Container(
                width: 18,
                height: 2,
                color: active ? _accent : Colors.transparent),
          ],
        ),
      ),
    );
  }

  Widget _top(IconData icon, String label, VoidCallback? onTap) {
    final color = onTap == null ? _ink.withOpacity(0.3) : _ink;
    final button = InkResponse(
      onTap: onTap,
      radius: 28,
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, size: 23, color: color, textDirection: TextDirection.ltr),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label,
              style: TextStyle(
                  fontSize: 10, fontWeight: FontWeight.w700, color: color)),
        ),
      ]),
    );
    return label == 'رجوع'
        ? SizedBox(width: 56, child: button)
        : Expanded(child: button);
  }

  Widget _row(List<Widget> items, {double height = 52, Key? key}) => SizedBox(
        height: height,
        child: ListView(
          key: key,
          scrollDirection: Axis.horizontal,
          children: items,
        ),
      );

  static const _styleIcons = {
    'رش الألوان': Icons.format_paint,
    'سيلويت': Icons.person,
    'دمج مزدوج': Icons.layers,
    'رسم فني': Icons.brush,
  };

  Widget _dot(int color, bool on, VoidCallback onTap) => InkWell(
        onTap: onTap,
        child: Container(
          width: 30,
          height: 30,
          margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 7),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color(color),
            border: Border.all(
                color: on ? _accent : Colors.grey, width: on ? 3 : 1),
          ),
        ),
      );

  Widget _control() {
    final p = _params;
    if (_knob == 'palette') {
      return _row([
        for (final name in artPalettes.keys)
          TextButton(
            onPressed: () => _change(p.copyWith(palette: name)),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final c in artPalettes[name]!.take(3))
                Container(width: 8, height: 14, color: Color(c)),
              const SizedBox(width: 4),
              Text(name,
                  style: TextStyle(
                      color: p.palette == name ? _accent : _ink,
                      fontWeight: p.palette == name
                          ? FontWeight.w800
                          : FontWeight.w500)),
            ]),
          ),
      ], height: 48);
    }
    if (_knob == 'background') {
      return _row([
        for (final (id, name) in const [
          ('white', 'بيضاء'),
          ('transparent', 'شفافة'),
          ('color', 'ملونة'),
          ('desert', 'لوحة دافئة'),
        ])
          TextButton(
            onPressed: () => _change(p.copyWith(background: id)),
            child: Text(name,
                style: TextStyle(
                    color: p.background == id ? _accent : _ink,
                    fontWeight: p.background == id
                        ? FontWeight.w800
                        : FontWeight.w500)),
          ),
        if (p.background == 'color')
          for (final c in _backColors)
            _dot(c, p.backgroundColor == c,
                () => _change(p.copyWith(backgroundColor: c))),
      ], height: 48);
    }
    final value = switch (_knob) {
      'strength' => p.strength,
      'color' => p.color,
      'density' => p.density,
      'brush' => p.brush,
      'detail' => p.detail,
      'sharpness' => p.sharpness,
      'abstraction' => p.abstraction,
      'personSize' => p.personSize,
      'personX' => p.personX,
      _ => p.spread,
    };
    final low = _knob == 'personSize' ? 0.4 : 0.0;
    final top = _knob == 'color' ? 2.0 : 1.0;
    return SizedBox(
      height: 48,
      child: Row(children: [
        const SizedBox(width: 12),
        Text(_knobs[_knob]!.$1,
            style: TextStyle(color: _ink, fontWeight: FontWeight.w800)),
        Expanded(
          child: Slider(
            key: ValueKey('slider-$_knob'),
            value: value.clamp(low, top).toDouble(),
            min: low,
            max: top,
            onChanged: (v) => _change(switch (_knob) {
              'strength' => p.copyWith(strength: v),
              'color' => p.copyWith(color: v),
              'density' => p.copyWith(density: v),
              'brush' => p.copyWith(brush: v),
              'detail' => p.copyWith(detail: v),
              'sharpness' => p.copyWith(sharpness: v),
              'abstraction' => p.copyWith(abstraction: v),
              'personSize' => p.copyWith(personSize: v),
              'personX' => p.copyWith(personX: v),
              _ => p.copyWith(spread: v),
            }),
          ),
        ),
        Text('${(value * 100).round()}%', style: TextStyle(color: _ink)),
        const SizedBox(width: 12),
      ]),
    );
  }

  Widget _preview() {
    final source = _source!;
    final shown = _original ? source.photo : _result;
    final checker = _params.background == 'transparent' &&
        _style.knobs.contains('background');
    return Stack(children: [
      Positioned.fill(
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Center(
            child: shown == null
                ? Text(_renderError ?? 'جارٍ الرسم',
                    textAlign: TextAlign.center, style: TextStyle(color: _ink))
                : AspectRatio(
                    aspectRatio: shown.width / shown.height,
                    child: _handle(CustomPaint(
                      painter: checker && !_original ? _Checker() : null,
                      child: RawImage(
                          key: const ValueKey('art-preview'),
                          image: shown,
                          fit: BoxFit.contain),
                    )),
                  ),
          ),
        ),
      ),
      if (_rendering)
        const Positioned(
            top: 0, left: 0, right: 0, child: LinearProgressIndicator()),
      // يعرض الأصل ما دام الإصبع على الزر
      Positioned(
        bottom: 10,
        left: 10,
        child: Listener(
          onPointerDown: (_) => setState(() => _original = true),
          onPointerUp: (_) => setState(() => _original = false),
          onPointerCancel: (_) => setState(() => _original = false),
          child: Chip(
              key: const ValueKey('compare'),
              avatar: const Icon(Icons.compare, size: 18),
              label: Text(_original ? 'الأصل' : 'اضغط للمقارنة')),
        ),
      ),
      if (_style.id == 'dx_photo')
        Positioned(
          bottom: 10,
          right: 10,
          child: Row(children: [
            ActionChip(
                avatar: const Icon(Icons.add_photo_alternate, size: 18),
                label: Text('أضف صورة (${_extras.length})'),
                onPressed: _addExtra),
            if (_extras.isNotEmpty)
              IconButton(
                  tooltip: 'مسح الصور المضافة',
                  onPressed: _clearExtras,
                  icon: const Icon(Icons.delete_outline)),
          ]),
        ),
    ]);
  }

  Widget _start() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.auto_awesome, size: 56, color: _accent),
            const SizedBox(height: 12),
            Text('اختر صورة واضحة لشخص أو منظر',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: _ink, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            FilledButton.icon(
                onPressed: () => _choose(false),
                icon: const Icon(Icons.photo_library),
                label: const Text('من المعرض')),
            TextButton.icon(
                onPressed: () => _choose(true),
                icon: const Icon(Icons.photo_camera),
                label: const Text('من الكاميرا')),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final ready = _source != null;
    final busy = _status != null;
    return PopScope(
      canPop: !_unsaved,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        titleSpacing: 4,
        title: SizedBox(
          height: 54,
          child: Row(children: [
            _top(Icons.arrow_back, 'رجوع', () => Navigator.maybePop(context)),
            if (ready) ...[
              _top(Icons.undo, 'تراجع',
                  busy || _undo.isEmpty ? null : () => _travel(_undo, _redo)),
              _top(Icons.redo, 'إعادة',
                  busy || _redo.isEmpty ? null : () => _travel(_redo, _undo)),
              _top(Icons.photo_library_outlined, 'صورة',
                  busy ? null : () => _choose(false)),
              _top(Icons.dashboard_customize_outlined, 'للتصميم',
                  busy ? null : () => _export('use')),
              _top(Icons.share_outlined, 'مشاركة',
                  busy ? null : () => _export('share')),
              _top(Icons.file_download_outlined, 'حفظ',
                  busy ? null : () => _export('save')),
            ] else ...[
              const SizedBox(width: 12),
              Text('التحويل الفني',
                  style: TextStyle(
                      color: _ink, fontSize: 16, fontWeight: FontWeight.w800)),
            ],
          ]),
        ),
      ),
      body: SafeArea(
        child: Stack(children: [
          if (!ready)
            _start()
          else
            Column(children: [
              if (_cutError != null)
                Material(
                  color: Colors.amber.shade100,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Row(children: [
                      Expanded(
                        child: Text(
                            'لم ينجح فصل الشخص، فالمتاح أنماط «رسم فني». $_cutError',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.black87)),
                      ),
                      TextButton(
                          onPressed: busy ? null : _retryCutout,
                          child: const Text('أعد المحاولة')),
                    ]),
                  ),
                ),
              Expanded(child: _preview()),
              if (_layersOpen) _layerPanel(),
              if (!_layersOpen) _control(),
              if (!_layersOpen) _row([
                for (final k in _knobs.keys)
                  if (_style.knobs.contains(k))
                    _item(_knobs[k]!.$2, _knobs[k]!.$1,
                        () => setState(() => _knob = k),
                        key: ValueKey('knob-$k'), active: _knob == k),
                if (_style.knobs.contains('spread'))
                  _item(Icons.casino, 'توزيع جديد',
                      () => _change(_params.copyWith(seed: _params.seed + 1))),
              ]),
              const Divider(height: 1),
              if (!_layersOpen) _row([
                for (final s in artStyles)
                  if (s.group == _group)
                    _item(_styleIcons[s.group]!, s.name, () => _chooseStyle(s),
                        key: ValueKey('style-${s.id}'),
                        active: s.id == _style.id,
                        enabled: !s.subject || _source!.cutout != null),
              ], key: ValueKey('styles-$_group')),
              // المجموعات الأربع ظاهرة دائماً مهما ضاقت الشاشة
              SizedBox(
                height: 44,
                child: Row(children: [
                  for (final g in artGroups)
                    Expanded(
                      child: TextButton(
                        style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 4)),
                        onPressed: () => setState(() {
                          _group = g;
                          _layersOpen = false;
                        }),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(g,
                              style: TextStyle(
                                  color: g == _group && !_layersOpen
                                      ? _accent
                                      : _ink,
                                  fontWeight: g == _group && !_layersOpen
                                      ? FontWeight.w800
                                      : FontWeight.w500)),
                        ),
                      ),
                    ),
                  Expanded(
                    child: TextButton(
                      key: const ValueKey('layers-tab'),
                      style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 4)),
                      onPressed: () => setState(() => _layersOpen = true),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('➕ طبقات',
                            style: TextStyle(
                                color: _layersOpen ? _accent : _ink,
                                fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ),
                ]),
              ),
            ]),
          if (busy)
            Positioned.fill(
              child: ColoredBox(
                color: Colors.black54,
                child: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const CircularProgressIndicator(color: Colors.white),
                    const SizedBox(height: 12),
                    Text(_status!,
                        style: const TextStyle(color: Colors.white)),
                  ]),
                ),
              ),
            ),
        ]),
      ),
    ));
  }
}

// مربعات تظهر أن الخلفية شفافة
class _Checker extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cell = 10.0;
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final grey = Paint()..color = const Color(0xFFD5D5D5);
    for (var y = 0; y * cell < size.height; y++) {
      for (var x = y % 2; x * cell < size.width; x += 2) {
        canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell, cell)
                .intersect(Offset.zero & size),
            grey);
      }
    }
  }

  @override
  bool shouldRepaint(_Checker oldDelegate) => false;
}
