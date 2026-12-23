import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

Map<String, Object> renderGpsWatermark(Map<String, dynamic> args) {
  final input = Uint8List.fromList(args['bytes'] as List<int>);
  final decoded = img.decodeImage(input);
  if (decoded == null) {
    return {'bytes': input, 'width': 0, 'height': 0};
  }

  var photo = decoded;
  final ratio = args['ratio'] as String? ?? '4:3';
  if (ratio == '4:3') {
    photo = _cropRatio(photo, 4 / 3);
  } else if (ratio == '16:9') {
    photo = _cropRatio(photo, 16 / 9);
  }

  if (args['enabled'] as bool? ?? true) {
    _drawGpsPanel(photo, args);
  }

  return {
    'bytes': Uint8List.fromList(
      img.encodeJpg(
        photo,
        quality: (args['quality'] as int? ?? 92).clamp(40, 100).toInt(),
      ),
    ),
    'width': photo.width,
    'height': photo.height,
  };
}

void _drawGpsPanel(img.Image photo, Map<String, dynamic> args) {
  final width = photo.width;
  final height = photo.height;
  final scale = width / 1080.0;
  final smallImage = scale < 0.82;
  final largeImage = scale >= 1.55;
  final titleFont = largeImage
      ? img.arial48
      : smallImage
          ? img.arial14
          : img.arial24;
  final bodyFont = titleFont;
  final labelFont = largeImage ? img.arial24 : img.arial14;
  final fontFactor = largeImage ? 2.0 : smallImage ? 0.62 : 1.0;

  final template = args['template'] as String? ?? 'Standar';
  final minimal = template == 'Minimalis';
  final coordinateFocus = template == 'Koordinat';
  final report = template == 'Laporan';
  final compact = template == 'Ringkas' || minimal || coordinateFocus;

  final pad = (22 * scale).round().clamp(12, 72).toInt();
  final inner = (18 * scale).round().clamp(10, 54).toInt();
  final corner = (24 * scale).round().clamp(12, 64).toInt();
  final headerHeight = (42 * scale).round().clamp(28, 100).toInt();
  final coordinateHeight = (42 * scale).round().clamp(28, 100).toInt();
  final addressLineHeight = (30 * scale).round().clamp(20, 72).toInt();
  final labelHeight = (25 * scale).round().clamp(18, 60).toInt();
  final valueHeight = (38 * scale).round().clamp(26, 90).toInt();
  final gap = (10 * scale).round().clamp(6, 30).toInt();
  final iconSize = (20 * scale).round().clamp(12, 48).toInt();

  final address = (args['address'] as String?)?.trim().isNotEmpty == true
      ? (args['address'] as String).trim()
      : 'Alamat tidak tersedia';
  final contentWidth = width - (pad * 2) - (inner * 2);
  final addressIconWidth = (30 * scale).round().clamp(20, 64).toInt();
  final addressChars = ((contentWidth - addressIconWidth) /
          (12 * fontFactor))
      .floor()
      .clamp(18, 220)
      .toInt();
  final addressLines = minimal ? <String>[] : _wrap(address, addressChars);

  final showMetrics = !compact;
  final showAccuracyOnly = coordinateFocus;
  final dividerGap = (12 * scale).round().clamp(7, 36).toInt();
  final panelHeight = pad * 2 +
      headerHeight +
      dividerGap +
      coordinateHeight +
      (addressLines.isEmpty ? 0 : addressLines.length * addressLineHeight) +
      (addressLines.isEmpty ? 0 : gap) +
      (showAccuracyOnly ? labelHeight : 0) +
      (showMetrics ? dividerGap * 2 + 2 + labelHeight + valueHeight : 0);

  final panelLeft = pad;
  final panelRight = width - pad - 1;
  final panelBottom = height - pad - 1;
  final top = (panelBottom - panelHeight).clamp(0, height - 1).toInt();
  final panel = img.ColorRgba8(0, 18, 10, 222);
  final lime = img.ColorRgb8(184, 242, 0);
  final white = img.ColorRgb8(246, 248, 244);
  final muted = img.ColorRgb8(190, 202, 193);
  final divider = img.ColorRgba8(202, 218, 207, 145);

  img.fillRect(
    photo,
    x1: panelLeft,
    y1: top,
    x2: panelRight,
    y2: panelBottom,
    radius: corner,
    color: panel,
  );

  final x = panelLeft + inner;
  final right = panelRight - inner;
  var y = top + pad;

  // Header: lime camera mark, app name, and capture timestamp.
  final badgeRadius = (15 * scale).round().clamp(9, 34).toInt();
  final badgeX = x + badgeRadius;
  final badgeY = y + (headerHeight ~/ 2);
  img.fillCircle(photo, x: badgeX, y: badgeY, radius: badgeRadius, color: lime, antialias: true);
  img.fillRect(
    photo,
    x1: badgeX - (badgeRadius * 0.55).round(),
    y1: badgeY - (badgeRadius * 0.34).round(),
    x2: badgeX + (badgeRadius * 0.55).round(),
    y2: badgeY + (badgeRadius * 0.34).round(),
    radius: (3 * scale).round().clamp(2, 8).toInt(),
    color: img.ColorRgb8(0, 28, 15),
  );
  img.fillRect(
    photo,
    x1: badgeX - (badgeRadius * 0.22).round(),
    y1: badgeY - (badgeRadius * 0.48).round(),
    x2: badgeX + (badgeRadius * 0.08).round(),
    y2: badgeY - (badgeRadius * 0.32).round(),
    color: img.ColorRgb8(0, 28, 15),
  );
  img.fillCircle(
    photo,
    x: badgeX + (badgeRadius * 0.18).round(),
    y: badgeY,
    radius: (badgeRadius * 0.18).round().clamp(2, 7).toInt(),
    color: lime,
    antialias: true,
  );

  final titleX = badgeX + badgeRadius + (9 * scale).round();
  final titleY = y + ((headerHeight - titleFont.lineHeight) ~/ 2);
  final title = minimal
      ? 'GPS CAM  ·  ${args['date'] ?? ''} ${args['time'] ?? ''}'
      : coordinateFocus
          ? 'KOORDINAT LOKASI'
          : report
              ? 'LAPORAN LOKASI'
              : 'GPS Cam';
  img.drawString(photo, title, font: titleFont, x: titleX, y: titleY, color: white);

  if (!minimal && !coordinateFocus) {
    final stamp = 'Foto: ${args['date'] ?? ''}  ${args['time'] ?? ''}';
    final stampWidth = _measureText(labelFont, stamp);
    final stampX = math.max(titleX + (92 * scale).round(), right - stampWidth).toInt();
    img.drawString(
      photo,
      stamp,
      font: labelFont,
      x: stampX,
      y: y + ((headerHeight - labelFont.lineHeight) ~/ 2),
      color: white,
    );
  }

  y += headerHeight;
  img.fillRect(photo, x1: x, y1: y + dividerGap ~/ 2, x2: right,
      y2: y + dividerGap ~/ 2 + (1 * scale).round().clamp(1, 3).toInt(),
      color: divider);
  y += dividerGap;

  // Coordinate row.
  final pinX = x + (10 * scale).round();
  final pinY = y + (coordinateHeight ~/ 2) - (2 * scale).round();
  _drawPin(photo, pinX, pinY, (10 * scale).round().clamp(7, 24).toInt(), lime);
  final latitude = args['latitude'] as num?;
  final longitude = args['longitude'] as num?;
  final coordinate = latitude == null || longitude == null
      ? 'GPS tidak tersedia'
      : '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';
  img.drawString(
    photo,
    coordinate,
    font: titleFont,
    x: x + (32 * scale).round(),
    y: y + ((coordinateHeight - titleFont.lineHeight) ~/ 2),
    color: lime,
  );
  y += coordinateHeight;

  if (addressLines.isNotEmpty) {
    final mapX = x + (10 * scale).round();
    final mapY = y + (addressLineHeight ~/ 2);
    _drawMapIcon(photo, mapX, mapY, (11 * scale).round().clamp(7, 26).toInt(), white);
    final addressX = x + addressIconWidth;
    for (final line in addressLines) {
      img.drawString(
        photo,
        line,
        font: bodyFont,
        x: addressX,
        y: y + ((addressLineHeight - bodyFont.lineHeight) ~/ 2),
        color: white,
      );
      y += addressLineHeight;
    }
    y += gap;
  }

  if (showAccuracyOnly) {
    final accuracy = args['accuracy'] as num?;
    final value = accuracy == null
        ? 'Akurasi --'
        : 'Akurasi +/-${accuracy.toStringAsFixed(0)} m';
    img.drawString(photo, value, font: labelFont, x: x, y: y, color: lime);
  }

  if (showMetrics) {
    y += dividerGap;
    img.fillRect(photo, x1: x, y1: y, x2: right, y2: y + (1 * scale).round().clamp(1, 3).toInt(),
        color: divider);
    y += dividerGap;
    final accuracy = args['accuracy'] as num?;
    final altitude = args['altitude'] as num?;
    final speed = args['speed'] as num?;
    final headingValue = args['heading'] as num?;
    final metrics = [
      ('Akurasi', accuracy == null ? '--' : '+/-${accuracy.toStringAsFixed(0)} m', 0),
      ('Ketinggian', altitude == null ? '--' : '${altitude.toStringAsFixed(0)} m', 1),
      ('Kecepatan', speed == null ? '--' : '${(speed * 3.6).toStringAsFixed(0)} km/h', 2),
      ('Arah', headingValue == null ? '--' : _headingLabel(headingValue.toDouble()), 3),
    ];
    final columnWidth = (right - x) ~/ metrics.length;
    for (var index = 0; index < metrics.length; index++) {
      final columnX = x + columnWidth * index;
      _drawMetricIcon(
        photo,
        index,
        columnX + iconSize,
        y + (labelHeight ~/ 2),
        (9 * scale).round().clamp(6, 20).toInt(),
        white,
      );
      img.drawString(
        photo,
        metrics[index].$1,
        font: labelFont,
        x: columnX + iconSize + (7 * scale).round(),
        y: y + ((labelHeight - labelFont.lineHeight) ~/ 2),
        color: white,
      );
      img.drawString(
        photo,
        metrics[index].$2,
        font: titleFont,
        x: columnX + iconSize + (7 * scale).round(),
        y: y + labelHeight,
        color: lime,
      );
    }
  }
}

