import 'dart:async';
import 'package:flutter/material.dart';
import '../theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onComplete});
  final VoidCallback onComplete;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1200), widget.onComplete);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF00160D), Color(0xFF032817), Color(0xFF00170E)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              top: -100,
              left: -80,
              child: _glow(280),
            ),
            Positioned(
              bottom: -120,
              right: -90,
              child: _glow(300),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 112,
                    height: 112,
                    decoration: BoxDecoration(
                      color: GpsCamColors.lime,
                      borderRadius: BorderRadius.circular(36),
                    ),
                    child: const Icon(Icons.camera_alt_rounded,
                        color: GpsCamColors.background, size: 64),
                  ),
                  const SizedBox(height: 22),
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(fontSize: 42, fontWeight: FontWeight.w800),
                      children: [
                        TextSpan(text: 'GPS ', style: TextStyle(color: Colors.white)),
                        TextSpan(text: 'Cam', style: TextStyle(color: GpsCamColors.lime)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 36),
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: GpsCamColors.lime,
                    ),
                  ),
                ],
              ),
            ),
            const Positioned(
              bottom: 42,
              left: 0,
              right: 0,
              child: Column(
                children: [
                  Text('Dibuat oleh', style: TextStyle(color: GpsCamColors.white)),
                  SizedBox(height: 4),
                  Text('Dani Syam',
                      style: TextStyle(
                        color: GpsCamColors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      )),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _glow(double size) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [GpsCamColors.lime.withValues(alpha: 0.18), Colors.transparent],
          ),
        ),
      );
}
