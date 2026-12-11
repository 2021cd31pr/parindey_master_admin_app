import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class MiniSparklineChart extends StatelessWidget {
  final List<double> values;
  final Color lineColor;
  final bool isCurved;

  const MiniSparklineChart({
    super.key,
    required this.values,
    this.lineColor = AppTheme.primaryAccent,
    this.isCurved = true,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey('spark_${values.join("_")}'),
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, progress, _) {
        return CustomPaint(
          size: const Size(double.infinity, 28),
          painter: _SparklinePainter(values, lineColor, isCurved, progress),
        );
      },
    );
  }
}

class _SparklinePainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final bool isCurved;
  final double progress;

  _SparklinePainter(this.values, this.lineColor, this.isCurved, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));

    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: 0.28),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final minVal = values.reduce((a, b) => a < b ? a : b);
    final maxVal = values.reduce((a, b) => a > b ? a : b);
    final range = (maxVal - minVal) == 0 ? 1.0 : (maxVal - minVal);

    final path = Path();
    final fillPath = Path();

    final stepX = values.length > 1 ? size.width / (values.length - 1) : size.width;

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
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.values != values;
}