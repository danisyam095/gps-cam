import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/photo_record.dart';
import '../services/photo_repository.dart';
import '../theme.dart';
import '../widgets/app_header.dart';
import 'photo_detail_screen.dart';
import 'photo_map_screen.dart';

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({super.key});
  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  String _filter = 'Semua';
  bool _searching = false;
  final _search = TextEditingController();
  final Set<String> _selected = {};
  List<PhotoRecord> _photos = [];

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _reload() {
    if (mounted) setState(() => _photos = PhotoRepository.instance.photos);
  }

  List<PhotoRecord> get _visible {
    var list = _photos;
    if (_filter == 'Favorit') {
      list = list.where((photo) => photo.isFavorite).toList();
    }
    if (_filter.startsWith('Album:')) {
      final albumAddress = _filter.substring('Album:'.length);
      list = list.where((photo) => photo.address == albumAddress).toList();
    }
    if (_filter == 'Lokasi') {
      list = list.where((photo) => photo.hasLocation).toList();
    }
    if (_filter == 'Hari Ini') {
      final now = DateTime.now();
      list = list
          .where(
            (photo) =>
                photo.capturedAt.year == now.year &&
                photo.capturedAt.month == now.month &&
                photo.capturedAt.day == now.day,
          )
          .toList();
    }
    if (_search.text.trim().isNotEmpty) {
      final query = _search.text.toLowerCase();
      list = list
          .where(
            (photo) =>
                photo.address.toLowerCase().contains(query) ||
                photo.capturedAt.toString().toLowerCase().contains(query) ||
                (photo.latitude?.toString() ?? '').contains(query) ||
                (photo.longitude?.toString() ?? '').contains(query),
          )
          .toList();
    }
    return list;
  }

  Map<String, List<PhotoRecord>> _grouped(List<PhotoRecord> photos) {
    final result = <String, List<PhotoRecord>>{};
    for (final photo in photos) {
      final d = photo.capturedAt;
      final now = DateTime.now();
      final yesterdayDate = now.subtract(const Duration(days: 1));
      final today =
          d.year == now.year && d.month == now.month && d.day == now.day;
      final yesterday =
          d.year == yesterdayDate.year &&
          d.month == yesterdayDate.month &&
          d.day == yesterdayDate.day;
      final label = today
          ? 'Hari Ini'
          : yesterday
          ? 'Kemarin'
          : _date(d);
      result.putIfAbsent(label, () => []).add(photo);
    }
    return result;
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

  Future<void> _chooseAlbum() async {
    final groups = <String, List<PhotoRecord>>{};
    for (final photo in _photos.where(
      (item) => item.address.trim().isNotEmpty,
    )) {
      groups.putIfAbsent(photo.address, () => []).add(photo);
    }
    if (groups.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Album lokasi akan tersedia setelah ada foto beralamat GPS.',
          ),
        ),
      );
      return;
    }
    final entries = groups.entries.toList()
      ..sort((a, b) => b.value.length.compareTo(a.value.length));
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: GpsCamColors.surface,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.65,
          child: Column(
            children: [
              const ListTile(
                title: Text(
                  'Album lokasi',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  'Foto dikelompokkan menggunakan alamat saat pemotretan.',
                ),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: entries.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final entry = entries[index];
                    return ListTile(
                      leading: const Icon(
                        Icons.location_on_outlined,
                        color: GpsCamColors.lime,
                      ),
                      title: Text(
                        entry.key,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text('${entry.value.length} foto'),
                      onTap: () => Navigator.pop(context, entry.key),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        _filter = 'Album:$selected';
        _selected.clear();
      });
    }
  }

  Future<void> _openMap() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PhotoMapScreen()),
    );
    _reload();
  }

  Future<void> _open(PhotoRecord photo) async {
    if (_selected.isNotEmpty) {
      setState(() {
        _selected.contains(photo.id)
            ? _selected.remove(photo.id)
            : _selected.add(photo.id);
      });
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => PhotoDetailScreen(photoId: photo.id)),
    );
    _reload();
  }

  Future<void> _shareSelected() async {
    final files = _photos
        .where((photo) => _selected.contains(photo.id))
        .map((photo) => XFile(photo.path))
        .toList();
    if (files.isNotEmpty) {
      await SharePlus.instance.share(
        ShareParams(files: files, text: 'Foto dari GPS Cam'),
      );
    }
  }

  Future<void> _deleteSelected() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus foto?'),
        content: Text('Hapus ${_selected.length} foto dari GPS Cam?'),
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
    if (ok != true) return;
    for (final id in _selected.toList()) {
      await PhotoRepository.instance.delete(id);
    }
    setState(() {
      _selected.clear();
      _photos = PhotoRepository.instance.photos;
    });
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visible;
    final groups = _grouped(visible);
    return Column(
      children: [
        AppHeader(
          title: 'Galeri',
          subtitle: '${_photos.length} Foto',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Peta foto',
                onPressed: _openMap,
                icon: const Icon(Icons.map_outlined),
              ),
              IconButton(
                onPressed: () => setState(() => _searching = !_searching),
                icon: const Icon(Icons.search_rounded),
              ),
              IconButton(
                onPressed: () => setState(() {
                  if (_selected.isNotEmpty) {
                    _selected.clear();
                  } else {
                    _selected.addAll(visible.map((photo) => photo.id));
                  }
                }),
                icon: Icon(
                  _selected.isEmpty
                      ? Icons.library_add_check_outlined
                      : Icons.close,
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'refresh') _reload();
                  if (value == 'clear') setState(() => _filter = 'Semua');
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'refresh', child: Text('Muat ulang')),
                  PopupMenuItem(value: 'clear', child: Text('Reset filter')),
                ],
              ),
            ],
          ),
        ),
        if (_searching)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Cari alamat, tanggal, koordinat...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    _search.clear();
                    setState(() {});
                  },
                  icon: const Icon(Icons.close),
                ),
              ),
            ),
          ),
        _filterBar(),
        Expanded(
          child: visible.isEmpty
              ? _empty()
              : ListView(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 18),
                  children: [
                    for (final entry in groups.entries) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.key,
                                style: const TextStyle(
                                  color: GpsCamColors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              '${entry.value.length} foto',
                              style: const TextStyle(
                                color: GpsCamColors.muted,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: entry.value.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 5,
                              mainAxisSpacing: 5,
                            ),
                        itemBuilder: (context, index) {
                          final photo = entry.value[index];
                          final selected = _selected.contains(photo.id);
                          return GestureDetector(
                            onTap: () => _open(photo),
                            onLongPress: () =>
                                setState(() => _selected.add(photo.id)),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.file(
                                    File(photo.path),
                                    fit: BoxFit.cover,
                                    cacheWidth: 300,
                                  ),
                                ),
                                if (photo.isFavorite)
                                  const Positioned(
                                    top: 4,
                                    right: 4,
                                    child: Icon(
                                      Icons.favorite,
                                      color: GpsCamColors.lime,
                                      size: 16,
                                    ),
                                  ),
                                if (selected)
                                  Container(
                                    decoration: BoxDecoration(
                                      color: GpsCamColors.lime.withValues(
                                        alpha: 0.28,
                                      ),
                                      border: Border.all(
                                        color: GpsCamColors.lime,
                                        width: 2,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Align(
                                      alignment: Alignment.topRight,
                                      child: Padding(
                                        padding: EdgeInsets.all(3),
                                        child: Icon(
                                          Icons.check_circle,
                                          color: GpsCamColors.lime,
                                        ),
                                      ),
                                    ),
                                  ),
                                Positioned(
                                  left: 4,
                                  bottom: 4,
                                  child: Text(
                                    '${photo.capturedAt.hour.toString().padLeft(2, '0')}:${photo.capturedAt.minute.toString().padLeft(2, '0')}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      shadows: [
                                        Shadow(
                                          blurRadius: 4,
                                          color: Colors.black,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
        ),
        if (_selected.isNotEmpty) _selectionBar(),
      ],
    );
  }

  Widget _filterBar() {
    const filters = ['Semua', 'Hari Ini', 'Lokasi', 'Favorit', 'Album'];
    return SizedBox(
      height: 48,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        scrollDirection: Axis.horizontal,
        itemCount: filters.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final value = filters[index];
          final active = value == 'Album'
              ? _filter.startsWith('Album:')
              : _filter == value;
          return ChoiceChip(
            label: Text(value),
            selected: active,
            onSelected: (_) {
              if (value == 'Album') {
                _chooseAlbum();
              } else {
                setState(() {
                  _filter = value;
                  _selected.clear();
                });
              }
            },
            selectedColor: GpsCamColors.lime,
            backgroundColor: GpsCamColors.surface,
            labelStyle: TextStyle(
              color: active ? GpsCamColors.background : GpsCamColors.white,
              fontWeight: FontWeight.w700,
            ),
            side: BorderSide.none,
          );
        },
      ),
    );
  }

  Widget _selectionBar() => Container(
    padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
    decoration: const BoxDecoration(
      color: GpsCamColors.surface,
      border: Border(top: BorderSide(color: GpsCamColors.line)),
    ),
    child: Row(
      children: [
        Expanded(child: Text('${_selected.length} dipilih')),
        IconButton(
          onPressed: _shareSelected,
          icon: const Icon(Icons.share_outlined),
        ),
        IconButton(
          onPressed: _deleteSelected,
          icon: const Icon(Icons.delete_outline, color: GpsCamColors.danger),
        ),
        IconButton(
          onPressed: () => setState(() => _selected.clear()),
          icon: const Icon(Icons.close),
        ),
      ],
    ),
  );

  Widget _empty() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.photo_library_outlined,
          size: 54,
          color: GpsCamColors.muted,
        ),
        const SizedBox(height: 12),
        const Text(
          'Belum ada foto',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 17),
        ),
        const SizedBox(height: 5),
        const Text(
          'Foto yang diambil akan muncul di sini.',
          style: TextStyle(color: GpsCamColors.muted),
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _reload,
          icon: const Icon(Icons.refresh),
          label: const Text('Muat ulang'),
        ),
      ],
    ),
  );
}
