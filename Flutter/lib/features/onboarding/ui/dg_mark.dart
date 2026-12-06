import 'package:flutter/material.dart';

/// Temporary "D-ring" monogram (until the final logo).
class DgMark extends StatelessWidget {
  const DgMark({super.key, this.size = 96, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _MarkPainter(color), child: SizedBox.square(dimension: size));
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 108;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final rect = Rect.fromCircle(center: Offset(54 * s, 54 * s), radius: 28 * s);
    // Faint left half.
    canvas.drawArc(rect, 1.5708, 3.14159, false, paint..color = color.withValues(alpha: 0.28));
    // Stem + right half.
    paint.color = color;
    canvas.drawLine(Offset(54 * s, 26 * s), Offset(54 * s, 82 * s), paint);
    canvas.drawArc(rect, -1.5708, 3.14159, false, paint);
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color;
}
