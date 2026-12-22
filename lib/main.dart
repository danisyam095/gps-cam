import 'package:flutter/material.dart';
import 'app.dart';
import 'services/photo_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PhotoRepository.instance.initialize();
  runApp(const GpsCamApp());
}