void _drawPin(img.Image image, int x, int y, int radius, img.Color color) {
  img.fillCircle(image, x: x, y: y - radius ~/ 3, radius: radius, color: color, antialias: true);
  img.fillCircle(image, x: x, y: y - radius ~/ 3, radius: (radius ~/ 3).clamp(2, radius).toInt(), color: img.ColorRgb8(0, 28, 15), antialias: true);
  img.drawLine(image, x1: x - radius + 1, y1: y + radius ~/ 3,
      x2: x, y2: y + radius + 2, color: color, thickness: math.max(1, radius ~/ 3), antialias: true);
  img.drawLine(image, x1: x + radius - 1, y1: y + radius ~/ 3,
      x2: x, y2: y + radius + 2, color: color, thickness: math.max(1, radius ~/ 3), antialias: true);
}

void _drawMapIcon(img.Image image, int x, int y, int size, img.Color color) {
  final left = x - size;
  final right = x + size;
  final top = y - size;
  final bottom = y + size;
  img.drawLine(image, x1: left, y1: top + 2, x2: left, y2: bottom - 2, color: color, thickness: 2, antialias: true);
  img.drawLine(image, x1: left, y1: top + 2, x2: x - 2, y2: top - 2, color: color, thickness: 2, antialias: true);
  img.drawLine(image, x1: x - 2, y1: top - 2, x2: x + 3, y2: top + 1, color: color, thickness: 2, antialias: true);
  img.drawLine(image, x1: x + 3, y1: top + 1, x2: right, y2: top - 2, color: color, thickness: 2, antialias: true);
  img.drawLine(image, x1: right, y1: top - 2, x2: right, y2: bottom, color: color, thickness: 2, antialias: true);
  img.drawLine(image, x1: x - 2, y1: top - 2, x2: x - 2, y2: bottom, color: color, thickness: 2, antialias: true);
  img.drawLine(image, x1: x + 3, y1: top + 1, x2: x + 3, y2: bottom - 2, color: color, thickness: 2, antialias: true);
  img.drawLine(image, x1: left, y1: bottom - 2, x2: x - 2, y2: bottom, color: color, thickness: 2, antialias: true);
  img.drawLine(image, x1: x - 2, y1: bottom, x2: x + 3, y2: bottom - 2, color: color, thickness: 2, antialias: true);
  img.drawLine(image, x1: x + 3, y1: bottom - 2, x2: right, y2: bottom, color: color, thickness: 2, antialias: true);
}

