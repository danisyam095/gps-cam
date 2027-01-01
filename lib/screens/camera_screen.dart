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
  bool _gridEnabled = false;
  double _zoomLevel = 1.0;
  String _configuredResolution = 'max';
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
  bool _routeCovered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final preferences = AppPreferences.instance;
    _ratio = preferences.defaultRatio;
    _gridEnabled = preferences.gridEnabled;
    _configuredResolution = preferences.defaultResolution;
    _flashMode = _flashModeFrom(preferences.defaultFlash);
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
    if (_busy) return;
    await _suspendForSecondaryRoute();
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              const Scaffold(body: SafeArea(child: GalleryScreen())),
        ),
      );
    } finally {
      if (mounted) await _resumeAfterSecondaryRoute();
    }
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
      if (_paused || _routeCovered || !mounted) return;
      if (_cameras.isEmpty) {
        if (mounted) {
          setState(
            () => _cameraError = 'Kamera tidak ditemukan pada perangkat ini.',
          );
        }
        return;
      }
      final preferredDirection = AppPreferences.instance.defaultCamera == 'front'
          ? CameraLensDirection.front
          : CameraLensDirection.back;
      final preferredIndex = _cameras.indexWhere(
        (camera) => camera.lensDirection == preferredDirection,
      );
      _cameraIndex = preferredIndex >= 0
          ? preferredIndex
          : _cameraIndex.clamp(0, _cameras.length - 1);
      CameraController? controller;
      CameraException? lastError;
      final requestedPreset = _resolutionPreset(
        AppPreferences.instance.defaultResolution,
      );
      final fallbackPresets = <ResolutionPreset>[
        ResolutionPreset.max,
        ResolutionPreset.ultraHigh,
        ResolutionPreset.veryHigh,
        ResolutionPreset.high,
        ResolutionPreset.medium,
        ResolutionPreset.low,
      ];
      final presets = <ResolutionPreset>[
        requestedPreset,
        ...fallbackPresets.where((preset) => preset != requestedPreset),
      ];
      for (final preset in presets) {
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
      if (_paused || _routeCovered) {
        await controller.dispose();
        return;
      }
      setState(() {
        _camera = controller;
        _cameraError = null;
        _zoomLevel = 1.0;
        _configuredResolution = AppPreferences.instance.defaultResolution;
      });
    } on CameraException catch (error) {
      if (mounted) setState(() => _cameraError = _cameraMessage(error));
    } catch (error) {
      if (mounted) setState(() => _cameraError = 'Kamera gagal dibuka: $error');
    }
  }

  ResolutionPreset _resolutionPreset(String value) {
    switch (value) {
      case 'low':
        return ResolutionPreset.low;
      case 'medium':
        return ResolutionPreset.medium;
      case 'high':
        return ResolutionPreset.high;
      case 'veryHigh':
        return ResolutionPreset.veryHigh;
      case 'ultraHigh':
        return ResolutionPreset.ultraHigh;
      default:
        return ResolutionPreset.max;
    }
  }

  FlashMode _flashModeFrom(String value) {
    switch (value) {
      case 'off':
        return FlashMode.off;
      case 'always':
        return FlashMode.always;
      default:
        return FlashMode.auto;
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

  Future<void> _suspendForSecondaryRoute() async {
    _routeCovered = true;
    _gpsTimer?.cancel();
    _gpsTimer = null;
    await LocationService.instance.dispose();
    final pending = _cameraInitialization;
    if (pending != null) {
      await pending;
    }
    final controller = _camera;
    _camera = null;
    if (mounted) setState(() {});
    await controller?.dispose();
  }

  Future<void> _resumeAfterSecondaryRoute() async {
    if (!mounted) return;
    _routeCovered = false;
    if (_paused) return;

    LocationService.instance.startCompass();
    _gpsTimer ??= Timer.periodic(
      const Duration(seconds: 30),
      (_) => _refreshLocation(),
    );
    unawaited(_refreshLocation());
    await _resumeCamera();
  }

  Future<void> _resumeCamera() async {
    final pending = _cameraInitialization;
    if (pending != null) {
      await pending;
    }
    if (mounted && !_paused && !_routeCovered && _camera == null) {
      await _initializeCamera();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _paused = true;
      _gpsTimer?.cancel();
      _gpsTimer = null;
      unawaited(LocationService.instance.dispose());
      final controller = _camera;
      _camera = null;
      if (controller != null) {
        unawaited(controller.dispose());
      }
    } else if (state == AppLifecycleState.resumed) {
      _paused = false;
      if (!_routeCovered) {
        LocationService.instance.startCompass();
        unawaited(_resumeCamera());
        _refreshLocation();
        _gpsTimer ??= Timer.periodic(
          const Duration(seconds: 30),
          (_) => _refreshLocation(),
        );
      }
    }
  }

  Future<void> _setFlash(FlashMode mode) async {
    setState(() => _flashMode = mode);
    final preference = switch (mode) {
      FlashMode.off => 'off',
      FlashMode.always => 'always',
      _ => 'auto',
    };
    await AppPreferences.instance.setString('defaultFlash', preference);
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
    await _suspendForSecondaryRoute();
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) =>
              const Scaffold(body: SafeArea(child: SettingsScreen())),
        ),
      );
    } finally {
      if (mounted) {
        final preferences = AppPreferences.instance;
        setState(() {
          _ratio = preferences.defaultRatio;
          _gridEnabled = preferences.gridEnabled;
          _flashMode = _flashModeFrom(preferences.defaultFlash);
        });
        await _resumeAfterSecondaryRoute();
      }
    }
  }

  Future<void> _setFocusAndExposure(Offset position) async {
    final controller = _camera;
    final renderObject = _previewKey.currentContext?.findRenderObject();
    if (controller == null ||
        !controller.value.isInitialized ||
        renderObject is! RenderBox ||
        renderObject.size.isEmpty) {
      return;
    }
    final point = Offset(
      (position.dx / renderObject.size.width).clamp(0.0, 1.0),
      (position.dy / renderObject.size.height).clamp(0.0, 1.0),
    );
    try {
      await controller.setFocusPoint(point);
      await controller.setExposurePoint(point);
      if (mounted) _showCameraNotice('Fokus dan eksposur diperbarui.');
    } on CameraException catch (_) {
      if (mounted) {
        _showCameraNotice(
          'Kontrol fokus atau eksposur tidak didukung kamera ini.',
          isError: true,
        );
      }
    } catch (error) {
      if (mounted) {
        _showCameraNotice('Gagal mengatur fokus: $error', isError: true);
      }
    }
  }

  Future<void> _applyZoomLevel(
    CameraController controller,
    double value,
  ) async {
    try {
      await controller.setZoomLevel(value);
    } on CameraException catch (error) {
      if (mounted) {
        _showCameraNotice(
          'Zoom tidak dapat diterapkan: ${error.description ?? error.code}',
          isError: true,
        );
      }
    } catch (error) {
      if (mounted) {
        _showCameraNotice('Gagal mengatur zoom: $error', isError: true);
      }
    }
  }

  Future<void> _showZoomPicker() async {
    final controller = _camera;
    if (controller == null || !controller.value.isInitialized) return;

    try {
      final minimum = await controller.getMinZoomLevel();
      final maximum = await controller.getMaxZoomLevel();
      if (!mounted) return;
      if (maximum <= minimum) {
        _showCameraNotice('Zoom tambahan tidak didukung kamera ini.');
        return;
      }
      var level = _zoomLevel.clamp(minimum, maximum);
      await showModalBottomSheet<void>(
        context: context,
        backgroundColor: GpsCamColors.surface,
        builder: (sheetContext) => StatefulBuilder(
          builder: (context, setSheetState) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.zoom_in, color: GpsCamColors.lime),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'Zoom kamera',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      Text(
                        '${level.toStringAsFixed(1)}×',
                        style: const TextStyle(
                          color: GpsCamColors.lime,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    min: minimum,
                    max: maximum,
                    value: level,
                    onChanged: (value) {
                      setSheetState(() => level = value);
                      setState(() => _zoomLevel = value);
                      unawaited(_applyZoomLevel(controller, value));
                    },
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${minimum.toStringAsFixed(1)}×'),
                      Text('${maximum.toStringAsFixed(1)}×'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } on CameraException catch (error) {
      _showCameraNotice(
        'Kontrol zoom tidak tersedia: ${error.description ?? error.code}',
        isError: true,
      );
    } catch (error) {
      _showCameraNotice('Gagal membuka kontrol zoom: $error', isError: true);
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
    final direction = _cameras[_cameraIndex].lensDirection;
    await AppPreferences.instance.setString(
      'defaultCamera',
      direction == CameraLensDirection.front ? 'front' : 'back',
    );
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

      final capturedAt = DateTime.now();
      final prefs = AppPreferences.instance;
      Uint8List? overlayPng;
      double? previewWidth;
      double? overlayPixelRatio;
      if (prefs.overlayEnabled) {
        final renderedOverlay = await _renderPreviewOverlay(
          snapshot,
          capturedAt,
        );
        overlayPng = renderedOverlay.png;
        previewWidth = renderedOverlay.previewWidth;
        overlayPixelRatio = renderedOverlay.pixelRatio;
      }

      final rawFile = await controller.takePicture();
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
      try {
        await File(rawFile.path).delete();
      } catch (_) {
        // The camera plugin may already have removed its temporary capture.
      }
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
      if (!mounted) return;
      await _finishCapture(
        photo: photo,
        input: input,
        overlayPng: overlayPng,
        previewWidth: previewWidth,
        overlayPixelRatio: overlayPixelRatio,
        ratio: _ratio,
        saveToGallery: prefs.saveToGallery,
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
    required Uint8List? overlayPng,
    required double? previewWidth,
    required double? overlayPixelRatio,
    required String ratio,
    required bool saveToGallery,
  }) async {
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
        'overlayBottom': AppPreferences.instance.watermarkPosition == 'bottom' ? 14.0 : null,
        'overlayTop': AppPreferences.instance.watermarkPosition == 'top' ? 14.0 : null,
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
      try {
        // Keep an accessible original photo if image compositing fails.
        final file = File(photo.path);
        await file.writeAsBytes(input, flush: true);
        final fallback = photo.copyWith(bytes: input.length);
        await PhotoRepository.instance.add(fallback);
        if (mounted) {
          setState(() => _latest = fallback);
          _showCameraNotice(
            'Foto asli tersimpan, tetapi watermark gagal diterapkan: $error',
            isError: true,
          );
        }
        if (saveToGallery) unawaited(_saveToGallery(photo.path));
      } catch (saveError) {
        if (mounted) {
          _showCameraNotice(
            'Foto gagal diproses dan disimpan: $saveError',
            isError: true,
          );
        }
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
  _renderPreviewOverlay(LocationSnapshot? snapshot, DateTime capturedAt) async {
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
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapDown: (details) =>
                              _setFocusAndExposure(details.localPosition),
                          child: CameraPreview(controller),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_gridEnabled)
            const Positioned.fill(
              child: IgnorePointer(child: CustomPaint(painter: _CameraGridPainter())),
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
          if (AppPreferences.instance.overlayEnabled &&
              (_location != null || _overlayCapturedAt != null))
            Positioned(
              left: 12,
              right: 12,
              top: AppPreferences.instance.watermarkPosition == 'top'
                  ? 14
                  : null,
              bottom: AppPreferences.instance.watermarkPosition == 'bottom'
                  ? 14
                  : null,
              child: RepaintBoundary(
                key: _overlayKey,
                child: Transform.scale(
                  scale: AppPreferences.instance.watermarkScale,
                  alignment:
                      AppPreferences.instance.watermarkPosition == 'top'
                      ? Alignment.topCenter
                      : Alignment.bottomCenter,
                  child: _LocationOverlay(
                    snapshot: _location,
                    capturedAt: _overlayCapturedAt ?? DateTime.now(),
                  ),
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
          _toolDropdown<bool>(
            icon: Icons.grid_3x3_outlined,
            label: 'Grid',
            valueLabel: _gridEnabled ? 'Aktif' : 'Mati',
            options: const [(false, 'Mati'), (true, 'Aktif')],
            onSelected: (enabled) {
              setState(() => _gridEnabled = enabled);
              AppPreferences.instance.setBool('gridEnabled', enabled);
            },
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
            icon: Icons.zoom_in_rounded,
            label: 'Zoom',
            onTap: _showZoomPicker,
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
                    style: TextStyle(
                      color: accent,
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
  const _LocationOverlay({
    required this.snapshot,
    required this.capturedAt,
  });

  final LocationSnapshot? snapshot;
  final DateTime capturedAt;

  @override
  Widget build(BuildContext context) {
    final preferences = AppPreferences.instance;
    final accent = Color(preferences.watermarkTextColor);
    final date =
        '${capturedAt.day.toString().padLeft(2, '0')}/'
        '${capturedAt.month.toString().padLeft(2, '0')}/'
        '${capturedAt.year}';
    final time =
        '${capturedAt.hour.toString().padLeft(2, '0')}:'
        '${capturedAt.minute.toString().padLeft(2, '0')}';
    final details = <String>[
      if (snapshot?.accuracy != null)
        'Akurasi ±${snapshot!.accuracy.toStringAsFixed(0)} m',
      if (snapshot?.altitude != null)
        'Elevasi ${snapshot!.altitude.toStringAsFixed(0)} m',
      if (snapshot?.speed != null)
        'Kecepatan ${(snapshot!.speed * 3.6).toStringAsFixed(1)} km/j',
      if (snapshot?.heading != null)
        'Arah ${snapshot!.heading!.toStringAsFixed(0)}°',
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: GpsCamColors.background.withValues(
          alpha: preferences.watermarkBackgroundOpacity,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GpsCamColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (preferences.watermarkTitle.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                preferences.watermarkTitle.trim(),
                style: TextStyle(
                  color: accent,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
          if (preferences.watermarkShowCoordinates && snapshot != null)
            Row(
              children: [
                Icon(Icons.location_on, color: accent, size: 14),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    '${snapshot!.latitude.toStringAsFixed(6)}, ${snapshot!.longitude.toStringAsFixed(6)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          if (preferences.watermarkShowDateTime)
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    color: GpsCamColors.muted,
                    size: 12,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    date,
                    style: const TextStyle(
                      color: GpsCamColors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(
                    Icons.access_time_rounded,
                    color: GpsCamColors.muted,
                    size: 12,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    time,
                    style: TextStyle(
                      color: accent,
                      fontSize: 9,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          if (preferences.watermarkShowAddress &&
              (snapshot?.address.trim().isNotEmpty ?? false))
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Row(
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
                      snapshot!.address,
                      style: TextStyle(
                        color: accent,
                        fontSize: 10,
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (preferences.watermarkShowDetails && details.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                details.join('  •  '),
                style: TextStyle(
                  color: accent,
                  fontSize: 9,
                ),
              ),
            ),
          if (preferences.watermarkNote.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: Text(
                preferences.watermarkNote.trim(),
                style: TextStyle(
                  color: accent,
                  fontSize: 10,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CameraGridPainter extends CustomPainter {
  const _CameraGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.48)
      ..strokeWidth = 1;
    for (var index = 1; index <= 2; index++) {
      final x = size.width * index / 3;
      final y = size.height * index / 3;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _CameraGridPainter oldDelegate) => false;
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
