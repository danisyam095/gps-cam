import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../models/photo_record.dart';
import '../services/photo_repository.dart';
import '../theme.dart';
import 'photo_map_screen.dart';

class PhotoDetailScreen extends StatefulWidget {
  const PhotoDetailScreen({super.key, required this.photoId});
  final String photoId;
  @override
  State<PhotoDetailScreen> createState() => _PhotoDetailScreenState();
}

class _PhotoDetailScreenState extends State<PhotoDetailScreen> {
  PhotoRecord? get _photo {
    for (final item in PhotoRepository.instance.photos) {
      if (item.id == widget.photoId) return item;
    }
    return null;
  }

  String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')} ${_month(d.month)} ${d.year}';
  String _month(int month) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ][month - 1];
  String _time(DateTime d) =>
      '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';

  Future<void> _favorite(PhotoRecord photo) async {
    await PhotoRepository.instance.toggleFavorite(photo.id);
    setState(() {});
  }

  Future<void> _share(PhotoRecord photo) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(photo.path)],
        text: 'GPS Cam · ${photo.address}',
      ),
    );
  }

  Future<void> _openMap(PhotoRecord photo) async {
    if (!photo.hasLocation) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PhotoMapScreen(focusPhotoId: photo.id),
      ),
    );
  }

  Future<void> _copyLocation(PhotoRecord photo) async {
    if (!photo.hasLocation) return;
    await Clipboard.setData(
      ClipboardData(
        text: '${photo.latitude}, ${photo.longitude}\n${photo.address}',
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Koordinat dan alamat disalin.')),
      );
    }
  }

  Future<void> _showInfo(PhotoRecord photo) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: GpsCamColors.surface,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [_locationCard(photo), _detailsCard(photo)],
          ),
        ),
      ),
    );
  }

  Future<void> _delete(PhotoRecord photo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus foto?'),
        content: const Text(
          'Foto akan dihapus dari penyimpanan GPS Cam. Salinan di galeri perangkat mungkin tetap ada.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await PhotoRepository.instance.delete(photo.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    if (photo == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Foto tidak ditemukan.')),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'GPS Cam',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${_date(photo.capturedAt)} · ${_time(photo.capturedAt)}',
                          style: const TextStyle(
                            color: GpsCamColors.muted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => _favorite(photo),
                    icon: Icon(
                      photo.isFavorite ? Icons.favorite : Icons.favorite_border,
                      color: photo.isFavorite ? GpsCamColors.lime : null,
                    ),
                  ),
                  IconButton(
                    onPressed: () => _share(photo),
                    icon: const Icon(Icons.share_outlined),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      switch (value) {
                        case 'copy':
                          _copyLocation(photo);
                        case 'info':
                          _showInfo(photo);
                        case 'delete':
                          _delete(photo);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'copy',
                        enabled: photo.hasLocation,
                        child: const Text('Salin lokasi'),
                      ),
                      const PopupMenuItem(value: 'info', child: Text('Info')),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Hapus foto'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: LayoutBuilder(
                  builder: (context, constraints) => InteractiveViewer(
                    minScale: 0.8,
                    maxScale: 4,
                    child: SizedBox(
                      width: constraints.maxWidth,
                      height: constraints.maxHeight,
                      child: Image.file(
                        File(photo.path),
                        fit: BoxFit.contain,
                        cacheWidth: 1600,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _actions(photo),
          ],
        ),
      ),
    );
  }

  Widget _locationCard(PhotoRecord photo) => Container(
    margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: GpsCamColors.surface,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.location_on, color: GpsCamColors.lime),
            SizedBox(width: 8),
            Text(
              'Lokasi Pengambilan',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    photo.hasLocation
                        ? '${photo.latitude!.toStringAsFixed(6)}, ${photo.longitude!.toStringAsFixed(6)}'
                        : 'GPS tidak tersedia saat foto diambil',
                    style: const TextStyle(
                      color: GpsCamColors.lime,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(photo.address, style: const TextStyle(height: 1.35)),
                  if (photo.accuracy != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Akurasi GPS: ±${photo.accuracy!.toStringAsFixed(0)} m',
                      style: const TextStyle(color: GpsCamColors.lime),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    ),
  );

  Widget _detailsCard(PhotoRecord photo) => Container(
    margin: const EdgeInsets.fromLTRB(14, 12, 14, 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: GpsCamColors.surface,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.image_outlined, color: GpsCamColors.lime),
            SizedBox(width: 8),
            Text(
              'Detail Foto',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _detailRow('Nama file', photo.path.split(Platform.pathSeparator).last),
        _detailRow(
          'Tanggal',
          '${_date(photo.capturedAt)} · ${_time(photo.capturedAt)}',
        ),
        _detailRow('Resolusi', '${photo.width} × ${photo.height}'),
        _detailRow(
          'Ukuran',
          '${(photo.bytes / (1024 * 1024)).toStringAsFixed(2)} MB',
        ),
        _detailRow('Format', 'JPEG'),
        _detailRow('Perangkat', photo.device),
      ],
    ),
  );

  Widget _detailRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 90,
          child: Text(label, style: const TextStyle(color: GpsCamColors.muted)),
        ),
        Expanded(child: Text(value, textAlign: TextAlign.end)),
      ],
    ),
  );

  Widget _actions(PhotoRecord photo) => Container(
    padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
    decoration: const BoxDecoration(
      color: GpsCamColors.surface,
      border: Border(top: BorderSide(color: GpsCamColors.line)),
    ),
    child: Row(
      children: [
        _Action(
          icon: Icons.copy,
          label: 'Salin Lokasi',
          enabled: photo.hasLocation,
          onTap: () => _copyLocation(photo),
        ),
        _Action(
          icon: Icons.map_outlined,
          label: 'Peta',
          enabled: photo.hasLocation,
          onTap: () => _openMap(photo),
        ),
        _Action(
          icon: Icons.info_outline,
          label: 'Info',
          onTap: () => _showInfo(photo),
        ),
        _Action(
          icon: Icons.delete_outline,
          label: 'Hapus',
          iconColor: GpsCamColors.danger,
          onTap: () => _delete(photo),
        ),
      ],
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool enabled;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final color = enabled
        ? (iconColor ?? GpsCamColors.white)
        : GpsCamColors.muted;
    return Expanded(
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 21, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: color, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
