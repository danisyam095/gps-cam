import 'package:flutter/material.dart';
import 'screens/home_shell.dart';
import 'screens/permission_onboarding_screen.dart';
import 'services/app_preferences.dart';
import 'theme.dart';
import 'widgets/splash_screen.dart';

class GpsCamApp extends StatefulWidget {
  const GpsCamApp({super.key});

  @override
  State<GpsCamApp> createState() => _GpsCamAppState();
}

class _GpsCamAppState extends State<GpsCamApp> {
  bool _ready = false;
  bool _showOnboarding = !AppPreferences.instance.onboardingCompleted;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GPS Cam',
      debugShowCheckedModeBanner: false,
      theme: GpsCamTheme.dark,
      home: !_ready
          ? SplashScreen(
              onComplete: () {
                if (mounted) setState(() => _ready = true);
              },
            )
          : _showOnboarding
          ? PermissionOnboardingScreen(
              onCompleted: () {
                if (mounted) setState(() => _showOnboarding = false);
              },
            )
          : const HomeShell(),
    );
  }
}
