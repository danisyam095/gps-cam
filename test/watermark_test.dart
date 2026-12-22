import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:gps_cam/utils/watermark.dart';

void main() {
  Uint8List samplePhoto() {
    final image = img.Image(width: 1200, height: 900);
    img.fill(image, color: img.ColorRgb8(80, 100, 90));
    return Uint8List.fromList(img.encodeJpg(image));
  }

  test('watermark renders standard and compact templates', () {
    final base = <String, dynamic>{
      'bytes': samplePhoto(),
      'enabled': true,
      'quality': 90,
      'ratio': 'Asli',
      'date': '22 Des 2026',
      'time': '10:00',
      'latitude': -6.2,
      'longitude': 106.8,
      'address': 'Depok, Jawa Barat',
      'accuracy': 5.0,
      'altitude': 50.0,
      'speed': 0.0,
      'heading': 90.0,
    };

    final standard = renderGpsWatermark({...base, 'template': 'Standar'});
    final compact = renderGpsWatermark({...base, 'template': 'Ringkas'});

    final standardBytes = standard['bytes'] as Uint8List;
    final compactBytes = compact['bytes'] as Uint8List;
    expect(img.decodeImage(standardBytes), isNotNull);
    expect(img.decodeImage(compactBytes), isNotNull);
    expect(standardBytes, isNotEmpty);
    expect(compactBytes, isNotEmpty);
  });

  test('watermark applies selected 4:3 crop', () {
    final result = renderGpsWatermark({
      'bytes': samplePhoto(),
      'enabled': false,
      'quality': 90,
      'ratio': '4:3',
      'template': 'Standar',
    });
    final decoded = img.decodeImage(result['bytes'] as Uint8List);

    expect(decoded, isNotNull);
    expect(decoded!.width / decoded.height, closeTo(4 / 3, 0.01));
  });
}
