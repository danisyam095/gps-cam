import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../models/photo_record.dart';
import '../services/photo_repository.dart';
import '../theme.dart';
import 'photo_detail_screen.dart';

/// Interactive, key-free photo map using OpenStreetMap raster tiles.
class PhotoMapScreen extends StatefulWidget {
  const PhotoMapScreen({super.key, this.focusPhotoId});

  final String? focusPhotoId;

  @override
  State<PhotoMapScreen> createState() => _PhotoMapScreenState();
}

class _PhotoMapScreenState extends State<PhotoMapScreen> {
  Position? _currentPosition;
  bool _loadingLocation = true;
  bool _locating = false;
  String? _locationMessage;

  List<PhotoRecord> get _locatedPhotos => PhotoRepository.instance.photos
      .where((photo) => photo.hasLocation)
      .toList(growable: false);

  @override
  void initState() {
    super.initState();
    _readCurrentLocation(requestPermission: false);
  }

  Future<void> _readCurrentLocation({required bool requestPermission}) async {
    if (mounted) {
      setState(() {
        _loadingLocation = true;
        _locating = requestPermission;
        _locationMessage = null;
      });
    }

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _setLocationMessage('Layanan lokasi sedang nonaktif.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && requestPermission) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _setLocationMessage(
          permission == LocationPermission.deniedForever
              ? 'Izin lokasi diblokir. Aktifkan dari Pengaturan Android.'
              : 'Izin lokasi belum diberikan. Foto yang memiliki GPS tetap dapat ditampilkan.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );

      if (!mounted) return;
      setState(() {
        _currentPosition = position;
        _locationMessage = null;
      });
    } catch (error) {
      _setLocationMessage('Lokasi saat ini tidak tersedia: $error');
    } finally {
      if (mounted) {
        setState(() {
          _loadingLocation = false;
          _locating = false;
        });
      }
    }
  }

  void _setLocationMessage(String message) {
    if (!mounted) return;
    setState(() => _locationMessage = message);
  }

  LatLng? get _initialCenter {
    final photos = _locatedPhotos;
    final focused = photos.where((photo) => photo.id == widget.focusPhotoId);
    if (focused.isNotEmpty) {
      return LatLng(focused.first.latitude!, focused.first.longitude!);
    }
    if (photos.isNotEmpty) {
      return LatLng(photos.first.latitude!, photos.first.longitude!);
    }
    final position = _currentPosition;
    if (position != null) {
      return LatLng(position.latitude, position.longitude);
    }
    return null;
  }

  Future<void> _showPhoto(PhotoRecord photo) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: GpsCamColors.surface,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.photo_camera_outlined,
                      color: GpsCamColors.lime),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Foto GPS Cam',
                      style: Theme.of(sheetContext).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.file(
                    File(photo.path),
                    fit: BoxFit.cover,
                    cacheWidth: 720,
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: GpsCamColors.surfaceRaised,
                      child: Center(
                        child: Icon(Icons.broken_image_outlined, size: 40),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                photo.address,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                '${photo.latitude!.toStringAsFixed(6)}, ${photo.longitude!.toStringAsFixed(6)}',
                style: const TextStyle(color: GpsCamColors.lime),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(sheetContext);
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PhotoDetailScreen(photoId: photo.id),
                      ),
                    );
                  },
                  icon: const Icon(Icons.open_in_full),
                  label: const Text('Buka detail foto'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photos = _locatedPhotos;
    final center = _initialCenter;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Peta Foto'),
        actions: [
          IconButton(
            tooltip: 'Lokasi saya',
            onPressed: _locating
                ? null
                : () => _readCurrentLocation(requestPermission: true),
            icon: _locating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_locationMessage != null)
            Material(
              color: GpsCamColors.surface,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: GpsCamColors.lime, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _locationMessage!,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                    TextButton(
                      onPressed: _locating
                          ? null
                          : () => _readCurrentLocation(
                                requestPermission: true,
                              ),
                      child: const Text('Coba'),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: center == null
                ? _emptyMap(loading: _loadingLocation)
                : Stack(
                    children: [
                      FlutterMap(
                        options: MapOptions(
                          initialCenter: center,
                          initialZoom: 13,
                          minZoom: 2,
                          maxZoom: 19,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate:
                                'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            userAgentPackageName:
                                'com.danisyam095.gps_cam',
                            maxNativeZoom: 19,
                          ),
                          MarkerLayer(
                            markers: [
                              for (final photo in photos)
                                Marker(
                                  point: LatLng(
                                    photo.latitude!,
                                    photo.longitude!,
                                  ),
                                  width: 48,
                                  height: 52,
                                  child: GestureDetector(
                                    onTap: () => _showPhoto(photo),
                                    child: const Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: GpsCamColors.lime,
                                            shape: BoxShape.circle,
                                            border: Border.fromBorderSide(
                                              BorderSide(
                                                color: Colors.white,
                                                width: 2,
                                              ),
                                            ),
                                          ),
                                          child: Padding(
                                            padding: EdgeInsets.all(7),
                                            child: Icon(
                                              Icons.camera_alt_rounded,
                                              size: 18,
                                              color: GpsCamColors.background,
                                            ),
                                          ),
                                        ),
                                        Icon(
                                          Icons.location_on,
                                          size: 18,
                                          color: GpsCamColors.lime,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              if (_currentPosition != null)
                                Marker(
                                  point: LatLng(
                                    _currentPosition!.latitude,
                                    _currentPosition!.longitude,
                                  ),
                                  width: 36,
                                  height: 36,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withValues(alpha: 0.18),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.blue,
                                        width: 2,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.my_location,
                                      color: Colors.blue,
                                      size: 18,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const RichAttributionWidget(
                            attributions: const [
                              TextSourceAttribution(
                                '© OpenStreetMap contributors',
                              ),
                            ],
                          ),
                        ],
                      ),
                      Positioned(
                        left: 14,
                        top: 14,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: GpsCamColors.background
                                .withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: GpsCamColors.line),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Text(
                              '${photos.length} foto dengan GPS',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _emptyMap({required bool loading}) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (loading)
                const CircularProgressIndicator(color: GpsCamColors.lime)
              else
                const Icon(
                  Icons.map_outlined,
                  size: 56,
                  color: GpsCamColors.muted,
                ),
              const SizedBox(height: 14),
              Text(
                loading ? 'Mencari lokasi...' : 'Belum ada lokasi untuk dipetakan',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Ambil foto saat GPS aktif, atau berikan izin lokasi untuk melihat posisi saat ini.',
                textAlign: TextAlign.center,
                style: TextStyle(color: GpsCamColors.muted),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: loading
                    ? null
                    : () => _readCurrentLocation(requestPermission: true),
                icon: const Icon(Icons.my_location),
                label: const Text('Gunakan lokasi saat ini'),
              ),
            ],
          ),
        ),
      );
}
