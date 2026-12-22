import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  AppPreferences._();
  static final instance = AppPreferences._();

  static const overlayTemplates = [
    'Standar',
    'Ringkas',
    'Koordinat',
    'Laporan',
    'Minimalis',
  ];

  SharedPreferences? _prefs;
  Future<void> initialize() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  SharedPreferences get prefs {
    final value = _prefs;
    if (value == null) throw StateError('Preferences belum diinisialisasi.');
    return value;
  }

  bool get overlayEnabled => prefs.getBool('overlayEnabled') ?? true;
  bool get saveToGallery => prefs.getBool('saveToGallery') ?? true;
  int get jpegQuality => prefs.getInt('jpegQuality') ?? 92;
  int get minAccuracy => prefs.getInt('minAccuracy') ?? 20;
  String get defaultRatio => prefs.getString('defaultRatio') ?? 'Asli';
  String get overlayTemplate {
    final value = prefs.getString('overlayTemplate') ?? 'Standar';
    return overlayTemplates.contains(value) ? value : 'Standar';
  }

  Future<void> setBool(String key, bool value) => prefs.setBool(key, value);
  Future<void> setInt(String key, int value) => prefs.setInt(key, value);
  Future<void> setString(String key, String value) => prefs.setString(key, value);
}
