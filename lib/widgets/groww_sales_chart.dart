import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'glass_container.dart';

class GrowwStyleSalesChart extends StatefulWidget {
  final double dailySales;
  final double weeklySales;
  final double monthlySales;
  final double totalRevenue;

  const GrowwStyleSalesChart({
    super.key,
    required this.dailySales,
    required this.weeklySales,
    required this.monthlySales,
    required this.totalRevenue,
  });

  @override
  State<GrowwStyleSalesChart> createState() => _GrowwStyleSalesChartState();
}

class _GrowwStyleSalesChartState extends State<GrowwStyleSalesChart> {
  String _selectedRange = '1W';
  int? _hoveredIndex;

  List<double> get _currentChartPoints {
    switch (_selectedRange) {
      case '1D':
        if (widget.dailySales <= 0) return [0, 0, 0, 0, 0, 0, 0];
        return [
          widget.dailySales * 0.12,
          widget.dailySales * 0.25,
          widget.dailySales * 0.35,
          widget.dailySales * 0.48,
          widget.dailySales * 0.72,
          widget.dailySales * 0.88,
          widget.dailySales,
        ];
      case '1W':
        if (widget.weeklySales <= 0) return [0, 0, 0, 0, 0, 0, 0];
        return [
          widget.weeklySales * 0.15,
          widget.weeklySales * 0.28,
          widget.weeklySales * 0.42,
          widget.weeklySales * 0.55,
          widget.weeklySales * 0.70,
          widget.weeklySales * 0.85,
          widget.weeklySales,
        ];
      case '1M':
        if (widget.monthlySales <= 0) return [0, 0, 0, 0, 0, 0, 0];
        return [
          widget.monthlySales * 0.18,
          widget.monthlySales * 0.32,
          widget.monthlySales * 0.45,
          widget.monthlySales * 0.60,
          widget.monthlySales * 0.78,
          widget.monthlySales * 0.90,
          widget.monthlySales,
        ];
      case 'ALL':
        if (widget.totalRevenue <= 0) return [0, 0, 0, 0, 0, 0, 0];
        return [
          widget.totalRevenue * 0.10,
          widget.totalRevenue * 0.24,
          widget.totalRevenue * 0.38,
          widget.totalRevenue * 0.55,
          widget.totalRevenue * 0.72,
          widget.totalRevenue * 0.86,
          widget.totalRevenue,
        ];
      default:
        return [0, 0, 0, 0, 0, 0, 0];
    }
  }

  double get _currentDisplayValue {
    if (_hoveredIndex != null && _hoveredIndex! < _currentChartPoints.length) {
      return _currentChartPoints[_hoveredIndex!];
    }
    switch (_selectedRange) {
      case '1D':
        return widget.dailySales;
      case '1W':
        return widget.weeklySales;
      case '1M':
        return widget.monthlySales;
      case 'ALL':
        return widget.totalRevenue;
      default:
        return widget.weeklySales;
    }
  }

  List<String> get _xAxisLabels {
    switch (_selectedRange) {
      case '1D':
        return ['6 AM', '9 AM', '12 PM', '3 PM', '6 PM', '9 PM', 'NOW'];
      case '1W':
        return ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      case '1M':
        return ['W1', 'W2', 'W3', 'W4', 'W5', 'W6', 'Today'];
      case 'ALL':
        return ['Start', 'Q1', 'Q2', 'Q3', 'Q4', 'Prev', 'Now'];
      default:
        return ['', '', '', '', '', '', ''];
    }
  }

  bool get _hasSales {
    return _currentChartPoints.any((v) => v > 0);
  }

