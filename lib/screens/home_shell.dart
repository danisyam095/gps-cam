import 'package:flutter/material.dart';
import 'camera_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  @override
  Widget build(BuildContext context) => const Scaffold(
        body: SafeArea(child: CameraScreen()),
      );
}
