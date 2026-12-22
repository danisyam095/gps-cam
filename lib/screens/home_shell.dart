import 'package:flutter/material.dart';
import '../widgets/bottom_nav.dart';
import 'camera_screen.dart';
import 'gallery_screen.dart';
import 'overlay_templates_screen.dart';
import 'settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  Widget _page() {
    switch (_index) {
      case 1:
        return const GalleryScreen();
      case 2:
        return const OverlayTemplatesScreen();
      case 3:
        return const SettingsScreen();
      default:
        return const CameraScreen();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(bottom: false, child: _page()),
        bottomNavigationBar: GpsBottomNav(
          currentIndex: _index,
          onChanged: (index) => setState(() => _index = index),
        ),
      );
}