void _drawMetricIcon(img.Image image, int type, int x, int y, int r, img.Color color) {
  final thin = math.max(1, r ~/ 5);
  if (type == 0) {
    img.drawCircle(image, x: x, y: y, radius: r, color: color, antialias: true);
    img.drawCircle(image, x: x, y: y, radius: (r * 0.48).round().clamp(2, r).toInt(), color: color, antialias: true);
    img.drawLine(image, x1: x - r - thin, y1: y, x2: x + r + thin, y2: y, color: color, thickness: thin, antialias: true);
    img.drawLine(image, x1: x, y1: y - r - thin, x2: x, y2: y + r + thin, color: color, thickness: thin, antialias: true);
  } else if (type == 1) {
    img.drawLine(image, x1: x - r - 2, y1: y + r ~/ 2, x2: x - r ~/ 3, y2: y - r,
        color: color, thickness: thin + 1, antialias: true);
    img.drawLine(image, x1: x - r ~/ 3, y1: y - r, x2: x + r ~/ 4, y2: y + r ~/ 5,
        color: color, thickness: thin + 1, antialias: true);
    img.drawLine(image, x1: x + r ~/ 4, y1: y + r ~/ 5, x2: x + r ~/ 2, y2: y - r ~/ 3,
        color: color, thickness: thin + 1, antialias: true);
    img.drawLine(image, x1: x + r ~/ 2, y1: y - r ~/ 3, x2: x + r + 2, y2: y + r ~/ 2,
        color: color, thickness: thin + 1, antialias: true);
    img.drawLine(image, x1: x - r - 2, y1: y + r ~/ 2, x2: x + r + 2, y2: y + r ~/ 2,
        color: color, thickness: thin + 1, antialias: true);
  } else if (type == 2) {
    img.drawCircle(image, x: x, y: y, radius: r, color: color, antialias: true);
    for (var tick = 0; tick < 8; tick++) {
      final angle = (-math.pi * 0.8) + (math.pi * 1.6 * tick / 7);
      final inner = r * 0.68;
      final outer = r * 0.9;
      img.drawLine(
        image,
        x1: x + (math.cos(angle) * inner).round(),
        y1: y + (math.sin(angle) * inner).round(),
        x2: x + (math.cos(angle) * outer).round(),
        y2: y + (math.sin(angle) * outer).round(),
        color: color,
        thickness: thin,
        antialias: true,
      );
    }
    img.drawLine(image, x1: x, y1: y, x2: x + r ~/ 2, y2: y - r ~/ 2,
        color: color, thickness: thin + 1, antialias: true);
  } else {
    img.drawCircle(image, x: x, y: y, radius: r, color: color, antialias: true);
    img.drawLine(image, x1: x, y1: y + r - 2, x2: x + r ~/ 2, y2: y - r ~/ 2,
        color: color, thickness: thin + 1, antialias: true);
    img.drawLine(image, x1: x + r ~/ 2, y1: y - r ~/ 2, x2: x + r ~/ 3, y2: y + 1,
        color: color, thickness: thin + 1, antialias: true);
    img.drawLine(image, x1: x + r ~/ 2, y1: y - r ~/ 2, x2: x - 1, y2: y - r ~/ 3,
        color: color, thickness: thin + 1, antialias: true);
  }
}

int _measureText(img.BitmapFont font, String text) {
  var width = 0;
  for (final codeUnit in text.codeUnits) {
    width += font.characters[codeUnit]?.xAdvance ?? (font.base ~/ 2);
  }
  return width;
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
