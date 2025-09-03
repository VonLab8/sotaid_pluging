import 'package:flutter/material.dart';

class CornerBracketsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.orange
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    final bracketLength = 40.0;
    final margin = 50.0;
    final documentRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 1.16,
      height: size.height * 0.44,
    );

    // Top-left
    canvas.drawLine(
      Offset(documentRect.left + margin, documentRect.top + margin),
      Offset(documentRect.left + margin + bracketLength, documentRect.top + margin),
      paint,
    );
    canvas.drawLine(
      Offset(documentRect.left + margin, documentRect.top + margin),
      Offset(documentRect.left + margin, documentRect.top + margin + bracketLength),
      paint,
    );

    // Top-right
    canvas.drawLine(
      Offset(documentRect.right - margin - bracketLength, documentRect.top + margin),
      Offset(documentRect.right - margin, documentRect.top + margin),
      paint,
    );
    canvas.drawLine(
      Offset(documentRect.right - margin, documentRect.top + margin),
      Offset(documentRect.right - margin, documentRect.top + margin + bracketLength),
      paint,
    );

    // Bottom-left
    canvas.drawLine(
      Offset(documentRect.left + margin, documentRect.bottom - margin - bracketLength),
      Offset(documentRect.left + margin, documentRect.bottom - margin),
      paint,
    );
    canvas.drawLine(
      Offset(documentRect.left + margin, documentRect.bottom - margin),
      Offset(documentRect.left + margin + bracketLength, documentRect.bottom - margin),
      paint,
    );

    // Bottom-right
    canvas.drawLine(
      Offset(documentRect.right - margin - bracketLength, documentRect.bottom - margin),
      Offset(documentRect.right - margin, documentRect.bottom - margin),
      paint,
    );
    canvas.drawLine(
      Offset(documentRect.right - margin, documentRect.bottom - margin - bracketLength),
      Offset(documentRect.right - margin, documentRect.bottom - margin),
      paint,
    );
  }

  static Rect getSafeAreaRect(Size size) {
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: size.width * 0.9,
      height: size.height * 0.35,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}


