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
    if (value == null) throw StateError('Preferences belum diinisialisasi.');
    return value;
  }

  bool get overlayEnabled => prefs.getBool('overlayEnabled') ?? true;
  bool get saveToGallery => prefs.getBool('saveToGallery') ?? true;
  String get defaultRatio => prefs.getString('defaultRatio') ?? 'Asli';
  int get jpegQuality => 95;

  Future<void> setBool(String key, bool value) => prefs.setBool(key, value);
  Future<void> setInt(String key, int value) => prefs.setInt(key, value);
  Future<void> setString(String key, String value) =>
      prefs.setString(key, value);
}
