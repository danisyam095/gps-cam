import 'dart:typed_data';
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
  final quality = (args['quality'] as int? ?? 92).clamp(40, 100).toInt();
  final template = args['template'] as String? ?? 'Standar';
  if (enabled) {
    final width = photo.width;
    final height = photo.height;
    final scale = width / 1080.0;
    final pad = (12 * scale).round().clamp(10, 72).toInt();
    final headerLine = (42 * scale).round().clamp(24, 72).toInt();
    final coordinateLine = (42 * scale).round().clamp(24, 72).toInt();
    final addressLine = (27 * scale).round().clamp(18, 48).toInt();
    final metricLabelLine = (22 * scale).round().clamp(14, 36).toInt();
    final metricValueLine = (34 * scale).round().clamp(20, 56).toInt();
    final gap = (8 * scale).round().clamp(5, 24).toInt();

    final minimal = template == 'Minimalis';
    final coordinateFocus = template == 'Koordinat';
    final report = template == 'Laporan';
    final compact = template == 'Ringkas' || minimal || coordinateFocus;
    final address = (args['address'] as String?)?.trim().isNotEmpty == true
        ? (args['address'] as String).trim()
        : 'Alamat tidak tersedia';
    final maxChars = ((width - (pad * 4)) / (12 * scale)).floor().clamp(24, 220).toInt();
    final addressLines = minimal ? <String>[] : _wrap(address, maxChars);

    final showMetrics = !compact;
    final showAccuracyOnly = coordinateFocus;
    final panelHeight = pad * 2 +
        headerLine +
        coordinateLine +
        (addressLines.length * addressLine) +
        (showMetrics ? gap + 2 + gap + metricLabelLine + metricValueLine : 0) +
        (showAccuracyOnly ? metricValueLine : 0);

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
      color: img.ColorRgba8(0, 20, 12, 222),
    );

    final lime = img.ColorRgb8(183, 240, 0);
    final white = img.ColorRgb8(245, 247, 243);
    final muted = img.ColorRgb8(183, 198, 188);
    final x = panelLeft + pad;
    final right = panelRight - pad;
    var y = top + pad;

    final date = args['date'] as String? ?? '';
    final time = args['time'] as String? ?? '';
    final latitude = args['latitude'] as num?;
    final longitude = args['longitude'] as num?;
    final coordinate = latitude == null || longitude == null
        ? 'GPS tidak tersedia'
        : '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';
    final stamp = '$date  $time';

    final heading = minimal
        ? 'GPS CAM  ·  $stamp'
        : coordinateFocus
            ? 'KOORDINAT LOKASI'
            : report
                ? 'LAPORAN LOKASI'
                : 'GPS Cam';
    img.drawString(photo, heading, font: img.arial24, x: x, y: y, color: white);
    if (!minimal && !coordinateFocus) {
      final stampWidth = (stamp.length * 7 * scale).round();
      img.drawString(
        photo,
        stamp,
        font: img.arial24,
        x: (right - stampWidth).clamp(x + 72 * scale, right - 2).toInt(),
        y: y + (6 * scale).round(),
        color: muted,
      );
    }
    y += headerLine;

    if (coordinateFocus) {
      img.fillRect(photo, x1: x - (pad ~/ 2), y1: y - 2, x2: right,
          y2: y + coordinateLine - 5, color: img.ColorRgba8(183, 240, 0, 28));
    }
    img.drawString(photo, coordinate, font: img.arial24, x: x, y: y, color: lime);
    y += coordinateLine;

    for (final line in addressLines) {
      img.drawString(photo, line, font: img.arial24, x: x, y: y, color: white);
      y += addressLine;
    }

    if (showMetrics) {
      y += gap;
      img.fillRect(photo, x1: x, y1: y, x2: right, y2: y + 2, color: muted);
      y += 2 + gap;
      final accuracy = args['accuracy'] as num?;
      final altitude = args['altitude'] as num?;
      final speed = args['speed'] as num?;
      final headingValue = args['heading'] as num?;
      final metrics = [
        ('Akurasi', accuracy == null ? '--' : '±${accuracy.toStringAsFixed(0)} m'),
        ('Ketinggian', altitude == null ? '--' : '${altitude.toStringAsFixed(0)} m'),
        ('Kecepatan', speed == null ? '--' : '${(speed * 3.6).toStringAsFixed(0)} km/h'),
        ('Arah', headingValue == null ? '--' : _headingLabel(headingValue.toDouble())),
      ];
      final columnWidth = (right - x) ~/ 4;
      for (var index = 0; index < metrics.length; index++) {
        final columnX = x + (columnWidth * index);
        img.drawString(photo, metrics[index].$1, font: img.arial24,
            x: columnX, y: y, color: white);
        img.drawString(photo, metrics[index].$2, font: img.arial24,
            x: columnX, y: y + metricLabelLine, color: lime);
      }
    }

    if (showAccuracyOnly) {
      final accuracy = args['accuracy'] as num?;
      final value = accuracy == null ? 'Akurasi --' : 'Akurasi ±${accuracy.toStringAsFixed(0)} m';
      img.drawString(photo, value, font: img.arial24, x: x, y: y + (3 * scale).round(), color: white);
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
