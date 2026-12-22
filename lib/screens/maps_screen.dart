import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/photo_record.dart';
import '../services/photo_repository.dart';
import '../theme.dart';
import '../widgets/app_header.dart';

const _mapsConfigured = bool.fromEnvironment('MAPS_API_KEY_CONFIGURED', defaultValue: false);

class MapsScreen extends StatefulWidget {
  const MapsScreen({super.key});
  @override
  State<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends State<MapsScreen> {
  GoogleMapController? _controller;
  PhotoRecord? _selected;
  String _query = '';
  bool _satellite = false;
  List<PhotoRecord> get _photos => PhotoRepository.instance.photos
      .where((photo) => photo.hasLocation)
      .where((photo) => photo.address.toLowerCase().contains(_query.toLowerCase()))
      .toList();

  Set<Marker> get _markers => _photos.map((photo) {
        return Marker(
          markerId: MarkerId(photo.id),
          position: LatLng(photo.latitude!, photo.longitude!),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          infoWindow: InfoWindow(
            title: _formatTime(photo.capturedAt),
            snippet: photo.address,
          ),
          onTap: () => setState(() => _selected = photo),
        );
      }).toSet();

  @override
  void initState() {
    super.initState();
    final photos = _photos;
    if (photos.isNotEmpty) _selected = photos.first;
  }

  String _formatTime(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}  '
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Future<void> _directions(PhotoRecord photo) async {
    final destination = '${photo.latitude},${photo.longitude}';
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$destination&travelmode=driving',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _focus(PhotoRecord photo) async {
    setState(() => _selected = photo);
    await _controller?.animateCamera(CameraUpdate.newLatLngZoom(
      LatLng(photo.latitude!, photo.longitude!),
      17,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final photos = _photos;
    final selected = _selected != null && photos.any((item) => item.id == _selected!.id)
        ? _selected
        : (photos.isEmpty ? null : photos.first);
    return Column(
      children: [
        AppHeader(title: 'Maps', subtitle: '${photos.length} foto berlokasi'),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: _mapsConfigured
                    ? GoogleMap(
                        initialCameraPosition: CameraPosition(
                          target: selected == null
                              ? const LatLng(-6.2, 106.8)
                              : LatLng(selected.latitude!, selected.longitude!),
                          zoom: selected == null ? 11 : 16,
                        ),
                        onMapCreated: (controller) => _controller = controller,
                        markers: _markers,
                        mapType: _satellite ? MapType.satellite : MapType.normal,
                        myLocationButtonEnabled: false,
                        myLocationEnabled: false,
                        zoomControlsEnabled: false,
                        compassEnabled: true,
                        mapToolbarEnabled: false,
                      )
                    : _mapKeyPlaceholder(),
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
                        decoration: InputDecoration(
                          hintText: 'Cari alamat foto...',
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: GpsCamColors.background,
                          contentPadding: const EdgeInsets.symmetric(vertical: 5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _MapButton(
                      icon: _satellite ? Icons.map_outlined : Icons.layers_outlined,
                      onTap: () => setState(() => _satellite = !_satellite),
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
                      onTap: () => _controller?.animateCamera(CameraUpdate.zoomIn()),
                    ),
                    const SizedBox(height: 8),
                    _MapButton(
                      icon: Icons.remove,
                      onTap: () => _controller?.animateCamera(CameraUpdate.zoomOut()),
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
              if (selected != null)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 12,
                  child: _selectedPhotoCard(selected),
                ),
            ],
          ),
        ),
        Container(
          height: 176,
          padding: const EdgeInsets.only(top: 10),
          decoration: const BoxDecoration(
            color: GpsCamColors.background,
            border: Border(top: BorderSide(color: GpsCamColors.line)),
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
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
              ),
              const SizedBox(height: 8),
              Expanded(
                child: photos.isEmpty
                    ? const Center(
                        child: Text('Belum ada foto dengan koordinat GPS.',
                            style: TextStyle(color: GpsCamColors.muted, fontSize: 12)),
                      )
                    : ListView.builder(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: photos.length,
                        itemBuilder: (context, index) {
                          final photo = photos[index];
                          final active = selected?.id == photo.id;
                          return GestureDetector(
                            onTap: () => _focus(photo),
                            child: Container(
                              width: 230,
                              margin: const EdgeInsets.only(right: 8, bottom: 8),
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: GpsCamColors.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: active ? GpsCamColors.lime : GpsCamColors.line,
                                  width: active ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.file(
                                      File(photo.path),
                                      width: 68,
                                      height: 68,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(_formatTime(photo.capturedAt),
                                            style: const TextStyle(fontSize: 10, color: GpsCamColors.lime)),
                                        const SizedBox(height: 3),
                                        Text(photo.address,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 10)),
                                        const SizedBox(height: 3),
                                        GestureDetector(
                                          onTap: () => _directions(photo),
                                          child: const Text('Buka arah ↗',
                                              style: TextStyle(
                                                color: GpsCamColors.lime,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 10,
                                              )),
                                        ),
                                      ],
                                    ),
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

  Widget _selectedPhotoCard(PhotoRecord photo) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: GpsCamColors.background.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GpsCamColors.line),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(
              'assets/placeholder.png',
              width: 1,
              height: 1,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_formatTime(photo.capturedAt),
                    style: const TextStyle(color: GpsCamColors.lime, fontWeight: FontWeight.w800)),
                Text(photo.address, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11)),
              ],
            ),
          ),
          IconButton(
            onPressed: () => _directions(photo),
            icon: const Icon(Icons.directions_rounded, color: GpsCamColors.lime),
            tooltip: 'Arah ke lokasi foto',
          ),
        ],
      ),
    );
  }

  Widget _mapKeyPlaceholder() {
    return Container(
      color: const Color(0xFF102A20),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(28),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.map_outlined, size: 58, color: GpsCamColors.lime),
          SizedBox(height: 14),
          Text('Google Maps belum dikonfigurasi',
              textAlign: TextAlign.center,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
          SizedBox(height: 8),
          Text(
            'Tambahkan GOOGLE_MAPS_API_KEY di GitHub Actions atau isi strings.xml untuk menjalankan peta.',
            textAlign: TextAlign.center,
            style: TextStyle(color: GpsCamColors.muted),
          ),
        ],
      ),
    );
  }
}

class _MapButton extends StatelessWidget {
  const _MapButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    return Material(
      color: GpsCamColors.background.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: SizedBox(width: 44, height: 44, child: Icon(icon)),
      ),
    );
  }
}
