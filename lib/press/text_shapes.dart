import 'package:flutter/material.dart';

// لوحة «أعمدة وأشكال» المشتركة بين محرر التصميم وقسم الصحف

const textShapes = <(String, String)>[
  ('دائرة', 'دائرة'),
  ('بيضاوي', 'بيضاوي'),
  ('قلب', 'قلب'),
  ('معين', 'معين'),
  ('سداسي', 'سداسي'),
  ('مثلث', 'مثلث'),
  ('نصف دائرة', 'نصف علوي'),
  ('شكل حر', 'شكل حر ١'),
];

class TextShapePanel extends StatelessWidget {
  const TextShapePanel(
      {super.key,
      required this.free,
      required this.columns,
      required this.shape,
      required this.note,
      required this.onFree,
      required this.onColumns,
      required this.onShape});
  final bool free;
  final int columns;
  // اسم القناع الحالي إن كان النص داخل شكل
  final String? shape;
  final String note;
  final VoidCallback onFree;
  final ValueChanged<int> onColumns;
  final ValueChanged<String> onShape;

  Widget _chip(String key, String label, bool on, VoidCallback tap) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: ChoiceChip(
          key: ValueKey(key),
          visualDensity: VisualDensity.compact,
          label: Text(label, style: const TextStyle(fontSize: 11)),
          selected: on,
          onSelected: (_) => tap(),
        ),
      );

  // كل الخيارات مبنية دائماً حتى لا يختفي بعضها عند التمرير
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        child: Column(children: [
          Wrap(alignment: WrapAlignment.center, children: [
            _chip('box-free', 'نص حر', free, onFree),
            for (final n in [2, 3, 4])
              _chip('box-col-$n', '$n أعمدة', shape == null && columns == n,
                  () => onColumns(n)),
          ]),
          Wrap(alignment: WrapAlignment.center, children: [
            for (final (i, s) in textShapes.indexed)
              _chip('box-shape-$i', s.$1, shape == s.$2, () => onShape(s.$2)),
          ]),
          Padding(
            padding: const EdgeInsets.all(6),
            child: Text(note,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11)),
          ),
        ]),
      );
}
