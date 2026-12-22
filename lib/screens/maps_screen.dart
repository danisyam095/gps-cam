import 'dart:io';
import 'package:flutter/material.dart';
import 'package:maplibre/maplibre.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/photo_record.dart';
import '../services/app_preferences.dart';
import '../services/photo_repository.dart';
import '../theme.dart';
import '../widgets/app_header.dart';

const _mapStyleUrl = 'https://tiles.openfreemap.org/styles/liberty';

class MapsScreen extends StatefulWidget {
  const MapsScreen({super.key});
  @override
  State<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends State<MapsScreen> {
  MapController? _controller;
  PhotoRecord? _selected;
  String _query = '';

  List<PhotoRecord> get _photos {
    if (!AppPreferences.instance.showOnMap) return [];
    return PhotoRepository.instance.photos
        .where((photo) => photo.hasLocation)
        .where((photo) => photo.address.toLowerCase().contains(_query.toLowerCase()))
        .toList();
  }

  Set<Marker> get _markers => _photos.map((photo) => Marker(
        markerId: MarkerId(photo.id),
        position: LatLng(photo.latitude!, photo.longitude!),
        icon: _pinIcons[photo.id] ??
            BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
        infoWindow: InfoWindow(
          title: _formatTime(photo.capturedAt),
          snippet: photo.address,
        ),
        onTap: () => setState(() => _selected = photo),
      )).toSet();

  @override
  void initState() {
    super.initState();
    final photos = _photos;
    if (photos.isNotEmpty) _selected = photos.first;
  }

  void _showMapStyleInfo() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Peta menggunakan gaya jalan MapLibre.')),
    );
  }

  String _formatTime(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}  '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Future<void> _directions(PhotoRecord photo) async {
    if (!photo.hasLocation) return;
    final mode = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: GpsCamColors.surface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text('Petunjuk arah', style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('Pilih moda perjalanan di Google Maps.'),
            ),
            ListTile(
              leading: const Icon(Icons.two_wheeler),
              title: const Text('Sepeda motor'),
              onTap: () => Navigator.pop(context, 'two-wheeler'),
            ),
            ListTile(
              leading: const Icon(Icons.directions_car_outlined),
              title: const Text('Mobil'),
              onTap: () => Navigator.pop(context, 'driving'),
            ),
            ListTile(
              leading: const Icon(Icons.directions_walk),
              title: const Text('Jalan kaki'),
              onTap: () => Navigator.pop(context, 'walking'),
            ),
            ListTile(
              leading: const Icon(Icons.directions_transit),
              title: const Text('Transportasi umum'),
              onTap: () => Navigator.pop(context, 'transit'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (mode == null) return;
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${photo.latitude},${photo.longitude}&travelmode=$mode&dir_action=navigate',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _focus(PhotoRecord photo) async {
    setState(() => _selected = photo);
    await _controller?.animateCamera(CameraUpdate.position(
      center: Geographic(lon: photo.longitude!, lat: photo.latitude!),
      zoom: 17,
    ));
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = _photos;
    final selected = _selected != null && photos.any((item) => item.id == _selected!.id)
        ? _selected
        : (photos.isEmpty ? null : photos.first);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final listHeight = (screenHeight * 0.34).clamp(210.0, 310.0);
    return Column(
      children: [
        AppHeader(title: 'Maps', subtitle: '${photos.length} foto berlokasi'),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: MapLibreMap(
                  options: MapOptions(
                    style: MapStyle.url(_mapStyleUrl),
                    initCamera: CameraUpdate.position(
                      center: selected == null
                          ? const Geographic(lon: 106.8, lat: -6.2)
                          : Geographic(lon: selected.longitude!, lat: selected.latitude!),
                      zoom: selected == null ? 11 : 16,
                    ),
                    maxPitch: 0,
                    movements: const MapMovements(rotate: false, pitch: false),
                    tiles: const TileLoading(prefetchZoomDelta: 0, lodZoomShift: -1, cache: false),
                  ),
                  onMapCreated: (controller) => _controller = controller,
                  layers: [
                    MarkerLayer(
                      points: [
                        for (final photo in photos)
                          Feature<Point>(
                            geometry: Point(Geographic(lon: photo.longitude!, lat: photo.latitude!)),
                            properties: {'photoId': photo.id},
                          ),
                      ],
                      icon: const MarkerIcon.iconData(Icons.location_on, color: GpsCamColors.lime),
                      iconAnchor: const .literal(IconAnchor.bottom),
                      onClick: (event) {
                        if (event.index >= 0 && event.index < photos.length) {
                          setState(() => _selected = photos[event.index]);
                        }
                      },
                    ),
                  ],
                  children: const [SourceAttribution(), MapCompass()],
                ),
              ),
              Positioned(
                top: 12,
                left: 14,
                right: 14,
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (value) => setState(() => _query = value),
                        decoration: const InputDecoration(
                          hintText: 'Cari alamat foto...',
                          prefixIcon: Icon(Icons.search),
                          filled: true,
                          fillColor: GpsCamColors.background,
                          contentPadding: EdgeInsets.symmetric(vertical: 5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _MapButton(
                      icon: Icons.layers_outlined,
                      onTap: () => _showMapStyleInfo(),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 14,
                top: 82,
                child: Column(
                  children: [
                    _MapButton(
                      icon: Icons.add,
                      onTap: () => _controller?.animateCamera(CameraUpdate.position(zoom: (_controller?.camera?.zoom ?? 12) + 1)),
                    ),
                    const SizedBox(height: 8),
                    _MapButton(
                      icon: Icons.remove,
                      onTap: () => _controller?.animateCamera(CameraUpdate.position(zoom: (_controller?.camera?.zoom ?? 12) - 1)),
                    ),
                    const SizedBox(height: 8),
                    _MapButton(
                      icon: Icons.my_location,
                      onTap: () {
                        if (selected != null) _focus(selected);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Container(
          height: listHeight,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
          decoration: const BoxDecoration(
            color: GpsCamColors.background,
            border: Border(top: BorderSide(color: GpsCamColors.line)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const Icon(Icons.photo_library_outlined, color: GpsCamColors.lime),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text('Foto di Peta',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                  Text('Total: ${photos.length} foto',
                      style: const TextStyle(color: GpsCamColors.muted, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: photos.isEmpty
                    ? const Center(
                        child: Text('Belum ada foto dengan koordinat GPS.',
                            style: TextStyle(color: GpsCamColors.muted, fontSize: 12)),
                      )
                    : ListView.separated(
                        itemCount: photos.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 7),
                        itemBuilder: (context, index) {
                          final photo = photos[index];
                          final active = selected?.id == photo.id;
                          return InkWell(
                            onTap: () => _focus(photo),
                            borderRadius: BorderRadius.circular(13),
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: GpsCamColors.surface,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(
                                  color: active ? GpsCamColors.lime : GpsCamColors.line,
                                  width: active ? 1.4 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.file(File(photo.path),
                                        width: 66, height: 66, fit: BoxFit.cover),
                                  ),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(_formatTime(photo.capturedAt),
                                            style: const TextStyle(
                                                fontSize: 10,
                                                color: GpsCamColors.lime,
                                                fontWeight: FontWeight.w800)),
                                        const SizedBox(height: 3),
                                        Text(
                                          '${photo.latitude!.toStringAsFixed(6)}, ${photo.longitude!.toStringAsFixed(6)}',
                                          style: const TextStyle(fontSize: 10),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(photo.address,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                                fontSize: 10, color: GpsCamColors.muted)),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  IconButton(
                                    onPressed: () => _directions(photo),
                                    icon: const Icon(Icons.directions_rounded,
                                        color: GpsCamColors.lime),
                                    tooltip: 'Arah ke lokasi foto',
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }


}

class _MapButton extends StatelessWidget {
  const _MapButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
        color: GpsCamColors.background.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(width: 44, height: 44, child: Icon(icon)),
        ),
      );
}
