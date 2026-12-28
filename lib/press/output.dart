import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';

import '../export_sheet.dart';
import 'encoders.dart';

// تحويل صورة الصفحة الملتقطة إلى صيغة التصدير

typedef Raw = ({Uint8List rgba, int width, int height});

Future<Raw> decodeRaw(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final image = (await codec.getNextFrame()).image;
  final data =
      await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
  final raw = (
    rgba: data!.buffer.asUint8List(),
    width: image.width,
    height: image.height
  );
  image.dispose();
  codec.dispose();
  return raw;
}

Future<Uint8List> _rawToPng(Raw raw) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(raw.rgba);
  final descriptor = ui.ImageDescriptor.raw(buffer,
      width: raw.width,
      height: raw.height,
      pixelFormat: ui.PixelFormat.rgba8888);
  final codec = await descriptor.instantiateCodec();
  final image = (await codec.getNextFrame()).image;
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

// الصفحات المتقابلة: الأولى وحدها ثم كل صفحتين معاً
List<List<int>> spreadGroups(List<int> pages) {
  final groups = <int, List<int>>{};
  for (final p in pages) {
    (groups[(p + 1) ~/ 2] ??= []).add(p);
  }
  return groups.values.toList();
}

// الصفحة الأولى على اليمين كما في الصحف العربية
Raw joinSpread(List<Raw> pages) {
  if (pages.length == 1) return pages.first;
  final width = pages.fold<int>(0, (sum, p) => sum + p.width);
  final height = pages.first.height;
  final out = Uint8List(width * height * 4);
  var left = 0;
  for (final page in pages.reversed) {
    for (var y = 0; y < height && y < page.height; y++) {
      final from = y * page.width * 4;
      out.setRange((y * width + left) * 4,
          (y * width + left + page.width) * 4, page.rgba, from);
    }
    left += page.width;
  }
  return (rgba: out, width: width, height: height);
}

Uint8List _encode((Raw, ExportOptions) job) {
  final (raw, o) = job;
  if (o.format == 'tiff') {
    return encodeTiff(raw.rgba, raw.width, raw.height,
        dpi: o.dpi, icc: o.icc, title: o.title, author: o.author);
  }
  return encodeJpeg(raw.rgba, raw.width, raw.height,
      quality: o.quality,
      sampling: o.sampling,
      dpi: o.dpi,
      icc: o.icc,
      comment: [o.title, o.author].where((s) => s.isNotEmpty).join(' — '));
}

// ملف واحد من صفحة أو من صفحتين متقابلتين (بصيغة PNG الملتقطة)
Future<Uint8List> encodeOutput(List<Uint8List> captured, ExportOptions o) async {
  Uint8List png;
  Raw? raw;
  if (captured.length == 1) {
    png = captured.first;
  } else {
    raw = joinSpread([for (final c in captured) await decodeRaw(c)]);
    png = await _rawToPng(raw);
  }
  switch (o.format) {
    case 'png':
      return pngWithInfo(png,
          dpi: o.dpi, icc: o.icc, title: o.title, author: o.author);
    case 'webp':
      raw ??= await decodeRaw(png);
      return FlutterImageCompress.compressWithList(png,
          format: CompressFormat.webp,
          quality: o.quality,
          minWidth: raw.width,
          minHeight: raw.height);
    default:
      raw ??= await decodeRaw(png);
      return compute(_encode, (raw, o));
  }
}

String sizeText(int bytes) => bytes < 1024 * 1024
    ? '${(bytes / 1024).ceil()} ك.ب'
    : '${(bytes / 1024 / 1024).toStringAsFixed(1)} م.ب';
