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
  int get totalBytes => _photos.fold(0, (total, photo) => total + photo.bytes);
  Future<void> _persistQueue = Future<void>.value();

  Future<void> initialize() async {
    final root = await getApplicationDocumentsDirectory();
    _directory = Directory('${root.path}/GPS Cam');
    await _directory!.create(recursive: true);
    _indexFile = File('${_directory!.path}/photos.json');
    if (await _indexFile!.exists()) {
      try {
        final decoded =
            jsonDecode(await _indexFile!.readAsString()) as List<dynamic>;
        final candidates = decoded
            .whereType<Map<String, dynamic>>()
            .map(PhotoRecord.fromJson)
            .toList(growable: false);
        final existing = await Future.wait(
          candidates.map((photo) => File(photo.path).exists()),
        );
        _photos = [
          for (var i = 0; i < candidates.length; i++)
            if (existing[i]) candidates[i],
        ]..sort((a, b) => b.capturedAt.compareTo(a.capturedAt));
      } catch (_) {
        _photos = [];
      }
    }
  }

  Future<String> newPhotoPath(String id) async {
    final directory = _directory;
    if (directory == null) {
      throw StateError('PhotoRepository belum diinisialisasi.');
    }
    return '${directory.path}/GPS_$id.jpg';
  }

  Future<void> add(PhotoRecord photo) async {
    _photos = [photo, ..._photos.where((item) => item.id != photo.id)];
    await _persist();
  }

  Future<void> toggleFavorite(String id) async {
    _photos = _photos
        .map(
          (photo) => photo.id == id
              ? photo.copyWith(isFavorite: !photo.isFavorite)
              : photo,
        )
        .toList();
    await _persist();
  }

  Future<void> delete(String id) async {
    final matches = _photos.where((item) => item.id == id);
    if (matches.isEmpty) return;
    await _deletePhotoFile(matches.first.path);
    _photos = _photos.where((item) => item.id != id).toList();
    await _persist();
  }

  Future<void> clear() async {
    final paths = _photos.map((photo) => photo.path).toList(growable: false);
    await Future.wait(paths.map(_deletePhotoFile));
    _photos = [];
    await _persist();
  }

  Future<void> _deletePhotoFile(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
  }

  Future<void> _persist() async {
    final file = _indexFile;
    if (file == null) throw StateError('PhotoRepository belum diinisialisasi.');
    final snapshot = _photos
        .map((photo) => photo.toJson())
        .toList(growable: false);
    _persistQueue = _persistQueue.then((_) async {
      await file.writeAsString(jsonEncode(snapshot), flush: true);
    });
    await _persistQueue;
  }
}
