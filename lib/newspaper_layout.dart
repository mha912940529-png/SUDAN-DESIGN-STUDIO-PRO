import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';

import 'background_manager.dart';
import 'newspaper_model.dart';

// توزيع الأخبار تلقائياً: الأهم أولاً وبمساحة أكبر. لا يغير نص المستخدم ولا يضيف أخباراً

class Story {
  Story({this.title = '', this.body = '', this.image = ''});
  String title, body, image;
}

class LayoutOptions {
  const LayoutOptions(
      {this.columns = 2, this.headline = 28, this.imageShare = 0.35});
  final int columns; // أعمدة متن الخبر الرئيسي
  final double headline, imageShare;
}

// أسفل الترويسة في هذه الصفحة، حتى يبدأ التوزيع تحتها
double layoutTop(NewsDoc doc) {
  var top = num_(doc.data, 'margin', pageMargin);
  for (final e in doc.items.cast<Json>()) {
    if (e['masthead'] == true) top = max(top, num_(e, 'y') + num_(e, 'h') + 8);
  }
  return top;
}

List<Json> layoutNews(
    NewsDoc doc, List<Story> stories, LayoutOptions options) {
  if (stories.isEmpty) return [];
  final m = num_(doc.data, 'margin', pageMargin);
  final top = layoutTop(doc);
  final width = doc.w - m * 2, height = doc.h - m - top;
  const gap = 12.0;
  final out = <Json>[];

  void cell(Story s, double x, double y, double w, double h, double size,
      int columns) {
    // سطران للعنوان إن كان أطول من العرض
    final lines = s.title.length * size * 0.55 > w ? 2 : 1;
    final titleH = min(size * 1.7 * lines, h * 0.45);
    out.add(textBox(x, y, w, titleH,
        s.title.trim().isEmpty ? 'اكتب العنوان' : s.title.trim(),
        size: size, font: 'Cairo', bold: true, align: 'center'));
    var at = y + titleH + 4;
    if (s.image.isNotEmpty) {
      final imageH = max(20.0, (y + h - at) * options.imageShare);
      out.add(box('image', x, at, w, imageH, {'path': s.image, 'fit': 'cover'}));
      at += imageH + 6;
    }
    final body = textBox(x, at, w, max(14.0, y + h - at),
        s.body.trim().isEmpty ? 'اكتب نص الخبر' : s.body.trim(),
        size: 11);
    if (columns > 1) {
      body
        ..['columns'] = columns
        ..['rule'] = true;
    }
    out.add(body);
  }

  final rest = stories.length - 1;
  final leadH = rest == 0 ? height : height * (rest > 4 ? 0.42 : 0.52);
  cell(stories.first, m, top, width, leadH, options.headline, options.columns);
  if (rest == 0) return out;

  out.add(shapeBox(
      'line', m, top + leadH + 1, width, 10, 0xFF000000, thickness: 1.5));
  final perRow = rest > 4 ? 3 : min(rest, 2);
  final rows = (rest / perRow).ceil();
  final rowTop = top + leadH + gap;
  final rowH = (doc.h - m - rowTop - gap * (rows - 1)) / rows;
  final size = max(11.0, options.headline * (perRow == 3 ? 0.45 : 0.55));
  for (var i = 0; i < rest; i++) {
    final row = i ~/ perRow;
    // الصف الأخير الناقص يتمدد على العرض كله
    final inRow = min(perRow, rest - row * perRow);
    final w = (width - gap * (inRow - 1)) / inRow;
    // الأهم في اليمين
    final x = m + width - w - (i % perRow) * (w + gap);
    cell(stories[i + 1], x, rowTop + row * (rowH + gap), w, rowH, size, 1);
  }
  return out;
}

Future<(List<Story>, LayoutOptions)?> showNewsPlanner(BuildContext context) =>
    Navigator.push(
        context,
        MaterialPageRoute<(List<Story>, LayoutOptions)>(
            builder: (_) => const NewsPlanner()));

class NewsPlanner extends StatefulWidget {
  const NewsPlanner({super.key});

  @override
  State<NewsPlanner> createState() => _NewsPlannerState();
}

class _NewsPlannerState extends State<NewsPlanner> {
  final _stories = <Story>[Story(), Story(), Story()];
  int _columns = 2;
  double _headline = 28;
  double _share = 0.35;

  void _move(int from, int to) =>
      setState(() => _stories.insert(to, _stories.removeAt(from)));

  Widget _story(int i) {
    final s = _stories[i];
    return Card(
      key: ObjectKey(s),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                    child: Text(i == 0 ? 'الخبر الرئيسي' : 'خبر ${i + 1}',
                        style: const TextStyle(fontWeight: FontWeight.bold))),
                IconButton(
                    tooltip: 'أهم',
                    icon: const Icon(Icons.arrow_upward),
                    onPressed: i == 0 ? null : () => _move(i, i - 1)),
                IconButton(
                    tooltip: 'أقل أهمية',
                    icon: const Icon(Icons.arrow_downward),
                    onPressed: i == _stories.length - 1
                        ? null
                        : () => _move(i, i + 1)),
                IconButton(
                    tooltip: 'صورة الخبر',
                    icon: Icon(s.image.isEmpty
                        ? Icons.add_photo_alternate
                        : Icons.image),
                    color: s.image.isEmpty ? null : Colors.green,
                    onPressed: () async {
                      final path = await BackgroundManager.fromGallery();
                      if (path != null && mounted) {
                        setState(() => s.image = path);
                      }
                    }),
                IconButton(
                    tooltip: 'حذف الخبر',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: _stories.length == 1
                        ? null
                        : () => setState(() => _stories.removeAt(i))),
              ],
            ),
            if (s.image.isNotEmpty)
              Image.file(File(s.image), height: 60, fit: BoxFit.cover),
            TextFormField(
              initialValue: s.title,
              decoration: const InputDecoration(labelText: 'العنوان'),
              onChanged: (v) => s.title = v,
            ),
            TextFormField(
              initialValue: s.body,
              minLines: 1,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'نص الخبر'),
              onChanged: (v) => s.body = v,
            ),
          ],
        ),
      ),
    );
  }

  Widget _slider(String label, double value, double min, double max,
          ValueChanged<double> onChanged) =>
      Row(
        children: [
          SizedBox(width: 96, child: Text(label)),
          Expanded(
              child: Slider(
                  value: value, min: min, max: max, onChanged: onChanged)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('توزيع الأخبار')),
      body: ListView(
        padding: const EdgeInsets.all(10),
        children: [
          for (var i = 0; i < _stories.length; i++) _story(i),
          OutlinedButton.icon(
            onPressed: _stories.length >= 9
                ? null
                : () => setState(() => _stories.add(Story())),
            icon: const Icon(Icons.add),
            label: Text('إضافة خبر (${_stories.length})'),
          ),
          Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text('أعمدة الخبر الرئيسي'),
              for (var n = 1; n <= 5; n++)
                ChoiceChip(
                    label: Text('$n'),
                    selected: _columns == n,
                    onSelected: (_) => setState(() => _columns = n)),
            ],
          ),
          _slider('حجم العنوان', _headline, 18, 48,
              (v) => setState(() => _headline = v)),
          _slider('مساحة الصورة', _share, 0.2, 0.6,
              (v) => setState(() => _share = v)),
          FilledButton(
            onPressed: () => Navigator.pop(context, (
              _stories,
              LayoutOptions(
                  columns: _columns,
                  headline: _headline,
                  imageShare: _share),
            )),
            child: const Text('وزّع على الصفحة'),
          ),
        ],
      ),
    );
  }
}
