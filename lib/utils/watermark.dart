import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

Map<String, dynamic> renderGpsWatermark(Map<String, dynamic> args) {
  final input = Uint8List.fromList(args['bytes'] as List<int>);
  final decoded = img.decodeImage(input);
  if (decoded == null) {
    throw const FormatException('Foto hasil kamera tidak dapat dibaca.');
  }

  var photo = decoded;
  final ratio = args['ratio'] as String? ?? 'Asli';
  if (ratio == '4:3') {
    photo = _cropRatio(photo, 4 / 3);
  } else if (ratio == '16:9') {
    photo = _cropRatio(photo, 16 / 9);
  }

  if (args['enabled'] as bool? ?? true) {
    final overlayBytes = args['overlayPng'] as List<int>?;
    final previewWidth = args['previewWidth'] as double?;
    final overlayPixelRatio = args['overlayPixelRatio'] as double?;
    if (overlayBytes == null ||
        previewWidth == null ||
        previewWidth <= 0 ||
        overlayPixelRatio == null ||
        overlayPixelRatio <= 0) {
      throw ArgumentError(
        'Data overlay preview tidak tersedia untuk watermark foto.',
      );
    }

    final overlay = img.decodePng(Uint8List.fromList(overlayBytes));
    if (overlay == null) {
      throw const FormatException('Overlay preview tidak dapat dibaca.');
    }
    final photoScale = photo.width / previewWidth;
    final scale = photoScale / overlayPixelRatio;
    final resizedOverlay = img.copyResize(
      overlay,
      width: (overlay.width * scale).round(),
      height: (overlay.height * scale).round(),
      interpolation: img.Interpolation.linear,
    );
    final left = ((args['overlayLeft'] as num?)?.toDouble() ?? 0) * photoScale;
    final bottom =
        ((args['overlayBottom'] as num?)?.toDouble() ?? 0) * photoScale;
    img.compositeImage(
      photo,
      resizedOverlay,
      dstX: left.round(),
      dstY: photo.height - bottom.round() - resizedOverlay.height,
    );
  }

  final quality = args['quality'] as int? ?? 92;
  final encoded = Uint8List.fromList(img.encodeJpg(photo, quality: quality));
  return {'bytes': encoded, 'width': photo.width, 'height': photo.height};
}

img.Image _cropRatio(img.Image source, double targetRatio) {
  final current = source.width / source.height;
  if ((current - targetRatio).abs() < 0.01) return source;
  if (current > targetRatio) {
    final newWidth = (source.height * targetRatio).round();
    final x = (source.width - newWidth) ~/ 2;
    return img.copyCrop(
      source,
      x: x,
      y: 0,
      width: newWidth,
      height: source.height,
    );
  }
  final newHeight = (source.width / targetRatio).round();
  final y = (source.height - newHeight) ~/ 2;
  return img.copyCrop(
    source,
    x: 0,
    y: y,
    width: source.width,
    height: newHeight,
  );
}
