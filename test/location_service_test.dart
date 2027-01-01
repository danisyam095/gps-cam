import 'package:flutter_test/flutter_test.dart';
import 'package:gps_cam/services/location_service.dart';

void main() {
  test('location snapshot does not invent a compass heading', () {
    const snapshot = LocationSnapshot(
      latitude: -6.2,
      longitude: 106.8,
      accuracy: 7,
      altitude: 35,
      speed: 0,
      address: 'Alamat tidak tersedia',
    );

    expect(snapshot.heading, isNull);
    expect(snapshot.accuracyLabel, 'Sedang');
  });

  test('accuracy label reflects reported GPS accuracy', () {
    const precise = LocationSnapshot(
      latitude: -6.2,
      longitude: 106.8,
      accuracy: 3,
      altitude: 35,
      speed: 0,
      heading: 90,
      address: 'Alamat',
    );
    const weak = LocationSnapshot(
      latitude: -6.2,
      longitude: 106.8,
      accuracy: 48,
      altitude: 35,
      speed: 0,
      address: 'Alamat',
    );

    expect(precise.accuracyLabel, 'Tinggi');
    expect(weak.accuracyLabel, 'Rendah');
  });
}
