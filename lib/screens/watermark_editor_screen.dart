import 'dart:async';

import 'package:flutter/material.dart';

import '../services/app_preferences.dart';
import '../theme.dart';

class WatermarkEditorScreen extends StatefulWidget {
  const WatermarkEditorScreen({super.key});

  @override
  State<WatermarkEditorScreen> createState() => _WatermarkEditorScreenState();
}

class _WatermarkEditorScreenState extends State<WatermarkEditorScreen> {
  final _preferences = AppPreferences.instance;
  late final TextEditingController _titleController;
  late final TextEditingController _noteController;

  static const _colors = <Color>[
    Color(0xFFB8F56A),
    Color(0xFFFFFFFF),
    Color(0xFFFFD166),
    Color(0xFFFF8A65),
  ];

  @override
  void initState() {
    super.initState();
    _titleController =
        TextEditingController(text: _preferences.watermarkTitle);
    _noteController = TextEditingController(text: _preferences.watermarkNote);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _setBool(String key, bool value) {
    setState(() {});
    unawaited(_preferences.setBool(key, value));
  }

  void _setDouble(String key, double value) {
    setState(() {});
    unawaited(_preferences.setDouble(key, value));
  }

  void _setString(String key, String value) {
    unawaited(_preferences.setString(key, value));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final color = Color(_preferences.watermarkTextColor);
    return Scaffold(
      appBar: AppBar(title: const Text('Atur Watermark')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const Text(
            'Pratinjau',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          _preview(color),
          const SizedBox(height: 22),
          const Text(
            'Informasi yang ditampilkan',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          _toggle(
            'Koordinat GPS',
            'Lintang dan bujur dari lokasi pengambilan foto.',
            _preferences.watermarkShowCoordinates,
            (value) => _setBool('watermarkShowCoordinates', value),
          ),
          _toggle(
            'Alamat',
            'Alamat hasil reverse geocoding bila tersedia.',
            _preferences.watermarkShowAddress,
            (value) => _setBool('watermarkShowAddress', value),
          ),
          _toggle(
            'Tanggal dan waktu',
            'Waktu lokal ketika foto diambil.',
            _preferences.watermarkShowDateTime,
            (value) => _setBool('watermarkShowDateTime', value),
          ),
          _toggle(
            'Detail GPS',
            'Akurasi, elevasi, kecepatan, dan arah kompas yang tersedia.',
            _preferences.watermarkShowDetails,
            (value) => _setBool('watermarkShowDetails', value),
          ),
          const SizedBox(height: 18),
          const Text(
            'Teks kustom',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _titleController,
            maxLength: 32,
            decoration: const InputDecoration(
              labelText: 'Judul (opsional)',
              hintText: 'Contoh: Dokumentasi lapangan',
            ),
            onChanged: (value) {
              setState(() {});
              unawaited(_preferences.setString('watermarkTitle', value));
            },
          ),
          const SizedBox(height: 4),
          TextField(
            controller: _noteController,
            maxLength: 80,
            decoration: const InputDecoration(
              labelText: 'Catatan (opsional)',
              hintText: 'Tambahkan keterangan singkat',
            ),
            onChanged: (value) {
              setState(() {});
              unawaited(_preferences.setString('watermarkNote', value));
            },
          ),
          const SizedBox(height: 16),
          const Text(
            'Tampilan',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'top',
                label: Text('Atas'),
                icon: Icon(Icons.vertical_align_top),
              ),
              ButtonSegment(
                value: 'bottom',
                label: Text('Bawah'),
                icon: Icon(Icons.vertical_align_bottom),
              ),
            ],
            selected: {_preferences.watermarkPosition},
            onSelectionChanged: (selection) =>
                _setString('watermarkPosition', selection.first),
          ),
          const SizedBox(height: 14),
          Text(
            'Warna teks',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            children: [
              for (final option in _colors)
                InkWell(
                  onTap: () {
                    unawaited(
                      _preferences.setInt(
                        'watermarkTextColor',
                        option.value,
                      ),
                    );
                    setState(() {});
                  },
                  customBorder: const CircleBorder(),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: option,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: option.value == color.value
                            ? GpsCamColors.lime
                            : GpsCamColors.line,
                        width: option.value == color.value ? 3 : 1,
                      ),
                    ),
                    child: option.value == color.value
                        ? const Icon(
                            Icons.check,
                            color: GpsCamColors.background,
                          )
                        : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          _slider(
            title: 'Ukuran watermark',
            value: _preferences.watermarkScale,
            min: 0.8,
            max: 1.4,
            valueLabel:
                '${(_preferences.watermarkScale * 100).round()}%',
            onChanged: (value) => _setDouble('watermarkScale', value),
          ),
          _slider(
            title: 'Transparansi latar',
            value: _preferences.watermarkBackgroundOpacity,
            min: 0.25,
            max: 0.98,
            valueLabel:
                '${(_preferences.watermarkBackgroundOpacity * 100).round()}%',
            onChanged: (value) =>
                _setDouble('watermarkBackgroundOpacity', value),
          ),
          const SizedBox(height: 12),
          const Text(
            'Koordinat dan alamat pada pratinjau ini adalah penanda area. Data sebenarnya hanya akan ditampilkan jika perangkat memperoleh fix GPS dan alamat berhasil ditemukan.',
            style: TextStyle(color: GpsCamColors.muted, fontSize: 12),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
  }

  Widget _preview(Color color) {
    final alignment = _preferences.watermarkPosition == 'top'
        ? Alignment.topCenter
        : Alignment.bottomCenter;
    return Container(
      height: 182,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: GpsCamColors.line),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF294438), Color(0xFF10251D), Color(0xFF06150F)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Align(
          alignment: alignment,
          child: Transform.scale(
            scale: _preferences.watermarkScale,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: GpsCamColors.background.withValues(
                  alpha: _preferences.watermarkBackgroundOpacity,
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: GpsCamColors.line),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_titleController.text.trim().isNotEmpty)
                    Text(
                      _titleController.text.trim(),
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  if (_preferences.watermarkShowCoordinates)
                    Text(
                      'Koordinat muncul saat GPS siap',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  if (_preferences.watermarkShowAddress)
                    const Text(
                      'Alamat muncul jika tersedia',
                      style: TextStyle(color: Colors.white, fontSize: 10),
                    ),
                  if (_preferences.watermarkShowDateTime)
                    Text(
                      DateTime.now().toLocal().toString().substring(0, 16),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                      ),
                    ),
                  if (_noteController.text.trim().isNotEmpty)
                    Text(
                      _noteController.text.trim(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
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

  Widget _toggle(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) =>
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title),
        subtitle: Text(
          subtitle,
          style: const TextStyle(color: GpsCamColors.muted, fontSize: 11),
        ),
        value: value,
        activeThumbColor: GpsCamColors.lime,
        onChanged: onChanged,
      );

  Widget _slider({
    required String title,
    required double value,
    required double min,
    required double max,
    required String valueLabel,
    required ValueChanged<double> onChanged,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(title)),
              Text(
                valueLabel,
                style: const TextStyle(
                  color: GpsCamColors.lime,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            activeColor: GpsCamColors.lime,
            onChanged: onChanged,
          ),
        ],
      );
}
