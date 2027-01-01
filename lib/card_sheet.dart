import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

// ورقة A4 للطباعة: كروت متلاصقة بمقاسها الحقيقي وعلامات قص في الهوامش.
// الشبكة في وسط الورقة، فيتطابق الوش والضهر عند الطباعة على الوجهين

const cardLong = 90.0, cardShort = 51.0; // مليمتر، بنسبة 600×340

bool isBusinessCard(double w, double h) =>
    (w == 600 && h == 340) || (w == 340 && h == 600);

({int cols, int rows, double w, double h}) cardGrid(bool portrait) {
  final w = portrait ? cardShort : cardLong;
  final h = portrait ? cardLong : cardShort;
  // سبعة مليمترات على الأقل لكل هامش حتى تظهر علامات القص
  return (cols: (196 / w).floor(), rows: (283 / h).floor(), w: w, h: h);
}

// صفحة لكل وجه
pw.Document cardSheet(List<Uint8List> faces, {required bool portrait}) {
  const mm = PdfPageFormat.mm;
  final g = cardGrid(portrait);
  final left = (210 - g.cols * g.w) / 2, top = (297 - g.rows * g.h) / 2;
  pw.Widget line(double x, double y, double w, double h) => pw.Positioned(
      left: x * mm,
      top: y * mm,
      child: pw.Container(
          width: w == 0 ? 0.3 : w * mm,
          height: h == 0 ? 0.3 : h * mm,
          color: PdfColors.black));
  final doc = pw.Document();
  for (final face in faces) {
    final image = pw.MemoryImage(face);
    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (_) => pw.Stack(children: [
        pw.SizedBox(width: 210 * mm, height: 297 * mm),
        for (var r = 0; r < g.rows; r++)
          for (var c = 0; c < g.cols; c++)
            pw.Positioned(
              left: (left + c * g.w) * mm,
              top: (top + r * g.h) * mm,
              child: pw.Image(image,
                  width: g.w * mm, height: g.h * mm, fit: pw.BoxFit.fill),
            ),
        for (var c = 0; c <= g.cols; c++) ...[
          line(left + c * g.w, top - 6, 0, 5),
          line(left + c * g.w, 297 - top + 1, 0, 5),
        ],
        for (var r = 0; r <= g.rows; r++) ...[
          line(left - 6, top + r * g.h, 5, 0),
          line(210 - left + 1, top + r * g.h, 5, 0),
        ],
      ]),
    ));
  }
  return doc;
}
