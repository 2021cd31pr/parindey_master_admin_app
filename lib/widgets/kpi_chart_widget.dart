import 'package:flutter/material.dart';

class MiniSparklineChart extends StatelessWidget {
  final List<double> values;
  final Color lineColor;
  final bool isCurved;

  const MiniSparklineChart({
    super.key,
    required this.values,
    this.lineColor = const Color(0xFF4F46E5), // Muted Indigo
    this.isCurved = true,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: const Size(double.infinity, 24),
      painter: _SparklinePainter(values, lineColor, isCurved),
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final bool isCurved;

  _SparklinePainter(this.values, this.lineColor, this.isCurved);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.25),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final minVal = values.reduce((a, b) => a < b ? a : b);
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    final range = (maxVal - minVal) == 0 ? 1.0 : (maxVal - minVal);

    final path = Path();
    final fillPath = Path();

    final stepX = size.width / (values.length - 1);

    for (int i = 0; i < values.length; i++) {
      final x = i * stepX;
      final normalizedY = (values[i] - minVal) / range;
      final y = size.height - (normalizedY * (size.height - 6)) - 3;

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        final prevX = (i - 1) * stepX;
        final prevNormalizedY = (values[i - 1] - minVal) / range;
        final prevY = size.height - (prevNormalizedY * (size.height - 6)) - 3;

        if (isCurved) {
          final controlX1 = prevX + stepX / 2;
          final controlY1 = prevY;
          final controlX2 = prevX + stepX / 2;
          final controlY2 = y;

          path.cubicTo(controlX1, controlY1, controlX2, controlY2, x, y);
          fillPath.cubicTo(controlX1, controlY1, controlX2, controlY2, x, y);
        } else {
          path.lineTo(x, y);
          fillPath.lineTo(x, y);
        }
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) => true;
}
