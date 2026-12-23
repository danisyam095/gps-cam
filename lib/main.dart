import 'package:flutter/material.dart';
import 'app.dart';
import 'services/app_preferences.dart';
import 'services/photo_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait([
    AppPreferences.instance.initialize(),
    PhotoRepository.instance.initialize(),
  ]);
  runApp(const GpsCamApp());
}
