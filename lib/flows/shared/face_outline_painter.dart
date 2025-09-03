import 'package:flutter/material.dart';

class FaceOutlinePainter extends CustomPainter {
  final bool isRecording;
  final double animationValue;
  final double pulseValue;

  FaceOutlinePainter({
    required this.isRecording,
    required this.animationValue,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 50);
    final radius = size.width * 0.3;
    final outlinePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;

    if (isRecording) {
      outlinePaint.color = Color.lerp(
        Colors.green,
        Colors.green.withOpacity(0.5),
        pulseValue,
      )!;
    } else {
      outlinePaint.color = Colors.white.withOpacity(0.8);
    }

    final rect = Rect.fromCenter(
      center: center,
      width: radius * 3.0,
      height: radius * 4.0,
    );
    canvas.drawOval(rect, outlinePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}


