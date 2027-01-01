import 'dart:async';
import 'dart:math' as math;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'app_preferences.dart';

class LocationSnapshot {
  const LocationSnapshot({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.altitude,
    required this.speed,
    this.heading,
    required this.address,
  });

  final double latitude;
  final double longitude;
  final double accuracy;
  final double altitude;
  final double speed;
  final double? heading;
  final String address;

  String get accuracyLabel {
    if (accuracy <= 5) return 'Tinggi';
    if (accuracy <= 20) return 'Sedang';
    return 'Rendah';
  }
}

class LocationService {
  LocationService._();
  static final instance = LocationService._();

  final Geocoding _geocoding = Geocoding();
  StreamSubscription<MagnetometerEvent>? _magnetometer;
  double? _compassHeading;
  double? _lastLat;
  double? _lastLon;
  String? _lastAddress;

  void startCompass() {
    _magnetometer ??= magnetometerEventStream().listen((event) {
      final degrees = math.atan2(event.y, event.x) * 180 / math.pi;
      _compassHeading = (degrees + 360) % 360;
    }, onError: (_) {});
  }

  Future<LocationSnapshot?> current({bool reverseGeocode = true}) async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) return null;

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }

    final accuracy = switch (AppPreferences.instance.locationPrecision) {
      'best' => LocationAccuracy.best,
      'medium' => LocationAccuracy.medium,
      'low' => LocationAccuracy.low,
      _ => LocationAccuracy.high,
    };
    final position = await Geolocator.getCurrentPosition(
      locationSettings: LocationSettings(
        accuracy: accuracy,
        timeLimit: const Duration(seconds: 12),
      ),
    );

    var address = _lastAddress ?? 'Alamat belum tersedia';
    final moved =
        _lastLat == null ||
        _lastLon == null ||
        Geolocator.distanceBetween(
              _lastLat!,
              _lastLon!,
              position.latitude,
              position.longitude,
            ) >
            60;
    if (reverseGeocode && moved) {
      try {
        final marks = await _geocoding
            .placemarkFromCoordinates(position.latitude, position.longitude)
            .timeout(const Duration(seconds: 8));
        if (marks.isNotEmpty) {
          address = _formatAddress(marks.first);
          _lastLat = position.latitude;
          _lastLon = position.longitude;
          _lastAddress = address;
        }
      } catch (_) {
        address = _lastAddress ?? 'Alamat tidak dapat dimuat';
      }
    }

    return LocationSnapshot(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
      altitude: position.altitude,
      speed: math.max(0.0, position.speed),
      heading: _compassHeading ?? (position.speed >= 0.5 ? position.heading : null),
      address: address,
    );
  }

  String _formatAddress(Placemark p) {
    final parts = <String>[
      if ((p.street ?? '').trim().isNotEmpty) p.street!.trim(),
      if ((p.subLocality ?? '').trim().isNotEmpty) p.subLocality!.trim(),
      if ((p.locality ?? '').trim().isNotEmpty) p.locality!.trim(),
      if ((p.subAdministrativeArea ?? '').trim().isNotEmpty)
        p.subAdministrativeArea!.trim(),
      if ((p.administrativeArea ?? '').trim().isNotEmpty)
        p.administrativeArea!.trim(),
      if ((p.postalCode ?? '').trim().isNotEmpty) p.postalCode!.trim(),
      if ((p.country ?? '').trim().isNotEmpty) p.country!.trim(),
    ];
    return parts.toSet().join(', ');
  }

  Future<void> dispose() async {
    await _magnetometer?.cancel();
    _magnetometer = null;
  }
}
