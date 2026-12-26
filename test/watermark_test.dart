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

  Uint8List sampleOverlay({int scale = 1}) {
    final image = img.Image(
      width: 120 * scale,
      height: 40 * scale,
      numChannels: 4,
    );
    img.fill(image, color: img.ColorRgba8(220, 30, 20, 255));
    return Uint8List.fromList(img.encodePng(image));
  }

  test('watermark applies selected 4:3 crop', () {
    final result = renderGpsWatermark({
      'bytes': samplePhoto(),
      'enabled': false,
      'quality': 90,
      'ratio': '4:3',
    });
    final decoded = img.decodeImage(result['bytes'] as Uint8List);

    expect(decoded, isNotNull);
    expect(decoded!.width / decoded.height, closeTo(4 / 3, 0.01));
  });

  test('watermark applies portrait 4:3 crop', () {
    final portrait = img.Image(width: 1080, height: 1920);
    img.fill(portrait, color: img.ColorRgb8(80, 100, 90));
    final result = renderGpsWatermark({
      'bytes': Uint8List.fromList(img.encodeJpg(portrait)),
      'enabled': false,
      'quality': 100,
      'ratio': '4:3',
    });
    final decoded = img.decodeImage(result['bytes'] as Uint8List)!;

    expect(decoded.width / decoded.height, closeTo(3 / 4, 0.01));
  });

  test('watermark preserves portrait 16:9 dimensions', () {
    final portrait = img.Image(width: 1080, height: 1920);
    img.fill(portrait, color: img.ColorRgb8(80, 100, 90));
    final result = renderGpsWatermark({
      'bytes': Uint8List.fromList(img.encodeJpg(portrait)),
      'enabled': false,
      'quality': 100,
      'ratio': '16:9',
    });
    final decoded = img.decodeImage(result['bytes'] as Uint8List)!;

    expect(decoded.width / decoded.height, closeTo(9 / 16, 0.01));
  });

  test('watermark applies 1:1 square crop', () {
    final result = renderGpsWatermark({
      'bytes': samplePhoto(),
      'enabled': false,
      'quality': 100,
      'ratio': '1:1',
    });
    final decoded = img.decodeImage(result['bytes'] as Uint8List)!;

    expect(decoded.width, decoded.height);
  });

  test('watermark composites the preview overlay at proportional size', () {
    final result = renderGpsWatermark({
      'bytes': samplePhoto(),
      'overlayPng': sampleOverlay(scale: 2),
      'previewWidth': 600.0,
      'overlayPixelRatio': 2.0,
      'overlayLeft': 12.0,
      'overlayBottom': 14.0,
      'enabled': true,
      'quality': 100,
      'ratio': 'Asli',
    });
    final decoded = img.decodeImage(result['bytes'] as Uint8List)!;

    expect(decoded.getPixel(24, 792).r, greaterThan(180));
    expect(decoded.getPixel(23, 792).r, lessThan(120));
    expect(decoded.getPixel(24, 791).r, lessThan(120));
  });

  test('watermark requires a rendered preview overlay when enabled', () {
    expect(
      () => renderGpsWatermark({
        'bytes': samplePhoto(),
        'enabled': true,
        'quality': 90,
        'ratio': 'Asli',
      }),
      throwsArgumentError,
    );
  });
}
