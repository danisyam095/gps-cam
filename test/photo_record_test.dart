import 'package:flutter_test/flutter_test.dart';
import 'package:gps_cam/models/photo_record.dart';

void main() {
  test('PhotoRecord JSON round trip keeps immutable capture metadata', () {
    final original = PhotoRecord(
      id: 'photo-1',
      path: '/tmp/photo.jpg',
      capturedAt: DateTime.utc(2026, 12, 22, 9, 41),
      address: 'Cikaret, Jawa Barat, Indonesia',
      latitude: -6.5,
      longitude: 106.7,
      accuracy: 4.5,
      altitude: 300,
      speed: 0,
      heading: 90,
      width: 4000,
      height: 3000,
      bytes: 1024,
      device: 'Infinix NOTE Edge',
    );

    final decoded = PhotoRecord.fromJson(original.toJson());

    expect(decoded.id, original.id);
    expect(decoded.latitude, original.latitude);
    expect(decoded.longitude, original.longitude);
    expect(decoded.address, original.address);
    expect(decoded.device, original.device);
    expect(decoded.capturedAt, original.capturedAt);
  });

  test('PhotoRecord without a GPS fix remains a valid photo', () {
    final photo = PhotoRecord(
      id: 'photo-2',
      path: '/tmp/no-gps.jpg',
      capturedAt: DateTime.utc(2026, 12, 22),
      address: 'Lokasi tidak tersedia',
      accuracy: null,
      altitude: null,
      speed: null,
      heading: null,
      width: 1000,
      height: 800,
      bytes: 800,
    );

    expect(photo.hasLocation, isFalse);
    expect(PhotoRecord.fromJson(photo.toJson()).hasLocation, isFalse);
  });
}
