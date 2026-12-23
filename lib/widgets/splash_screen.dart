import 'dart:async';
import 'package:flutter/material.dart';
import '../theme.dart';
import 'gps_cam_logo.dart';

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
    _timer = Timer(const Duration(milliseconds: 600), widget.onComplete);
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
            const Positioned.fill(
              child: CustomPaint(painter: _SplashBackdrop()),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const GpsCamLogo(width: 112),
                  const SizedBox(height: 22),
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w800,
                      ),
                      children: [
                        TextSpan(
                          text: 'GPS ',
                          style: TextStyle(color: Colors.white),
                        ),
                        TextSpan(
                          text: 'Cam',
                          style: TextStyle(color: GpsCamColors.lime),
                        ),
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
                  Text(
                    'Dibuat oleh',
                    style: TextStyle(color: GpsCamColors.white),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Dani Syam',
                    style: TextStyle(
                      color: GpsCamColors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashBackdrop extends CustomPainter {
  const _SplashBackdrop();

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;

    final topWave = Path()
      ..moveTo(0, 0)
      ..lineTo(width * 0.48, 0)
      ..cubicTo(
        width * 0.38,
        height * 0.08,
        width * 0.25,
        height * 0.12,
        0,
        height * 0.22,
      )
      ..close();
    final topPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF69C900), Color(0xFF154D18), Color(0xFF062A17)],
      ).createShader(Rect.fromLTWH(0, 0, width * 0.55, height * 0.25));
    canvas.drawPath(topWave, topPaint);

    final topShade = Path()
      ..moveTo(0, height * 0.16)
      ..cubicTo(
        width * 0.22,
        height * 0.09,
        width * 0.44,
        height * 0.04,
        width * 0.62,
        0,
      )
      ..lineTo(width * 0.48, 0)
      ..cubicTo(
        width * 0.32,
        height * 0.13,
        width * 0.14,
        height * 0.19,
        0,
        height * 0.28,
      )
      ..close();
    canvas.drawPath(
      topShade,
      Paint()..color = const Color(0xFF00351A).withValues(alpha: 0.72),
    );

    final bottomWave = Path()
      ..moveTo(0, height)
      ..lineTo(width, height)
      ..lineTo(width, height * 0.72)
      ..cubicTo(
        width * 0.78,
        height * 0.78,
        width * 0.58,
        height * 0.90,
        width * 0.35,
        height * 0.91,
      )
      ..cubicTo(
        width * 0.22,
        height * 0.91,
        width * 0.12,
        height * 0.94,
        0,
        height,
      )
      ..close();
    canvas.drawPath(
      bottomWave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF4F9D00), Color(0xFF0D461E), Color(0xFF00170E)],
        ).createShader(Rect.fromLTWH(0, height * 0.70, width, height * 0.30)),
    );

    final bottomShade = Path()
      ..moveTo(0, height * 0.94)
      ..cubicTo(
        width * 0.24,
        height * 0.86,
        width * 0.52,
        height * 0.94,
        width * 0.76,
        height * 0.85,
      )
      ..cubicTo(
        width * 0.86,
        height * 0.81,
        width * 0.94,
        height * 0.76,
        width,
        height * 0.74,
      )
      ..lineTo(width, height * 0.86)
      ..cubicTo(
        width * 0.74,
        height * 0.96,
        width * 0.45,
        height * 0.98,
        width * 0.20,
        height,
      )
      ..lineTo(0, height)
      ..close();
    canvas.drawPath(
      bottomShade,
      Paint()..color = const Color(0xFF00391B).withValues(alpha: 0.80),
    );
  }

  @override
  bool shouldRepaint(covariant _SplashBackdrop oldDelegate) => false;
}
