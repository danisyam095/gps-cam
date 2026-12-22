import 'package:flutter/material.dart';
import '../theme.dart';

class GpsCamLogo extends StatelessWidget {
  const GpsCamLogo({
    super.key,
    this.width = 48,
    this.background = GpsCamColors.background,
  });

  final double width;
  final Color background;

  @override
  Widget build(BuildContext context) {
    final height = width * 1.18;
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(width, height),
            painter: _PinPainter(),
          ),
          Positioned(
            top: height * 0.13,
            child: Container(
              width: width * 0.58,
              height: width * 0.58,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: background,
              ),
              child: Icon(
                Icons.camera_alt_rounded,
                color: GpsCamColors.lime,
                size: width * 0.36,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PinPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final path = Path()
      ..moveTo(cx, h)
      ..cubicTo(cx - w * 0.08, h * 0.82, w * 0.04, h * 0.59, w * 0.04, h * 0.39)
      ..cubicTo(w * 0.04, h * 0.17, w * 0.23, h * 0.01, cx, h * 0.01)
      ..cubicTo(w * 0.77, h * 0.01, w * 0.96, h * 0.17, w * 0.96, h * 0.39)
      ..cubicTo(w * 0.96, h * 0.59, cx + w * 0.08, h * 0.82, cx, h)
      ..close();

    canvas.drawPath(path, Paint()..color = GpsCamColors.lime);
  }

  @override
  bool shouldRepaint(covariant _PinPainter oldDelegate) => false;
}
