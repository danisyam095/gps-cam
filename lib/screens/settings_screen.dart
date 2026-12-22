import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/app_preferences.dart';
import '../services/photo_repository.dart';
import '../theme.dart';
import '../widgets/app_header.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final prefs = AppPreferences.instance;

  Future<void> _bool(String key, bool value) async {
    await prefs.setBool(key, value);
    if (mounted) setState(() {});
  }
  Future<void> _int(String key, int value) async {
    await prefs.setInt(key, value);
    if (mounted) setState(() {});
  }
  Future<void> _string(String key, String value) async {
    await prefs.setString(key, value);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        const AppHeader(),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 4),
          child: Text('Settings',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900)),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 18),
          child: Text('Atur aplikasi, kamera, GPS, dan data sesuai kebutuhan.',
              style: TextStyle(color: GpsCamColors.muted)),
        ),
        _section('Kamera', [
          _dropdown(
            icon: Icons.camera_alt_outlined,
            title: 'Kualitas Foto',
            value: prefs.jpegQuality,
            values: const [75, 85, 92, 100],
            labels: const {
              75: 'Hemat (75%)',
              85: 'Standar (85%)',
              92: 'Tinggi (92%)',
              100: 'Maksimum (100%)'
            },
            onChanged: (value) => _int('jpegQuality', value),
          ),
          _dropdown(
            icon: Icons.aspect_ratio_outlined,
            title: 'Rasio Foto',
            value: prefs.defaultRatio,
            values: const ['Asli', '4:3', '16:9'],
            labels: const {'Asli': 'Mengikuti kamera', '4:3': '4:3', '16:9': '16:9'},
            onChanged: (value) => _string('defaultRatio', value),
          ),
          _switch(
            icon: Icons.image_outlined,
            title: 'Info Overlay',
            subtitle: 'Tampilkan koordinat, alamat, waktu, dan data lokasi.',
            value: prefs.overlayEnabled,
            onChanged: (value) => _bool('overlayEnabled', value),
          ),
          _dropdown(
            icon: Icons.layers_outlined,
            title: 'Template Overlay',
            value: prefs.overlayTemplate,
            values: const ['Standar', 'Ringkas'],
            labels: const {'Standar': 'Standar', 'Ringkas': 'Ringkas'},
            onChanged: (value) => _string('overlayTemplate', value),
          ),
        ]),
        _section('Lokasi & GPS', [
          _settingTile(
            icon: Icons.gps_fixed,
            title: 'Sumber Lokasi',
            trailing: const Text('GPS (Perangkat)'),
            onTap: _openLocationSettings,
          ),
          _dropdown(
            icon: Icons.gps_fixed,
            title: 'Akurasi Minimum',
            subtitle: 'Foto ditolak jika akurasi lebih buruk dari nilai ini.',
            value: prefs.minAccuracy,
            values: const [5, 10, 20, 50],
            labels: const {5: '±5 meter', 10: '±10 meter', 20: '±20 meter', 50: '±50 meter'},
            onChanged: (value) => _int('minAccuracy', value),
          ),
          _switch(
            icon: Icons.map_outlined,
            title: 'Tampilkan di Maps',
            subtitle: 'Tampilkan foto berkoordinat pada peta otomatis.',
            value: prefs.showOnMap,
            onChanged: (value) => _bool('showOnMap', value),
          ),
        ]),
        _section('Penyimpanan & Data', [
          _settingTile(
            icon: Icons.storage_outlined,
            title: 'Penyimpanan Foto',
            subtitle: 'Pilih lokasi penyimpanan foto hasil capture.',
            trailing: Text(prefs.saveToGallery ? 'Internal + Galeri' : 'Internal'), 
            onTap: _choosePhotoStorage,
          ),
          _settingTile(
            icon: Icons.cloud_upload_outlined,
            title: 'Cadangkan Otomatis',
            subtitle: 'Perlu konfigurasi server penyimpanan.',
            trailing: const Switch(value: false, onChanged: null),
            onTap: () => _message('Cadangan cloud belum tersedia. Konfigurasi endpoint dan kredensial server diperlukan.'),
          ),
          _settingTile(
            icon: Icons.delete_outline,
            title: 'Bersihkan Data',
            subtitle: 'Hapus seluruh foto dan metadata lokal GPS Cam.',
            trailing: const Icon(Icons.chevron_right),
            onTap: _clearData,
          ),
        ]),
        _section('Umum', [
          _settingTile(
            icon: Icons.palette_outlined,
            title: 'Tema',
            trailing: const Text('Gelap (Dark)'),
          ),
          _settingTile(
            icon: Icons.translate,
            title: 'Bahasa',
            trailing: const Text('Indonesia'),
          ),
          _settingTile(
            icon: Icons.info_outline,
            title: 'Tentang Aplikasi',
            subtitle: 'Versi 1.0.0 · GPS Cam · Dibuat oleh Dani Syam',
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'GPS Cam',
              applicationVersion: '1.0.0',
              applicationLegalese: 'MIT License · Dibuat oleh Dani Syam',
            ),
          ),
        ]),
      ],
    );
  }

  Widget _section(String title, List<Widget> children) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
              child: Text(title,
                  style: const TextStyle(
                      color: GpsCamColors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800)),
            ),
            Container(
              decoration: BoxDecoration(
                color: GpsCamColors.surface,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: GpsCamColors.line),
              ),
              child: Column(children: children),
            ),
          ],
        ),
      );

  Widget _switch({
    required IconData icon,
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => _row(
        icon: icon,
        title: title,
        subtitle: subtitle,
        trailing: Switch(value: value, onChanged: onChanged),
      );

  Widget _dropdown<T>({
    required IconData icon,
    required String title,
    String? subtitle,
    required T value,
    required List<T> values,
    required Map<T, String> labels,
    required ValueChanged<T> onChanged,
  }) => _row(
        icon: icon,
        title: title,
        subtitle: subtitle,
        trailing: DropdownButton<T>(
          value: value,
          underline: const SizedBox.shrink(),
          dropdownColor: GpsCamColors.surfaceRaised,
          items: values
              .map((item) => DropdownMenuItem<T>(
                    value: item,
                    child: Text(labels[item] ?? item.toString(),
                        style: const TextStyle(fontSize: 11)),
                  ))
              .toList(),
          onChanged: (next) {
            if (next != null) onChanged(next);
          },
        ),
      );

  Widget _settingTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) => _row(
        icon: icon,
        title: title,
        subtitle: subtitle,
        trailing: trailing ?? const Icon(Icons.chevron_right),
        onTap: onTap,
      );

  Widget _row({
    required IconData icon,
    required String title,
    String? subtitle,
    required Widget trailing,
    VoidCallback? onTap,
  }) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 9, 12, 9),
          child: Row(
            children: [
              Icon(icon, color: GpsCamColors.lime, size: 23),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(subtitle,
                            style: const TextStyle(color: GpsCamColors.muted, fontSize: 10)),
                      ),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      );


  Future<void> _openLocationSettings() async {
    final opened = await Geolocator.openLocationSettings();
    if (!opened && mounted) {
      _message('Pengaturan lokasi tidak dapat dibuka pada perangkat ini.');
    }
  }

  Future<void> _choosePhotoStorage() async {
    final selected = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: GpsCamColors.surface,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(
              title: Text('Penyimpanan Foto', style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('Pilih tempat menyimpan hasil jepretan.'),
            ),
            ListTile(
              leading: const Icon(Icons.folder_outlined),
              title: const Text('Internal / GPS Cam'),
              subtitle: const Text('Foto disimpan di penyimpanan aplikasi.'),
              trailing: !prefs.saveToGallery
                  ? const Icon(Icons.check, color: GpsCamColors.lime)
                  : null,
              onTap: () => Navigator.pop(context, false),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Internal + Galeri Perangkat'),
              subtitle: const Text('Simpan juga salinan di galeri Android.'),
              trailing: prefs.saveToGallery
                  ? const Icon(Icons.check, color: GpsCamColors.lime)
                  : null,
              onTap: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
    if (selected != null) await _bool('saveToGallery', selected);
  }

  Future<void> _clearData() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bersihkan semua data?'),
        content: const Text(
          'Semua foto yang tersimpan di GPS Cam dan metadata lokal akan dihapus. Salinan di galeri Android tidak dihapus.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hapus semua')),
        ],
      ),
    );
    if (ok != true) return;
    for (final photo in PhotoRepository.instance.photos.toList()) {
      await PhotoRepository.instance.delete(photo.id);
    }
    if (mounted) _message('Data GPS Cam berhasil dibersihkan.');
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }
}
