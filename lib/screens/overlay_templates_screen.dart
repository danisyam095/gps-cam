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
              color: GpsCamColors.muted, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
          ),
          _TemplateOption(name: 'Standar', compact: false, selected: _selected == 'Standar',
            onTap: () => _select('Standar')),
          _TemplateOption(name: 'Ringkas', compact: true, selected: _selected == 'Ringkas',
            onTap: () => _select('Ringkas')),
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
            child: Text('Template yang dipilih akan digunakan saat mengambil foto berikutnya.',
                style: TextStyle(color: GpsCamColors.muted, fontSize: 12)),
          ),
        ],
      );
}

class _TemplateOption extends StatelessWidget {
  const _TemplateOption({required this.name, required this.compact,
    required this.selected, required this.onTap});
  final String name;
  final bool compact;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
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
                    const Center(child: Icon(Icons.landscape_outlined, size: 55,
                        color: Color(0x557FFFFFFF))),
                    Align(alignment: Alignment.bottomCenter, child: Container(
                      margin: const EdgeInsets.all(9),
                      padding: const EdgeInsets.all(9),
                      color: const Color(0xE600180F),
                      child: Column(mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            const Icon(Icons.location_on, size: 11, color: GpsCamColors.lime),
                            const SizedBox(width: 4),
                            const Expanded(child: Text('-6.595000, 106.816000',
                              style: TextStyle(color: GpsCamColors.lime, fontSize: 9))),
                            Text(name == 'Ringkas' ? '22/12/2026  10:30' : 'GPS CAM · 22/12/2026',
                              style: const TextStyle(color: Colors.white, fontSize: 8)),
                          ]),
                          const SizedBox(height: 4),
                          const Text('Contoh alamat lokasi pengambilan foto',
                            style: TextStyle(color: Colors.white, fontSize: 9)),
                          if (!compact) ...[
                            const Divider(height: 10, color: GpsCamColors.line),
                            const Text('AKURASI  ±5 m     KETINGGIAN  120 m     ARAH  90°',
                              style: TextStyle(color: GpsCamColors.lime, fontSize: 8)),
                          ],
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
                  Text(compact ? 'Lokasi, koordinat, dan waktu' : 'Informasi lokasi dan detail GPS lengkap',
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
