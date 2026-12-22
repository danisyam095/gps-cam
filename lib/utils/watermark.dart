import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

Map<String, Object> renderGpsWatermark(Map<String, dynamic> args) {
  final input = Uint8List.fromList(args['bytes'] as List<int>);
  final decoded = img.decodeImage(input);
  if (decoded == null) return {'bytes': input, 'width': 0, 'height': 0};

  var photo = decoded;
  final ratio = args['ratio'] as String? ?? 'Asli';
  if (ratio == '4:3') {
    photo = _cropRatio(photo, 4 / 3);
  } else if (ratio == '16:9') {
    photo = _cropRatio(photo, 16 / 9);
  }

  final enabled = args['enabled'] as bool? ?? true;
  final quality = args['quality'] as int? ?? 92;
  final compact = (args['template'] as String? ?? 'Standar') == 'Ringkas';
  if (enabled) {
    final width = photo.width;
    final height = photo.height;

    // Keep the watermark geometry proportional to the final photo dimensions.
    final scale = width / 1080.0;
    final pad = (12 * scale).round().clamp(10, 72).toInt();
    final headerLine = (42 * scale).round();
    final coordinateLine = (42 * scale).round();
    final addressLine = (27 * scale).round();
    final metricLabelLine = (22 * scale).round();
    final metricValueLine = (34 * scale).round();
    final gap = (8 * scale).round();

    final address = (args['address'] as String?)?.trim().isNotEmpty == true
        ? (args['address'] as String).trim()
        : 'Alamat tidak tersedia';
    final maxChars = ((width - (pad * 4)) / (12 * scale)).floor().clamp(24, 220).toInt();
    final addressLines = _wrap(address, maxChars);
    final panelHeight = pad * 2 +
        headerLine +
        coordinateLine +
        (addressLines.length * addressLine) +
        (compact ? 0 : gap + 2 + gap + metricLabelLine + metricValueLine);
    final panelLeft = pad;
    final panelRight = width - pad;
    final panelBottom = height - pad;
    final top = (panelBottom - panelHeight).clamp(0, height - 1).toInt();

    img.fillRect(
      photo,
      x1: panelLeft,
      y1: top,
      x2: panelRight,
      y2: panelBottom,
      color: img.ColorRgba8(0, 20, 12, 218),
    );

    final lime = img.ColorRgb8(183, 240, 0);
    final white = img.ColorRgb8(245, 247, 243);
    final muted = img.ColorRgb8(183, 198, 188);
    final x = panelLeft + pad;
    final right = panelRight - pad;
    var y = top + pad;

    final date = args['date'] as String? ?? '';
    final time = args['time'] as String? ?? '';
    final latitude = args['latitude'] as double?;
    final longitude = args['longitude'] as double?;
    final coordinate = latitude == null || longitude == null
        ? 'GPS tidak tersedia'
        : '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

    img.drawString(photo, 'GPS Cam',
        font: img.arial24, x: x, y: y, color: white);
    final stamp = 'Foto: $date  $time';
    final stampWidth = (stamp.length * 7 * scale).round();
    img.drawString(
      photo,
      stamp,
      font: img.arial24,
      x: (right - stampWidth).clamp(x + 80 * scale, right - 2).toInt(),
      y: y + (6 * scale).round(),
      color: white,
    );
    y += headerLine;

    img.drawString(photo, coordinate,
        font: img.arial24, x: x, y: y, color: lime);
    y += coordinateLine;

    for (final line in addressLines) {
      img.drawString(photo, line,
          font: img.arial24, x: x, y: y, color: white);
      y += addressLine;
    }

    if (!compact) {
      y += gap;
      img.fillRect(
        photo,
        x1: x,
        y1: y,
        x2: right,
        y2: y + 2,
        color: muted,
      );
      y += 2 + gap;
      final accuracy = args['accuracy'] as double?;
      final altitude = args['altitude'] as double?;
      final speed = args['speed'] as double?;
      final heading = args['heading'] as double?;
      final metrics = [
        ('Akurasi', accuracy == null ? '--' : '±${accuracy.toStringAsFixed(0)} m'),
        ('Ketinggian', altitude == null ? '--' : '${altitude.toStringAsFixed(0)} m'),
        ('Kecepatan', speed == null ? '--' : '${(speed * 3.6).toStringAsFixed(0)} km/h'),
        ('Arah', heading == null ? '--' : _headingLabel(heading)),
      ];
      final columnWidth = (right - x) ~/ 4;
      for (var index = 0; index < metrics.length; index++) {
        final columnX = x + (columnWidth * index);
        img.drawString(
          photo,
          metrics[index].$1,
          font: img.arial24,
          x: columnX,
          y: y,
          color: white,
        );
        img.drawString(
          photo,
          metrics[index].$2,
          font: img.arial24,
          x: columnX,
          y: y + metricLabelLine,
          color: lime,
        );
      }
    }
  }

  return {
    'bytes': Uint8List.fromList(img.encodeJpg(photo, quality: quality)),
    'width': photo.width,
    'height': photo.height,
  };
}

String _headingLabel(double degrees) {
  final normalized = (degrees % 360 + 360) % 360;
  const directions = ['U', 'TL', 'T', 'TG', 'S', 'BD', 'B', 'BL'];
  final index = ((normalized + 22.5) / 45).floor() % 8;
  return '${normalized.toStringAsFixed(0)}° (${directions[index]})';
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
  final words = value.split(RegExp(r'\\s+'));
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
