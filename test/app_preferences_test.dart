import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:gps_cam/services/app_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('camera and watermark preferences have safe defaults and persist', () async {
    SharedPreferences.setMockInitialValues({});
    await AppPreferences.instance.initialize();

    final preferences = AppPreferences.instance;
    expect(preferences.jpegQuality, 95);
    expect(preferences.defaultFlash, 'auto');
    expect(preferences.defaultCamera, 'back');
    expect(preferences.defaultResolution, 'max');
    expect(preferences.locationPrecision, 'high');
    expect(preferences.onboardingCompleted, isFalse);
    expect(preferences.gridEnabled, isFalse);
    expect(preferences.watermarkShowCoordinates, isTrue);
    expect(preferences.watermarkPosition, 'bottom');

    await preferences.setInt('jpegQuality', 90);
    await preferences.setString('defaultFlash', 'off');
    await preferences.setBool('gridEnabled', true);
    await preferences.setString('locationPrecision', 'best');
    await preferences.setBool('onboardingCompleted', true);
    await preferences.setDouble('watermarkScale', 1.2);

    expect(preferences.jpegQuality, 90);
    expect(preferences.defaultFlash, 'off');
    expect(preferences.gridEnabled, isTrue);
    expect(preferences.locationPrecision, 'best');
    expect(preferences.onboardingCompleted, isTrue);
    expect(preferences.watermarkScale, 1.2);
  });
}
