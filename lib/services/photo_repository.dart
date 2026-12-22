import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/photo_record.dart';

class PhotoRepository {
  PhotoRepository._();
  static final instance = PhotoRepository._();

  Directory? _directory;
  File? _indexFile;
  List<PhotoRecord> _photos = [];

  List<PhotoRecord> get photos => List.unmodifiable(_photos);

  Future<void> initialize() async {
    final root = await getApplicationDocumentsDirectory();
    _directory = Directory('${root.path}/GPS Cam');
    await _directory!.create(recursive: true);
    _indexFile = File('${_directory!.path}/photos.json');
    if (await _indexFile!.exists()) {
      try {
        final decoded = jsonDecode(await _indexFile!.readAsString()) as List<dynamic>;
        _photos = decoded
            .whereType<Map<String, dynamic>>()
            .map(PhotoRecord.fromJson)
            .where((photo) => File(photo.path).existsSync())
            .toList()
          ..sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
      } catch (_) {
        _photos = [];
      }
    }
  }

  Future<String> newPhotoPath(String id) async {
    final directory = _directory;
    if (directory == null) throw StateError('PhotoRepository belum diinisialisasi.');
    return '${directory.path}/GPS_$id.jpg';
  }

  Future<void> add(PhotoRecord photo) async {
    _photos = [photo, ..._photos.where((item) => item.id != photo.id)];
    await _persist();
  }

  Future<void> toggleFavorite(String id) async {
    _photos = _photos
        .map((photo) => photo.id == id
            ? photo.copyWith(isFavorite: !photo.isFavorite)
            : photo)
        .toList();
    await _persist();
  }

  Future<void> delete(String id) async {
    final photo = _photos.firstWhere((item) => item.id == id);
    final file = File(photo.path);
    if (await file.exists()) await file.delete();
    _photos = _photos.where((item) => item.id != id).toList();
    await _persist();
  }

  Future<void> _persist() async {
    final file = _indexFile;
    if (file == null) throw StateError('PhotoRepository belum diinisialisasi.');
    await file.writeAsString(
      jsonEncode(_photos.map((photo) => photo.toJson()).toList()),
      flush: true,
    );
  }
}
