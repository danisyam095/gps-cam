import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../services/app_preferences.dart';
import '../theme.dart';
import '../widgets/gps_cam_logo.dart';

class PermissionOnboardingScreen extends StatefulWidget {
  const PermissionOnboardingScreen({super.key, required this.onCompleted});

  final VoidCallback onCompleted;

  @override
  State<PermissionOnboardingScreen> createState() =>
      _PermissionOnboardingScreenState();
}

class _PermissionOnboardingScreenState
    extends State<PermissionOnboardingScreen> {
  bool _working = false;
  bool _permissionChecked = false;
  bool _locationDeniedForever = false;
  String? _statusMessage;

  Future<void> _requestLocationPermission() async {
    if (_working) return;
    setState(() {
      _working = true;
      _statusMessage = null;
      _locationDeniedForever = false;
    });

    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (!enabled) {
        _statusMessage =
            'Layanan lokasi sedang nonaktif. Anda tetap dapat mengambil foto; data GPS tersedia setelah lokasi diaktifkan.';
      } else if (permission == LocationPermission.deniedForever) {
        _locationDeniedForever = true;
        _statusMessage =
            'Izin lokasi diblokir. Buka Pengaturan Android untuk mengaktifkannya, atau lanjutkan tanpa koordinat GPS.';
      } else if (permission == LocationPermission.denied) {
        _statusMessage =
            'Izin lokasi belum diberikan. Anda tetap dapat menggunakan kamera tanpa koordinat GPS.';
      } else {
        _statusMessage =
            'Izin lokasi tersedia. Izin kamera akan diminta saat pratinjau kamera dibuka.';
      }
    } catch (error) {
      _statusMessage =
          'Status izin lokasi tidak dapat diperiksa: $error. GPS dapat diaktifkan nanti melalui Pengaturan Android.';
    }

    if (!mounted) return;
    setState(() {
      _working = false;
      _permissionChecked = true;
    });
  }

  Future<void> _openAppSettings() async {
    final opened = await Geolocator.openAppSettings();
    if (!opened && mounted) {
      setState(() {
        _statusMessage = 'Pengaturan aplikasi tidak dapat dibuka.';
      });
    }
  }

  Future<void> _startApp() async {
    await AppPreferences.instance.setBool('onboardingCompleted', true);
    if (mounted) widget.onCompleted();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 30),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: GpsCamLogo(width: 88)),
                  const SizedBox(height: 22),
                  const Text(
                    'Selamat datang di GPS Cam',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Sebelum mulai, kenali izin yang digunakan untuk mengambil dan menyimpan foto berlokasi.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: GpsCamColors.muted,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 26),
                  _permissionCard(
                    icon: Icons.camera_alt_outlined,
                    title: 'Kamera',
                    description:
                        'Diperlukan untuk menampilkan pratinjau dan mengambil foto. Android akan meminta izin saat kamera pertama kali dibuka.',
                  ),
                  const SizedBox(height: 12),
                  _permissionCard(
                    icon: Icons.my_location_outlined,
                    title: 'Lokasi',
                    description:
                        'Digunakan untuk koordinat, akurasi, elevasi, kecepatan, dan alamat pada watermark. Tanpa izin atau sinyal GPS, foto tetap dapat diambil tanpa data lokasi.',
                  ),
                  const SizedBox(height: 12),
                  _permissionCard(
                    icon: Icons.photo_library_outlined,
                    title: 'Galeri perangkat',
                    description:
                        'Salinan foto dapat disimpan ke album GPS Cam jika fitur simpan ke galeri diaktifkan. Foto utama tetap disimpan di ruang aplikasi.',
                  ),
                  const SizedBox(height: 18),
                  if (_statusMessage != null)
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: GpsCamColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: GpsCamColors.line),
                      ),
                      child: Text(
                        _statusMessage!,
                        style: const TextStyle(fontSize: 12, height: 1.4),
                      ),
                    ),
                  if (_locationDeniedForever) ...[
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: _openAppSettings,
                      icon: const Icon(Icons.settings_outlined),
                      label: const Text('Buka pengaturan izin'),
                    ),
                  ],
                  const SizedBox(height: 18),
                  if (!_permissionChecked)
                    FilledButton.icon(
                      onPressed:
                          _working ? null : _requestLocationPermission,
                      icon: _working
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location_outlined),
                      label: Text(
                        _working ? 'Memeriksa izin...' : 'Periksa izin lokasi',
                      ),
                    )
                  else
                    FilledButton.icon(
                      onPressed: _startApp,
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Mulai gunakan GPS Cam'),
                    ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: _working ? null : _startApp,
                    child: Text(
                      _permissionChecked
                          ? 'Selesai'
                          : 'Lanjutkan tanpa mengaktifkan GPS',
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'GPS Cam menyimpan foto dan metadata secara lokal. Foto dan koordinat tidak diunggah ke server GPS Cam.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: GpsCamColors.muted,
                      fontSize: 11,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _permissionCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: GpsCamColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: GpsCamColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: GpsCamColors.lime.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: GpsCamColors.lime),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: GpsCamColors.muted,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
