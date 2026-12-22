import 'dart:async';
import 'package:flutter/material.dart';
import 'screens/home_shell.dart';
import 'theme.dart';
import 'widgets/splash_screen.dart';

class GpsCamApp extends StatefulWidget {
  const GpsCamApp({super.key});

  @override
  State<GpsCamApp> createState() => _GpsCamAppState();
}

class _GpsCamAppState extends State<GpsCamApp> {
  bool _ready = false;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GPS Cam',
      debugShowCheckedModeBanner: false,
      theme: GpsCamTheme.dark,
      home: _ready
          ? const HomeShell()
          : SplashScreen(onComplete: () {
              if (mounted) setState(() => _ready = true);
            }),
    );
  }
}
