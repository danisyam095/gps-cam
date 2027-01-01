import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  AppPreferences._();
  static final instance = AppPreferences._();

  SharedPreferences? _prefs;

  Future<void> initialize() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get prefs {
    final value = _prefs;
    if (value == null) {
      throw StateError('Preferences belum diinisialisasi.');
    }
    return value;
  }

  bool get overlayEnabled => prefs.getBool('overlayEnabled') ?? true;
  bool get saveToGallery => prefs.getBool('saveToGallery') ?? true;
  String get defaultRatio => prefs.getString('defaultRatio') ?? 'Asli';
  int get jpegQuality => prefs.getInt('jpegQuality') ?? 95;
  String get defaultFlash => prefs.getString('defaultFlash') ?? 'auto';
  String get defaultCamera => prefs.getString('defaultCamera') ?? 'back';
  String get defaultResolution => prefs.getString('defaultResolution') ?? 'max';
  bool get gridEnabled => prefs.getBool('gridEnabled') ?? false;
  String get locationPrecision => prefs.getString('locationPrecision') ?? 'high';
  bool get onboardingCompleted => prefs.getBool('onboardingCompleted') ?? false;

  bool get watermarkShowCoordinates =>
      prefs.getBool('watermarkShowCoordinates') ?? true;
  bool get watermarkShowAddress =>
      prefs.getBool('watermarkShowAddress') ?? true;
  bool get watermarkShowDateTime =>
      prefs.getBool('watermarkShowDateTime') ?? true;
  bool get watermarkShowDetails =>
      prefs.getBool('watermarkShowDetails') ?? true;
  String get watermarkTitle => prefs.getString('watermarkTitle') ?? '';
  String get watermarkNote => prefs.getString('watermarkNote') ?? '';
  String get watermarkPosition =>
      prefs.getString('watermarkPosition') ?? 'bottom';
  int get watermarkTextColor =>
      prefs.getInt('watermarkTextColor') ?? 0xFFB8F56A;
  double get watermarkBackgroundOpacity =>
      prefs.getDouble('watermarkBackgroundOpacity') ?? 0.88;
  double get watermarkScale => prefs.getDouble('watermarkScale') ?? 1.0;

  Future<void> setBool(String key, bool value) => prefs.setBool(key, value);
  Future<void> setInt(String key, int value) => prefs.setInt(key, value);
  Future<void> setDouble(String key, double value) =>
      prefs.setDouble(key, value);
  Future<void> setString(String key, String value) =>
      prefs.setString(key, value);
}
