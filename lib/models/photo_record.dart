class PhotoRecord {
  const PhotoRecord({
    required this.id,
    required this.path,
    required this.capturedAt,
    required this.address,
    required this.accuracy,
    required this.altitude,
    required this.speed,
    required this.heading,
    required this.width,
    required this.height,
    required this.bytes,
    this.latitude,
    this.longitude,
    this.isFavorite = false,
    this.device = 'Perangkat tidak diketahui',
  });

  final String id;
  final String path;
  final DateTime capturedAt;
  final String address;
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final double? altitude;
  final double? speed;
  final double? heading;
  final int width;
  final int height;
  final int bytes;
  final bool isFavorite;
  final String device;

  bool get hasLocation => latitude != null && longitude != null;

  PhotoRecord copyWith({bool? isFavorite}) => PhotoRecord(
        id: id,
        path: path,
        capturedAt: capturedAt,
        address: address,
        latitude: latitude,
        longitude: longitude,
        accuracy: accuracy,
        altitude: altitude,
        speed: speed,
        heading: heading,
        width: width,
        height: height,
        bytes: bytes,
        isFavorite: isFavorite ?? this.isFavorite,
        device: device,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'path': path,
        'capturedAt': capturedAt.toIso8601String(),
        'address': address,
        'latitude': latitude,
        'longitude': longitude,
        'accuracy': accuracy,
        'altitude': altitude,
        'speed': speed,
        'heading': heading,
        'width': width,
        'height': height,
        'bytes': bytes,
        'isFavorite': isFavorite,
        'device': device,
      };

  factory PhotoRecord.fromJson(Map<String, dynamic> json) => PhotoRecord(
        id: json['id'] as String,
        path: json['path'] as String,
        capturedAt: DateTime.parse(json['capturedAt'] as String),
        address: (json['address'] as String?) ?? 'Alamat tidak tersedia',
        latitude: (json['latitude'] as num?)?.toDouble(),
        longitude: (json['longitude'] as num?)?.toDouble(),
        accuracy: (json['accuracy'] as num?)?.toDouble(),
        altitude: (json['altitude'] as num?)?.toDouble(),
        speed: (json['speed'] as num?)?.toDouble(),
        heading: (json['heading'] as num?)?.toDouble(),
        width: (json['width'] as num?)?.toInt() ?? 0,
        height: (json['height'] as num?)?.toInt() ?? 0,
        bytes: (json['bytes'] as num?)?.toInt() ?? 0,
        isFavorite: (json['isFavorite'] as bool?) ?? false,
        device: (json['device'] as String?) ?? 'Perangkat tidak diketahui',
      );
}
