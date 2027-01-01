import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../services/app_preferences.dart';
import '../services/photo_repository.dart';
import 'watermark_editor_screen.dart';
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

  Future<void> _string(String key, String value) async {
    await prefs.setString(key, value);
    if (mounted) setState(() {});
  }

  Future<void> _integer(String key, int value) async {
    await prefs.setInt(key, value);
    if (mounted) setState(() {});
  }

  Future<void> _openWatermarkEditor() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const WatermarkEditorScreen(),
      ),
    );
    if (mounted) setState(() {});
  }

  void _showPrivacy() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Privasi GPS Cam'),
        content: const Text(
          'Foto dan metadata lokasi disimpan di perangkat. GPS Cam tidak mengirim foto atau koordinat ke server milik aplikasi. Peta menggunakan layanan tile OpenStreetMap saat layar peta dibuka. Akses kamera dan lokasi hanya diminta untuk fitur terkait.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        const AppHeader(),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 4),
          child: Text(
            'Settings',
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 0, 20, 18),
          child: Text(
            'Atur aplikasi, kamera, GPS, dan data sesuai kebutuhan.',
            style: TextStyle(color: GpsCamColors.muted),
          ),
        ),
        _section('Kamera', [
          _dropdown<int>(
            icon: Icons.high_quality_outlined,
            title: 'Kualitas JPEG',
            value: prefs.jpegQuality,
            values: const [80, 90, 95, 100],
            labels: const {
              80: 'Hemat · 80%',
              90: 'Tinggi · 90%',
              95: 'Sangat tinggi · 95%',
              100: 'Maksimum · 100%',
            },
            onChanged: (value) => _integer('jpegQuality', value),
          ),
          _dropdown<String>(
            icon: Icons.high_quality_outlined,
            title: 'Resolusi kamera',
            value: prefs.defaultResolution,
            values: const [
              'max',
              'ultraHigh',
              'veryHigh',
              'high',
              'medium',
              'low',
            ],
            labels: const {
              'max': 'Maksimum',
              'ultraHigh': 'Sangat tinggi+',
              'veryHigh': 'Sangat tinggi',
              'high': 'Tinggi',
              'medium': 'Sedang',
              'low': 'Rendah',
            },
            onChanged: (value) => _string('defaultResolution', value),
          ),
          _dropdown<String>(
            icon: Icons.flash_auto_outlined,
            title: 'Flash default',
            value: prefs.defaultFlash,
            values: const ['auto', 'off', 'always'],
            labels: const {
              'auto': 'Otomatis',
              'off': 'Mati',
              'always': 'Aktif',
            },
            onChanged: (value) => _string('defaultFlash', value),
          ),
          _dropdown<String>(
            icon: Icons.cameraswitch_outlined,
            title: 'Kamera default',
            value: prefs.defaultCamera,
            values: const ['back', 'front'],
            labels: const {'back': 'Belakang', 'front': 'Depan'},
            onChanged: (value) => _string('defaultCamera', value),
          ),
          _switch(
            icon: Icons.grid_on_outlined,
            title: 'Garis bantu kamera',
            subtitle: 'Tampilkan grid 3 × 3 pada pratinjau.',
            value: prefs.gridEnabled,
            onChanged: (value) => _bool('gridEnabled', value),
          ),
          _settingTile(
            icon: Icons.water_drop_outlined,
            title: 'Kustomisasi Watermark',
            subtitle: 'Atur data GPS, posisi, ukuran, warna, dan catatan.',
            onTap: _openWatermarkEditor,
          ),
          _dropdown(
            icon: Icons.aspect_ratio_outlined,
            title: 'Rasio Foto',
            value: prefs.defaultRatio,
            values: const ['Asli', '16:9', '4:3', '1:1'],
            labels: const {
              'Asli': 'Mengikuti kamera',
              '16:9': '16:9',
              '4:3': '4:3',
              '1:1': '1:1',
            },
            onChanged: (value) => _string('defaultRatio', value),
          ),
          _switch(
            icon: Icons.image_outlined,
            title: 'Info Overlay',
            subtitle: 'Tampilkan koordinat, alamat, waktu, dan data lokasi.',
            value: prefs.overlayEnabled,
            onChanged: (value) => _bool('overlayEnabled', value),
          ),
        ]),
        _section('Lokasi & GPS', [
          _dropdown<String>(
            icon: Icons.gps_fixed,
            title: 'Presisi lokasi',
            subtitle: 'Mengatur permintaan akurasi GPS dan konsumsi daya.',
            value: prefs.locationPrecision,
            values: const ['best', 'high', 'medium', 'low'],
            labels: const {
              'best': 'Terbaik',
              'high': 'Tinggi',
              'medium': 'Seimbang',
              'low': 'Hemat daya',
            },
            onChanged: (value) => _string('locationPrecision', value),
          ),
          _settingTile(
            icon: Icons.gps_fixed,
            title: 'Sumber Lokasi',
            trailing: const Text('GPS (Perangkat)'),
            onTap: _openLocationSettings,
          ),
        ]),
        _section('Penyimpanan & Data', [
          _settingTile(
            icon: Icons.folder_outlined,
            title: 'Penyimpanan lokal',
            subtitle:
                '${PhotoRepository.instance.photos.length} foto tersimpan di ruang aplikasi.',
            trailing: Text(
              '${(PhotoRepository.instance.totalBytes / (1024 * 1024)).toStringAsFixed(1)} MB',
              style: const TextStyle(
                color: GpsCamColors.lime,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          _settingTile(
            icon: Icons.storage_outlined,
            title: 'Penyimpanan Foto',
            subtitle: 'Pilih lokasi penyimpanan foto hasil capture.',
            trailing: Text(
              prefs.saveToGallery ? 'Internal + Galeri' : 'Internal',
            ),
            onTap: _choosePhotoStorage,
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
            icon: Icons.privacy_tip_outlined,
            title: 'Privasi',
            subtitle: 'Pelajari bagaimana foto dan lokasi disimpan.',
            onTap: _showPrivacy,
          ),
          _settingTile(
            icon: Icons.info_outline,
            title: 'Tentang Aplikasi',
            subtitle: 'GPS Cam · Dibuat oleh Dani Syam',
            trailing: const Icon(Icons.chevron_right),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'GPS Cam',
              applicationVersion: '1.1.0',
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
          child: Text(
            title,
            style: const TextStyle(
              color: GpsCamColors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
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
          .map(
            (item) => DropdownMenuItem<T>(
              value: item,
              child: Text(
                labels[item] ?? item.toString(),
                style: const TextStyle(fontSize: 11),
              ),
            ),
          )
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
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      subtitle,
                      style: const TextStyle(
                        color: GpsCamColors.muted,
                        fontSize: 10,
                      ),
                    ),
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
              title: Text(
                'Penyimpanan Foto',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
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
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus semua'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await PhotoRepository.instance.clear();
    if (mounted) _message('Data GPS Cam berhasil dibersihkan.');
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(value)));
  }
}
