import 'dart:math';
import 'package:flutter/material.dart';
import '../models/penalty.dart';

class WheelPainter extends CustomPainter {
  final List<Penalty> items;
  WheelPainter(this.items);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final radius = size.width / 2;
    final center = Offset(radius, radius);
    final sector = 2 * pi / items.length;
    final textPainter = TextPainter(
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );

    for (int i = 0; i < items.length; i++) {
      paint.color = i.isEven ? Colors.white10 : Colors.white12;
      final start = i * sector;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start,
        sector,
        true,
        paint,
      );

      // label
      final label = items[i].text.length > 30
          ? '${items[i].text.substring(0, 27)}…'
          : items[i].text;
      textPainter.text = TextSpan(
        text: label,
        style: const TextStyle(color: Colors.white, fontSize: 12),
      );
      textPainter.layout(maxWidth: radius * 0.8);

      final angle = start + sector / 2;
      final x = center.dx + (radius * 0.6) * cos(angle);
      final y = center.dy + (radius * 0.6) * sin(angle);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle + pi / 2);
      textPainter.paint(
        canvas,
        Offset(-textPainter.width / 2, -textPainter.height / 2),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
