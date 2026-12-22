import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

Uint8List renderGpsWatermark(Map<String, dynamic> args) {
  final input = Uint8List.fromList(args['bytes'] as List<int>);
  final decoded = img.decodeImage(input);
  if (decoded == null) return input;

  var photo = decoded;
  final ratio = args['ratio'] as String? ?? 'Asli';
  if (ratio == '4:3') {
    photo = _cropRatio(photo, 4 / 3);
  } else if (ratio == '16:9') {
    photo = _cropRatio(photo, 16 / 9);
  }

  final enabled = args['enabled'] as bool? ?? true;
  final quality = args['quality'] as int? ?? 92;
  if (enabled) {
    final width = photo.width;
    final height = photo.height;
    final scale = (width / 1200).clamp(1.0, 4.0);
    final pad = (width * 0.025).round();
    final fontSize = (24 * scale).round();
    final lineHeight = (fontSize * 1.28).round();
    final address = (args['address'] as String?) ?? 'Alamat tidak tersedia';
    final addressLines = _wrap(address, (width / (fontSize * 0.56)).floor().clamp(24, 90));
    final panelHeight = (lineHeight * (5 + addressLines.length) + pad * 2).round();
    final top = height - panelHeight - pad;

    img.fillRect(
      photo,
      x1: pad,
      y1: top,
      x2: width - pad,
      y2: height - pad,
      color: img.ColorRgba8(0, 20, 12, 224),
    );

    final lime = img.ColorRgb8(183, 240, 0);
    final white = img.ColorRgb8(245, 247, 243);
    final x = pad * 2;
    var y = top + pad;
    final date = args['date'] as String? ?? '';
    final time = args['time'] as String? ?? '';
    final lat = args['latitude'] as double?;
    final lng = args['longitude'] as double?;
    final coord = lat == null || lng == null
        ? 'GPS tidak tersedia'
        : '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}';

    img.drawString(photo, 'GPS Cam  •  Foto: $date $time',
        font: img.arial48, x: x, y: y, color: white);
    y += lineHeight;
    img.drawString(photo, coord,
        font: img.arial48, x: x, y: y, color: lime);
    y += lineHeight;
    for (final line in addressLines) {
      img.drawString(photo, line,
          font: img.arial24, x: x, y: y, color: white);
      y += (lineHeight * 0.85).round();
    }
    y += (lineHeight * 0.2).round();
    final accuracy = args['accuracy'] as double?;
    final altitude = args['altitude'] as double?;
    final speed = args['speed'] as double?;
    final heading = args['heading'] as double?;
    final metrics = [
      'Akurasi: ${accuracy == null ? '--' : '±${accuracy.toStringAsFixed(0)} m'}',
      'Ketinggian: ${altitude == null ? '--' : '${altitude.toStringAsFixed(0)} m'}',
      'Kecepatan: ${speed == null ? '--' : '${(speed * 3.6).toStringAsFixed(0)} km/h'}',
      'Arah: ${heading == null ? '--' : '${heading.toStringAsFixed(0)}°'}',
    ];
    img.drawString(photo, metrics.join('   •   '),
        font: img.arial24, x: x, y: y, color: lime);
  }

  return Uint8List.fromList(img.encodeJpg(photo, quality: quality));
}

img.Image _cropRatio(img.Image source, double targetRatio) {
  final current = source.width / source.height;
  if ((current - targetRatio).abs() < 0.01) return source;
  if (current > targetRatio) {
    final newWidth = (source.height * targetRatio).round();
    final x = (source.width - newWidth) ~/ 2;
    return img.copyCrop(source, x: x, y: 0, width: newWidth, height: source.height);
  }
  final newHeight = (source.width / targetRatio).round();
  final y = (source.height - newHeight) ~/ 2;
  return img.copyCrop(source, x: 0, y: y, width: source.width, height: newHeight);
}

List<String> _wrap(String value, int maxChars) {
  final words = value.split(RegExp(r'\s+'));
  final lines = <String>[];
  var current = '';
  for (final word in words) {
    final next = current.isEmpty ? word : '$current $word';
    if (next.length > maxChars && current.isNotEmpty) {
      lines.add(current);
      current = word;
    } else {
      current = next;
    }
  }
  if (current.isNotEmpty) lines.add(current);
  return lines;
}
