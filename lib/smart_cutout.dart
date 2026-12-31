import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_selfie_segmentation/google_mlkit_selfie_segmentation.dart';
import 'package:google_mlkit_subject_segmentation/google_mlkit_subject_segmentation.dart';
import 'package:path_provider/path_provider.dart';

import 'photo_render.dart';

// إزالة الخلفية بالذكاء الاصطناعي على الجهاز نفسه (ML Kit). الصورة لا تُرفع لأي خادم

// يطبق قناع الثقة على قناة الشفافية، مع حافة ناعمة
void applyMask(Uint8List rgba, List<double> mask) {
  if (mask.length * 4 != rgba.length) {
    throw Exception('قناع الصورة لا يطابق مقاسها');
  }
  if (!mask.any((v) => v > 0.5)) {
    throw Exception('لم يُعثر على عنصر واضح في الصورة');
  }
  for (var i = 0; i < mask.length; i++) {
    final a = ((mask[i] - 0.25) / 0.5).clamp(0.0, 1.0);
    rgba[i * 4 + 3] = (rgba[i * 4 + 3] * a).round();
  }
}

// قناع النموذج قد يأتي بمقاس أصغر من الصورة، فيمط إلى مقاسها بتنعيم
List<double> resizeMask(List<double> mask, int w, int h, int toW, int toH) {
  if (w == toW && h == toH) return mask;
  final out = List<double>.filled(toW * toH, 0);
  for (var y = 0; y < toH; y++) {
    final fy = ((y + 0.5) * h / toH - 0.5).clamp(0.0, h - 1.0);
    final y0 = fy.floor(), y1 = y0 + 1 < h ? y0 + 1 : y0;
    for (var x = 0; x < toW; x++) {
      final fx = ((x + 0.5) * w / toW - 0.5).clamp(0.0, w - 1.0);
      final x0 = fx.floor(), x1 = x0 + 1 < w ? x0 + 1 : x0;
      final top = mask[y0 * w + x0] * (1 - fx + x0) + mask[y0 * w + x1] * (fx - x0);
      final low = mask[y1 * w + x0] * (1 - fx + x0) + mask[y1 * w + x1] * (fx - x0);
      out[y * toW + x] = top * (1 - fy + y0) + low * (fy - y0);
    }
  }
  return out;
}

typedef MaskFinder = Future<List<double>> Function();

bool _found(List<double> mask) => mask.any((v) => v > 0.5);

// الأدق أولاً (يحتاج نموذجاً ينزّله الهاتف)، وإلا فالمدمج للأشخاص
Future<List<double>> bestMask(MaskFinder subject, MaskFinder person) async {
  try {
    final mask = await subject();
    if (_found(mask)) return mask;
  } catch (_) {
    // النموذج لم ينزل أو لا تتوفر خدمات قوقل: نكمل بالمدمج
  }
  final List<double> mask;
  try {
    mask = await person();
  } catch (e) {
    throw Exception('تعذر فصل الخلفية على هذا الهاتف ($e)');
  }
  if (!_found(mask)) {
    throw Exception('لم يُعثر على شخص واضح في الصورة');
  }
  return mask;
}

Future<List<double>> _subjectMask(InputImage image) async {
  final segmenter = SubjectSegmenter(
    options: SubjectSegmenterOptions(
      enableForegroundBitmap: false,
      enableForegroundConfidenceMask: true,
      enableMultipleSubjects: SubjectResultOptions(
        enableConfidenceMask: false,
        enableSubjectBitmap: false,
      ),
    ),
  );
  try {
    final result = await segmenter
        .processImage(image)
        .timeout(const Duration(seconds: 20));
    final mask = result.foregroundConfidenceMask;
    if (mask == null) throw Exception('لم تصل نتيجة');
    return mask;
  } finally {
    await segmenter.close();
  }
}

Future<List<double>> _personMask(InputImage image, int w, int h) async {
  final segmenter = SelfieSegmenter(
      mode: SegmenterMode.single, enableRawSizeMask: false);
  try {
    final mask = await segmenter.processImage(image);
    if (mask == null) throw Exception('لم تصل نتيجة');
    return resizeMask(mask.confidences, mask.width, mask.height, w, h);
  } finally {
    await segmenter.close();
  }
}

Future<Uint8List> smartCutout(Uint8List bytes) async {
  final pixels = await decodePixels(bytes, maxSide: 2048);
  final folder = await getTemporaryDirectory();
  final file = File('${folder.path}/cutout_input.png');
  await file.writeAsBytes(await pngOf(pixels));
  try {
    final image = InputImage.fromFilePath(file.path);
    final mask = await bestMask(() => _subjectMask(image),
        () => _personMask(image, pixels.w, pixels.h));
    applyMask(pixels.data, mask);
    return await pngOf(pixels);
  } finally {
    if (await file.exists()) await file.delete();
  }
}
