import 'dart:io';
import 'dart:typed_data';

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

Future<Uint8List> smartCutout(Uint8List bytes) async {
  final pixels = await decodePixels(bytes, maxSide: 2048);
  final folder = await getTemporaryDirectory();
  final file = File('${folder.path}/cutout_input.png');
  await file.writeAsBytes(await pngOf(pixels));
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
    final result =
        await segmenter.processImage(InputImage.fromFilePath(file.path));
    final mask = result.foregroundConfidenceMask;
    if (mask == null) throw Exception('لم تصل نتيجة');
    applyMask(pixels.data, mask);
    return await pngOf(pixels);
  } catch (e) {
    final text = '$e';
    if (text.contains('لم يُعثر')) rethrow;
    throw Exception(
        'تعذرت الإزالة الذكية. في أول استخدام ينزّل الهاتف النموذج، فتأكد من الإنترنت وأعد المحاولة بعد دقيقة. ($text)');
  } finally {
    await segmenter.close();
    if (await file.exists()) await file.delete();
  }
}
