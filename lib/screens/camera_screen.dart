import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:camera/camera.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';
import '../models/photo_record.dart';
import '../services/app_preferences.dart';
import '../services/location_service.dart';
import '../services/photo_repository.dart';
import '../theme.dart';
import '../utils/watermark.dart';
import 'gallery_screen.dart';
import 'settings_screen.dart';
import '../widgets/app_header.dart';

class CameraScreen extends StatefulWidget {
  const CameraScreen({super.key});
  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  CameraController? _camera;
  List<CameraDescription> _cameras = [];
  int _cameraIndex = 0;
  FlashMode _flashMode = FlashMode.auto;
  int _timerSeconds = 0;
  String _ratio = 'Asli';
  bool _busy = false;
  String? _cameraError;
  String? _cameraNotice;
  bool _cameraNoticeIsError = false;
  LocationSnapshot? _location;
  PhotoRecord? _latest;
  final _previewKey = GlobalKey();
  final _overlayKey = GlobalKey();
  DateTime? _overlayCapturedAt;
  Timer? _gpsTimer;
  Timer? _cameraNoticeTimer;
  String? _deviceName;
  Future<void>? _cameraInitialization;
  bool _paused = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ratio = AppPreferences.instance.defaultRatio;
    LocationService.instance.startCompass();
    _initializeCamera();
    _refreshLocation();
    _gpsTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refreshLocation(),
    );
    _loadLatest();
  }

  Future<void> _loadLatest() async {
    final photos = PhotoRepository.instance.photos;
    if (mounted) setState(() => _latest = photos.isEmpty ? null : photos.first);
  }

  Future<void> _openGallery() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => const Scaffold(body: SafeArea(child: GalleryScreen())),
      ),
    );
    await _loadLatest();
  }

  Future<void> _initializeCamera() async {
    final pending = _cameraInitialization;
    if (pending != null) return pending;
    final initialization = _initializeCameraController();
    _cameraInitialization = initialization;
    try {
      await initialization;
    } finally {
      if (identical(_cameraInitialization, initialization)) {
        _cameraInitialization = null;
      }
    }
  }

  Future<void> _initializeCameraController() async {
    try {
      _cameras = await availableCameras();
      if (_paused || !mounted) return;
      if (_cameras.isEmpty) {
        if (mounted) {
          setState(
            () => _cameraError = 'Kamera tidak ditemukan pada perangkat ini.',
          );
        }
        return;
      }
      _cameraIndex = _cameraIndex.clamp(0, _cameras.length - 1);
      CameraController? controller;
      CameraException? lastError;
      for (final preset in [
        ResolutionPreset.max,
        ResolutionPreset.veryHigh,
        ResolutionPreset.high,
        ResolutionPreset.medium,
      ]) {
        final candidate = CameraController(
          _cameras[_cameraIndex],
          preset,
          enableAudio: false,
          imageFormatGroup: ImageFormatGroup.jpeg,
        );
        try {
          await candidate.initialize();
          controller = candidate;
          break;
        } on CameraException catch (error) {
          await candidate.dispose();
          lastError = error;
          if (error.code == 'CameraAccessDenied' ||
              error.code == 'CameraAccessDeniedWithoutPrompt' ||
              error.code == 'CameraAccessRestricted') {
            rethrow;
          }
        }
      }
      if (controller == null) {
        throw lastError ??
            CameraException(
              'CameraUnavailable',
              'Tidak ada resolusi kamera yang kompatibel.',
            );
      }
      try {
        await controller.setFlashMode(_flashMode);
      } catch (_) {
        _flashMode = FlashMode.off;
      }
      if (!mounted) {
        await controller.dispose();
        return;
      }
      if (_paused) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _cameraError = null;
      });
    } on CameraException catch (error) {
      if (mounted) setState(() => _cameraError = _cameraMessage(error));
    } catch (error) {
      if (mounted) setState(() => _cameraError = 'Kamera gagal dibuka: $error');
    }
  }

  String _cameraMessage(CameraException error) {
    switch (error.code) {
      case 'CameraAccessDenied':
        return 'Izin kamera ditolak. Aktifkan izin kamera di Pengaturan Android.';
      case 'CameraAccessDeniedWithoutPrompt':
        return 'Akses kamera diblokir. Aktifkan izin kamera dari Pengaturan Android.';
      case 'CameraAccessRestricted':
        return 'Akses kamera dibatasi oleh perangkat.';
      default:
        return 'Kamera tidak dapat digunakan (${error.code}).';
    }
  }

  Future<void> _refreshLocation() async {
    try {
      final value = await LocationService.instance.current();
      if (mounted) setState(() => _location = value);
    } catch (_) {
      if (mounted) setState(() => _location = null);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _paused = true;
      _gpsTimer?.cancel();
      _gpsTimer = null;
      final controller = _camera;
      _camera = null;
      if (controller != null) {
        unawaited(controller.dispose());
      }
    } else if (state == AppLifecycleState.resumed) {
      _paused = false;
      _initializeCamera();
      _refreshLocation();
      _gpsTimer ??= Timer.periodic(
        const Duration(seconds: 30),
        (_) => _refreshLocation(),
      );
    }
  }

  Future<void> _setFlash(FlashMode mode) async {
    setState(() => _flashMode = mode);
    try {
      await _camera?.setFlashMode(mode);
    } catch (_) {
      _showCameraNotice('Flash tidak didukung kamera ini.', isError: true);
    }
  }

  void _showCameraNotice(String message, {bool isError = false}) {
    _cameraNoticeTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _cameraNotice = message;
      _cameraNoticeIsError = isError;
    });
    _cameraNoticeTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _cameraNotice = null);
    });
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => const Scaffold(body: SafeArea(child: SettingsScreen())),
      ),
    );
    if (mounted) {
      setState(() => _ratio = AppPreferences.instance.defaultRatio);
    }
  }

  Future<void> _flipCamera() async {
    if (_cameras.length < 2 || _busy) return;
    final currentDirection = _cameras[_cameraIndex].lensDirection;
    final oppositeIndex = _cameras.indexWhere(
      (camera) => camera.lensDirection != currentDirection,
    );
    if (oppositeIndex < 0) {
      _showCameraNotice(
        'Kamera depan/belakang lain tidak tersedia.',
        isError: true,
      );
      return;
    }
    final old = _camera;
    setState(() {
      _busy = true;
      _camera = null;
      _cameraIndex = oppositeIndex;
    });
    await old?.dispose();
    await _initializeCamera();
    if (mounted) setState(() => _busy = false);
  }

  Future<bool> _confirmWithoutGps() async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('GPS belum tersedia'),
            content: const Text(
              'Foto tetap dapat diambil, tetapi koordinat dan alamat tidak akan tertanam. Lanjutkan tanpa data GPS?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Ambil foto'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _capture() async {
    final controller = _camera;
    if (controller == null || !controller.value.isInitialized || _busy) return;
    setState(() => _busy = true);
    try {
      if (_timerSeconds > 0) {
        await Future<void>.delayed(Duration(seconds: _timerSeconds));
      }
      final snapshot = _location;
      if (!mounted) return;
      if (snapshot == null && !await _confirmWithoutGps()) return;

      final rawFile = await controller.takePicture();
      final capturedAt = DateTime.now();
      if (!mounted) return;
      var deviceName = 'Perangkat tidak diketahui';
      if (_deviceName != null) {
        deviceName = _deviceName!;
      } else {
        try {
          final deviceInfo = await DeviceInfoPlugin().androidInfo;
          deviceName = '${deviceInfo.manufacturer} ${deviceInfo.model}'.trim();
          _deviceName = deviceName;
        } catch (_) {
          // Device metadata is optional; photo capture must continue if unavailable.
        }
      }
      final id = capturedAt.microsecondsSinceEpoch.toString();
      final input = await rawFile.readAsBytes();
      final prefs = AppPreferences.instance;
      final path = await PhotoRepository.instance.newPhotoPath(id);
      final file = File(path);
      await file.writeAsBytes(input, flush: true);
      final photo = PhotoRecord(
        id: id,
        path: path,
        capturedAt: capturedAt,
        address: snapshot?.address ?? 'Lokasi tidak tersedia',
        latitude: snapshot?.latitude,
        longitude: snapshot?.longitude,
        accuracy: snapshot?.accuracy,
        altitude: snapshot?.altitude,
        speed: snapshot?.speed,
        heading: snapshot?.heading,
        width: 0,
        height: 0,
        bytes: input.length,
        device: deviceName,
      );
      await PhotoRepository.instance.add(photo);
      if (!mounted) return;
      setState(() => _latest = photo);
      _showCameraNotice('Foto berhasil diambil.');
      unawaited(
        _finishCapture(
          photo: photo,
          input: input,
          snapshot: snapshot,
          capturedAt: capturedAt,
          ratio: _ratio,
          saveToGallery: prefs.saveToGallery,
        ),
      );
    } on CameraException catch (error) {
      _showCameraNotice(
        'Gagal mengambil foto: ${error.description ?? error.code}',
        isError: true,
      );
    } catch (error) {
      _showCameraNotice('Gagal menyimpan foto: $error', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _overlayCapturedAt = null;
        });
      }
    }
  }

  Future<void> _finishCapture({
    required PhotoRecord photo,
    required Uint8List input,
    required LocationSnapshot? snapshot,
    required DateTime capturedAt,
    required String ratio,
    required bool saveToGallery,
  }) async {
    Uint8List? overlayPng;
    double? previewWidth;
    double? overlayPixelRatio;
    if (AppPreferences.instance.overlayEnabled && snapshot != null) {
      try {
        final renderedOverlay = await _renderPreviewOverlay(
          snapshot,
          capturedAt,
        );
        overlayPng = renderedOverlay.png;
        previewWidth = renderedOverlay.previewWidth;
        overlayPixelRatio = renderedOverlay.pixelRatio;
      } catch (_) {
        overlayPng = null;
      }
    }

    try {
      final result = await compute(renderGpsWatermark, {
        'bytes': input,
        'ratio': ratio,
        'enabled': overlayPng != null,
        'quality': AppPreferences.instance.jpegQuality,
        'overlayPng': overlayPng,
        'previewWidth': previewWidth,
        'overlayPixelRatio': overlayPixelRatio,
        'overlayLeft': 12.0,
        'overlayBottom': 14.0,
      });
      final bytes = result['bytes'] as Uint8List;
      final width = result['width'] as int;
      final height = result['height'] as int;
      final file = File(photo.path);
      await file.writeAsBytes(bytes, flush: true);
      final finished = photo.copyWith(
        width: width,
        height: height,
        bytes: await file.length(),
      );
      await PhotoRepository.instance.add(finished);
      if (!mounted) return;
      setState(() => _latest = finished);
      _showCameraNotice('Foto tersimpan di GPS Cam.');
      if (saveToGallery) unawaited(_saveToGallery(photo.path));
    } catch (error) {
      if (mounted) {
        _showCameraNotice(
          'Foto tersimpan mentah, pemrosesan gagal: $error',
          isError: true,
        );
      }
    }
  }

  Future<void> _saveToGallery(String path) async {
    try {
      await Gal.putImage(path, album: 'GPS Cam');
    } on GalException catch (error) {
      _showCameraNotice(
        'Foto tersimpan di GPS Cam. Galeri perangkat: ${error.type.message}',
        isError: true,
      );
    } catch (error) {
      _showCameraNotice(
        'Foto tersimpan di GPS Cam, tetapi gagal disalin ke galeri perangkat: $error',
        isError: true,
      );
    }
  }

  Future<({Uint8List png, double previewWidth, double pixelRatio})>
  _renderPreviewOverlay(LocationSnapshot snapshot, DateTime capturedAt) async {
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final previewImageWidth = _camera?.value.previewSize?.height;
    setState(() {
      _location = snapshot;
      _overlayCapturedAt = capturedAt;
    });
    await WidgetsBinding.instance.endOfFrame;

    final overlayObject = _overlayKey.currentContext?.findRenderObject();
    final previewObject = _previewKey.currentContext?.findRenderObject();
    if (overlayObject is! RenderRepaintBoundary ||
        !overlayObject.hasSize ||
        previewObject is! RenderBox ||
        !previewObject.hasSize) {
      throw StateError('Overlay preview belum siap untuk dirender.');
    }

    final pixelRatio = previewImageWidth == null
        ? devicePixelRatio * 2.5
        : (previewImageWidth / previewObject.size.width * devicePixelRatio)
              .clamp(1.0, 12.0);
    final image = await overlayObject.toImage(pixelRatio: pixelRatio);
    try {
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) {
        throw StateError('Overlay preview gagal dikonversi ke PNG.');
      }
      return (
        png: data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        previewWidth: previewObject.size.width,
        pixelRatio: pixelRatio,
      );
    } finally {
      image.dispose();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gpsTimer?.cancel();
    _cameraNoticeTimer?.cancel();
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gpsLabel = _location == null
        ? 'GPS belum siap'
        : 'GPS: ${_location!.accuracyLabel} (±${_location!.accuracy.toStringAsFixed(0)} m)';
    return Column(
      children: [
        AppHeader(trailing: GpsStatusBadge(label: gpsLabel), compact: true),
        Expanded(
          child: _cameraError != null
              ? _CameraError(message: _cameraError!, onRetry: _initializeCamera)
              : _camera == null || !_camera!.value.isInitialized
              ? const Center(
                  child: CircularProgressIndicator(color: GpsCamColors.lime),
                )
              : _buildPreview(),
        ),
        _captureControls(),
      ],
    );
  }

  Widget _buildPreview() {
    final controller = _camera!;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black,
              child: Center(
                child: AspectRatio(
                  aspectRatio: _previewAspectRatio(controller),
                  key: _previewKey,
                  child: ClipRect(
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: controller.value.previewSize?.height ?? 1080,
                        height: controller.value.previewSize?.width ?? 1920,
                        child: CameraPreview(controller),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(top: 12, left: 18, right: 18, child: _toolbar()),
          if (_cameraNotice != null)
            Positioned(
              top: 68,
              left: 14,
              right: 14,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: GpsCamColors.background.withValues(alpha: 0.84),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color:
                          (_cameraNoticeIsError
                                  ? GpsCamColors.danger
                                  : GpsCamColors.lime)
                              .withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _cameraNoticeIsError
                            ? Icons.warning_amber_rounded
                            : Icons.check_circle_outline_rounded,
                        color: _cameraNoticeIsError
                            ? GpsCamColors.danger
                            : GpsCamColors.lime,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _cameraNotice!,
                          style: const TextStyle(
                            color: GpsCamColors.white,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (AppPreferences.instance.overlayEnabled && _location != null)
            Positioned(
              left: 12,
              right: 12,
              bottom: 14,
              child: RepaintBoundary(
                key: _overlayKey,
                child: _LocationOverlay(
                  snapshot: _location!,
                  capturedAt: _overlayCapturedAt ?? DateTime.now(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  double _previewAspectRatio(CameraController controller) {
    switch (_ratio) {
      case '16:9':
        return 9 / 16;
      case '4:3':
        return 3 / 4;
      case '1:1':
        return 1;
      default:
        final size = controller.value.previewSize;
        if (size == null || size.height == 0) return 9 / 16;
        final width = size.width;
        final height = size.height;
        final ratio = width > height ? height / width : width / height;
        return ratio;
    }
  }

  Widget _toolbar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xDD00180F),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _toolDropdown<FlashMode>(
            icon: _flashMode == FlashMode.off
                ? Icons.flash_off_rounded
                : _flashMode == FlashMode.always
                ? Icons.flash_on_rounded
                : Icons.flash_auto_rounded,
            label: 'Flash',
            valueLabel: _flashMode == FlashMode.off
                ? 'Mati'
                : _flashMode == FlashMode.always
                ? 'Aktif'
                : 'Auto',
            options: const [
              (FlashMode.off, 'Mati'),
              (FlashMode.auto, 'Otomatis'),
              (FlashMode.always, 'Aktif'),
            ],
            onSelected: _setFlash,
          ),
          _toolDropdown<int>(
            icon: Icons.timer_outlined,
            label: 'Timer',
            valueLabel: _timerSeconds == 0 ? 'Off' : '${_timerSeconds}s',
            options: const [
              (0, 'Off'),
              (3, '3s'),
              (5, '5s'),
              (10, '10s'),
              (15, '15s'),
            ],
            onSelected: (seconds) => setState(() => _timerSeconds = seconds),
          ),
          _toolDropdown<String>(
            icon: Icons.aspect_ratio_outlined,
            label: 'Rasio',
            valueLabel: _ratio,
            options: const [
              ('Asli', 'Asli'),
              ('16:9', '16:9'),
              ('4:3', '4:3'),
              ('1:1', '1:1'),
            ],
            onSelected: (ratio) {
              setState(() => _ratio = ratio);
              AppPreferences.instance.setString('defaultRatio', ratio);
            },
          ),
          _ToolButton(
            icon: Icons.settings_outlined,
            label: 'Settings',
            onTap: _openSettings,
          ),
        ],
      ),
    );
  }

  Widget _toolDropdown<T>({
    required IconData icon,
    required String label,
    required String valueLabel,
    required List<(T, String)> options,
    required ValueChanged<T> onSelected,
  }) => Expanded(
    child: PopupMenuButton<T>(
      padding: EdgeInsets.zero,
      tooltip: label,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final option in options)
          PopupMenuItem<T>(value: option.$1, child: Text(option.$2)),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 21, color: GpsCamColors.white),
            const SizedBox(height: 1),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    valueLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: GpsCamColors.white,
                      fontSize: 9,
                    ),
                  ),
                ),
                const Icon(
                  Icons.arrow_drop_down,
                  size: 13,
                  color: GpsCamColors.white,
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _captureControls() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          GestureDetector(
            onTap: _openGallery,
            child: SizedBox(
              width: 56,
              height: 56,
              child: _latest == null
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        color: GpsCamColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: GpsCamColors.line),
                      ),
                      child: const Icon(
                        Icons.image_outlined,
                        color: GpsCamColors.muted,
                      ),
                    )
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(
                        File(_latest!.path),
                        fit: BoxFit.cover,
                        cacheWidth: 180,
                      ),
                    ),
            ),
          ),
          GestureDetector(
            onTap: _capture,
            child: Container(
              width: 82,
              height: 82,
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: GpsCamColors.lime, width: 5),
              ),
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: _busy
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: GpsCamColors.background,
                        ),
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(
            width: 56,
            height: 56,
            child: IconButton(
              onPressed: _flipCamera,
              icon: const Icon(Icons.cameraswitch_outlined, size: 34),
              color: GpsCamColors.white,
              tooltip: 'Balik kamera',
            ),
          ),
        ],
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 21, color: GpsCamColors.white),
            const SizedBox(height: 1),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: GpsCamColors.white, fontSize: 9),
            ),
          ],
        ),
      ),
    ),
  );
}

