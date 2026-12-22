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

  test('all overlay templates render valid JPEG images', () {
    final base = <String, dynamic>{
      'bytes': samplePhoto(),
      'enabled': true,
      'quality': 90,
      'ratio': 'Asli',
      'date': '22/12/2026',
      'time': '10:00',
      'latitude': -6.2,
      'longitude': 106.8,
      'address': 'Depok, Jawa Barat',
      'accuracy': 5.0,
      'altitude': 50.0,
      'speed': 0.0,
      'heading': 90.0,
    };

    for (final template in ['Standar', 'Ringkas', 'Koordinat', 'Laporan', 'Minimalis']) {
      final result = renderGpsWatermark({...base, 'template': template});
      final bytes = result['bytes'] as Uint8List;
      expect(img.decodeImage(bytes), isNotNull, reason: '$template harus menghasilkan JPEG');
      expect(bytes, isNotEmpty, reason: '$template tidak boleh kosong');
      expect(result['width'], 1200);
      expect(result['height'], 900);
    }
  });

  test('watermark remains valid without location data', () {
    final result = renderGpsWatermark({
      'bytes': samplePhoto(),
      'enabled': true,
      'quality': 85,
      'ratio': 'Asli',
      'template': 'Koordinat',
      'date': '22/12/2026',
      'time': '10:00',
      'address': 'Lokasi tidak tersedia',
    });
    expect(img.decodeImage(result['bytes'] as Uint8List), isNotNull);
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
