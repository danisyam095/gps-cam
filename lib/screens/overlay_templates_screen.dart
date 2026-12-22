import 'package:flutter/material.dart';
import '../services/app_preferences.dart';
import '../theme.dart';
import '../widgets/app_header.dart';

class OverlayTemplatesScreen extends StatefulWidget {
  const OverlayTemplatesScreen({super.key});
  @override
  State<OverlayTemplatesScreen> createState() => _OverlayTemplatesScreenState();
}

class _OverlayTemplatesScreenState extends State<OverlayTemplatesScreen> {
  String get _selected => AppPreferences.instance.overlayTemplate;

  Future<void> _select(String value) async {
    await AppPreferences.instance.setString('overlayTemplate', value);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const AppHeader(title: 'Template Overlay', subtitle: 'Pilih tampilan informasi pada foto'),
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 8, 18, 16),
            child: Text('PILIH MODEL', style: TextStyle(
              color: GpsCamColors.muted, fontSize: 11,
              fontWeight: FontWeight.w800, letterSpacing: 1.2)),
          ),
          for (final template in AppPreferences.overlayTemplates)
            _TemplateOption(
              key: ValueKey(template),
              name: template,
              selected: _selected == template,
              onTap: () => _select(template),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Aktifkan overlay', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('Simpan informasi GPS langsung pada hasil foto.',
                  style: TextStyle(color: GpsCamColors.muted, fontSize: 12)),
              value: AppPreferences.instance.overlayEnabled,
              activeColor: GpsCamColors.lime,
              onChanged: (value) async {
                await AppPreferences.instance.setBool('overlayEnabled', value);
                if (mounted) setState(() {});
              },
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(18, 8, 18, 0),
            child: Text('Pilihan template langsung digunakan pada pratinjau kamera dan foto berikutnya.',
                style: TextStyle(color: GpsCamColors.muted, fontSize: 12)),
          ),
        ],
      );
}

class _TemplateOption extends StatelessWidget {
  const _TemplateOption({super.key, required this.name, required this.selected, required this.onTap});
  final String name;
  final bool selected;
  final VoidCallback onTap;

  String get _description => switch (name) {
    'Standar' => 'Tanggal, koordinat, alamat, dan empat data GPS.',
    'Ringkas' => 'Koordinat dan alamat dalam panel sederhana.',
    'Koordinat' => 'Koordinat menjadi fokus utama dengan akurasi.',
    'Laporan' => 'Format laporan lapangan dengan data GPS lengkap.',
    'Minimalis' => 'Hanya koordinat dan waktu pengambilan.',
    _ => 'Informasi lokasi pada foto.',
  };

  @override
  Widget build(BuildContext context) {
    final minimal = name == 'Minimalis';
    final coordinate = name == 'Koordinat';
    final report = name == 'Laporan';
    final compact = name == 'Ringkas' || minimal || coordinate;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: GpsCamColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? GpsCamColors.lime : GpsCamColors.line,
                width: selected ? 1.5 : 1),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(fit: StackFit.expand, children: [
                  const ColoredBox(color: Color(0xFF34463C)),
                  Center(child: Icon(Icons.landscape_outlined, size: 55,
                      color: Colors.white.withValues(alpha: 0.34))),
                  Align(alignment: Alignment.bottomCenter, child: Container(
                    margin: const EdgeInsets.all(9),
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: const Color(0xE600180F),
                      border: coordinate ? Border.all(color: GpsCamColors.lime) : null,
                    ),
                    child: Column(mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(
                          minimal ? 'GPS CAM · 22/12/2026 10:30'
                            : coordinate ? 'KOORDINAT LOKASI'
                            : report ? 'LAPORAN LOKASI · 22/12/2026'
                            : 'GPS CAM · 22/12/2026 10:30',
                          style: const TextStyle(color: Colors.white,
                            fontSize: 8, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 3),
                        Text('-6.595000, 106.816000',
                          style: TextStyle(color: GpsCamColors.lime,
                            fontSize: coordinate ? 11 : 9, fontWeight: FontWeight.w800)),
                        if (!minimal) ...[
                          const SizedBox(height: 3),
                          const Text('Contoh alamat lokasi pengambilan foto',
                            style: TextStyle(color: Colors.white, fontSize: 8)),
                        ],
                        if (!compact) ...[
                          const Divider(height: 9, color: GpsCamColors.line),
                          Text(report
                            ? 'AKURASI ±5 m  ·  ALT 120 m  ·  0 km/h  ·  TIMUR'
                            : 'AKURASI ±5 m  ·  KETINGGIAN 120 m  ·  ARAH 90°',
                            style: const TextStyle(color: GpsCamColors.lime, fontSize: 7)),
                        ],
                        if (coordinate)
                          const Text('AKURASI ±5 m',
                            style: TextStyle(color: Colors.white, fontSize: 8)),
                      ]),
                  )),
                ]),
              ),
            ),
            const SizedBox(height: 11),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 3),
                Text(_description,
                  style: const TextStyle(color: GpsCamColors.muted, fontSize: 11)),
              ])),
              if (selected) const Icon(Icons.check_circle, color: GpsCamColors.lime)
              else const Icon(Icons.radio_button_unchecked, color: GpsCamColors.muted),
            ]),
          ]),
        ),
      ),
    );
  }
}