class _LocationOverlay extends StatelessWidget {
  const _LocationOverlay({required this.snapshot, required this.capturedAt});
  final LocationSnapshot snapshot;
  final DateTime capturedAt;

  @override
  Widget build(BuildContext context) {
    final date =
        '${capturedAt.day.toString().padLeft(2, '0')}/'
        '${capturedAt.month.toString().padLeft(2, '0')}/'
        '${capturedAt.year}';
    final time =
        '${capturedAt.hour.toString().padLeft(2, '0')}:'
        '${capturedAt.minute.toString().padLeft(2, '0')}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xE800180F),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GpsCamColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on, color: GpsCamColors.lime, size: 14),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  '${snapshot.latitude.toStringAsFixed(6)}, ${snapshot.longitude.toStringAsFixed(6)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: GpsCamColors.lime,
                    fontWeight: FontWeight.w800,
                    fontSize: 10,
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  '|',
                  style: TextStyle(color: GpsCamColors.muted, fontSize: 11),
                ),
              ),
              const Icon(
                Icons.calendar_today_outlined,
                color: GpsCamColors.muted,
                size: 12,
              ),
              const SizedBox(width: 3),
              Text(
                date,
                style: const TextStyle(
                  color: GpsCamColors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 7),
              const Icon(
                Icons.access_time_rounded,
                color: GpsCamColors.muted,
                size: 12,
              ),
              const SizedBox(width: 3),
              Text(
                time,
                style: const TextStyle(
                  color: GpsCamColors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const Divider(height: 10, color: GpsCamColors.line),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.map_outlined,
                color: GpsCamColors.white,
                size: 15,
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  snapshot.address,
                  style: const TextStyle(
                    color: GpsCamColors.white,
                    fontSize: 10,
                    height: 1.15,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.no_photography_outlined,
            size: 52,
            color: GpsCamColors.lime,
          ),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 18),
          FilledButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    ),
  );
}