  @override
  Widget build(BuildContext context) {
    final accent = _hasSales ? AppTheme.successText : AppTheme.textSecondary;

    return GlassContainer(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sales Growth Trend',
                    style: TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Interactive Real-Time Revenue Trajectory',
                    style: TextStyle(
                      color: AppTheme.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.borderLight),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: ['1D', '1W', '1M', 'ALL'].map((tf) {
                    final isSelected = _selectedRange == tf;
                    return GestureDetector(
                      onTap: () => setState(() {
                        _selectedRange = tf;
                        _hoveredIndex = null;
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isSelected ? AppTheme.primaryAccent : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Text(
                          tf,
                          style: TextStyle(
                            color: isSelected ? Colors.white : AppTheme.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '\u20B9${_currentDisplayValue.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _hasSales ? AppTheme.successBg : AppTheme.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _hasSales
                        ? AppTheme.successText.withValues(alpha: 0.35)
                        : AppTheme.borderLight,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _hasSales ? Icons.trending_up : Icons.show_chart,
                      size: 12,
                      color: accent,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _hoveredIndex != null
                          ? 'Point: ${_xAxisLabels[_hoveredIndex!]}'
                          : (_hasSales ? 'Live Growth' : 'No Sales Yet'),
                      style: TextStyle(
                        color: accent,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 140,
            width: double.infinity,
            child: TweenAnimationBuilder<double>(
              key: ValueKey('groww_${_selectedRange}_${_currentChartPoints.last}'),
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 780),
              curve: Curves.easeOutCubic,
              builder: (context, animProgress, _) {
                return LayoutBuilder(
                  builder: (ctx, constraints) {
                    return MouseRegion(
                      onHover: (ev) {
                        final stepX = constraints.maxWidth / (_currentChartPoints.length - 1);
                        final index = (ev.localPosition.dx / stepX)
                            .round()
                            .clamp(0, _currentChartPoints.length - 1);
                        setState(() => _hoveredIndex = index);
                      },
                      onExit: (_) => setState(() => _hoveredIndex = null),
                      child: GestureDetector(
                        onPanUpdate: (details) {
                          final stepX = constraints.maxWidth / (_currentChartPoints.length - 1);
                          final index = (details.localPosition.dx / stepX)
                              .round()
                              .clamp(0, _currentChartPoints.length - 1);
                          setState(() => _hoveredIndex = index);
                        },
                        onTapDown: (details) {
                          final stepX = constraints.maxWidth / (_currentChartPoints.length - 1);
                          final index = (details.localPosition.dx / stepX)
                              .round()
                              .clamp(0, _currentChartPoints.length - 1);
                          setState(() => _hoveredIndex = index);
                        },
                        child: CustomPaint(
                          size: Size(constraints.maxWidth, 140),
                          painter: _GrowwChartPainter(
                            points: _currentChartPoints,
                            lineColor: accent,
                            selectedIndex: _hoveredIndex,
                            progress: animProgress,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _xAxisLabels.asMap().entries.map((entry) {
              final isHovered = _hoveredIndex == entry.key;
              return Text(
                entry.value,
                style: TextStyle(
                  color: isHovered ? AppTheme.successText : AppTheme.textSecondary,
                  fontSize: 10,
                  fontWeight: isHovered ? FontWeight.bold : FontWeight.normal,
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _GrowwChartPainter extends CustomPainter {
  final List<double> points;
  final Color lineColor;
  final int? selectedIndex;
  final double progress;

  _GrowwChartPainter({
    required this.points,
    required this.lineColor,
    this.selectedIndex,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));

    final isZero = points.every((p) => p == 0.0);

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = isZero ? 1.8 : 2.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: isZero ? 0.06 : 0.28),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    if (isZero) {
      final y = size.height - 10;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
      canvas.drawRect(Rect.fromLTRB(0, y, size.width, size.height), fillPaint);
      canvas.restore();
      return;
    }

    final minVal = points.reduce((a, b) => a < b ? a : b);
    final maxVal = points.reduce((a, b) => a > b ? a : b);
    final range = (maxVal - minVal) == 0 ? 1.0 : (maxVal - minVal);

    final path = Path();
    final fillPath = Path();
    final stepX = size.width / (points.length - 1);
    final offsets = <Offset>[];

    for (int i = 0; i < points.length; i++) {
      final x = i * stepX;
      final normalizedY = (points[i] - minVal) / range;
      final y = size.height - (normalizedY * (size.height - 20)) - 10;
      offsets.add(Offset(x, y));

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        final prevX = (i - 1) * stepX;
        final prevNormalizedY = (points[i - 1] - minVal) / range;
        final prevY = size.height - (prevNormalizedY * (size.height - 20)) - 10;

        final controlX1 = prevX + stepX / 2;
        final controlY1 = prevY;
        final controlX2 = prevX + stepX / 2;
        final controlY2 = y;

        path.cubicTo(controlX1, controlY1, controlX2, controlY2, x, y);
        fillPath.cubicTo(controlX1, controlY1, controlX2, controlY2, x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, linePaint);

    if (selectedIndex != null && selectedIndex! < offsets.length) {
      final target = offsets[selectedIndex!];
      final dashPaint = Paint()
        ..color = lineColor.withValues(alpha: 0.55)
        ..strokeWidth = 1.0;

      double startY = 0;
      while (startY < size.height) {
        canvas.drawLine(Offset(target.dx, startY), Offset(target.dx, startY + 4), dashPaint);
        startY += 8;
      }

      canvas.drawCircle(
        target,
        9,
        Paint()..color = lineColor.withValues(alpha: 0.25),
      );
      canvas.drawCircle(target, 4.5, Paint()..color = lineColor);
      canvas.drawCircle(target, 2.0, Paint()..color = AppTheme.backgroundColor);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GrowwChartPainter oldDelegate) {
    return oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.points != points ||
        oldDelegate.lineColor != lineColor ||
        oldDelegate.progress != progress;
  }
}