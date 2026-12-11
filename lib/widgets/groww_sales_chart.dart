import 'package:flutter/material.dart';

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
  String _selectedFilter = '1W'; // '1D', '1W', '1M', 'ALL'
  int? _hoveredIndex;

  double get _currentSalesValue {
    switch (_selectedFilter) {
      case '1D':
        return widget.dailySales;
      case '1W':
        return widget.weeklySales;
      case '1M':
        return widget.monthlySales;
      case 'ALL':
      default:
        return widget.totalRevenue;
    }
  }

  bool get _hasSales => _currentSalesValue > 0.0;

  List<double> get _currentChartPoints {
    final val = _currentSalesValue;
    if (val <= 0.0) {
      return [0.0, 0.0, 0.0, 0.0];
    }
    switch (_selectedFilter) {
      case '1D':
        return [val * 0.15, val * 0.45, val * 0.75, val];
      case '1W':
        return [val * 0.1, val * 0.35, val * 0.65, val];
      case '1M':
        return [val * 0.2, val * 0.4, val * 0.7, val];
      case 'ALL':
      default:
        return [val * 0.15, val * 0.3, val * 0.6, val];
    }
  }

  List<String> get _xAxisLabels {
    switch (_selectedFilter) {
      case '1D':
        return ['9 AM', '12 PM', '4 PM', '8 PM'];
      case '1W':
        return ['Mon', 'Wed', 'Fri', 'Sun'];
      case '1M':
        return ['Week 1', 'Week 2', 'Week 3', 'Week 4'];
      case 'ALL':
      default:
        return ['Q1', 'Q2', 'Q3', 'Q4'];
    }
  }

  @override
  Widget build(BuildContext context) {
    final displayAmount = _hoveredIndex != null
        ? _currentChartPoints[_hoveredIndex!]
        : _currentSalesValue;

    final displayLabel = _hoveredIndex != null
        ? _xAxisLabels[_hoveredIndex!]
        : _selectedFilter;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Segment Control
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Revenue Analytics',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
              Row(
                children: ['1D', '1W', '1M', 'ALL'].map((filter) {
                  final isSelected = _selectedFilter == filter;
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedFilter = filter;
                        _hoveredIndex = null;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(left: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF059669) : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        filter,
                        style: TextStyle(
                          color: isSelected ? Colors.white : const Color(0xFF64748B),
                          fontSize: 11,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Groww Style Hero Balance Display
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '₹${displayAmount.toStringAsFixed(2)}',
                style: const TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _hasSales ? const Color(0xFFECFDF5) : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _hasSales ? Icons.arrow_upward : Icons.remove,
                      size: 10,
                      color: _hasSales ? const Color(0xFF059669) : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 2),
                    Text(
                      _hoveredIndex != null
                          ? displayLabel
                          : (_hasSales ? 'Live Growth' : 'No Sales Yet'),
                      style: TextStyle(
                        color: _hasSales ? const Color(0xFF059669) : const Color(0xFF64748B),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Interactive Curved Chart View
          SizedBox(
            height: 120,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (ctx, constraints) {
                return GestureDetector(
                  onPanUpdate: (details) {
                    final dx = details.localPosition.dx;
                    final stepX = constraints.maxWidth / (_currentChartPoints.length - 1);
                    final index = (dx / stepX).round().clamp(0, _currentChartPoints.length - 1);
                    setState(() => _hoveredIndex = index);
                  },
                  onTapDown: (details) {
                    final dx = details.localPosition.dx;
                    final stepX = constraints.maxWidth / (_currentChartPoints.length - 1);
                    final index = (dx / stepX).round().clamp(0, _currentChartPoints.length - 1);
                    setState(() => _hoveredIndex = index);
                  },
                  onTapUp: (_) {
                    Future.delayed(const Duration(seconds: 2), () {
                      if (mounted) setState(() => _hoveredIndex = null);
                    });
                  },
                  child: CustomPaint(
                    size: Size(constraints.maxWidth, 120),
                    painter: _GrowwChartPainter(
                      points: _currentChartPoints,
                      lineColor: _hasSales ? const Color(0xFF059669) : const Color(0xFF94A3B8),
                      selectedIndex: _hoveredIndex,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),

          // X-Axis Time Labels
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: _xAxisLabels.asMap().entries.map((entry) {
              final isHovered = _hoveredIndex == entry.key;
              return Text(
                entry.value,
                style: TextStyle(
                  color: isHovered ? const Color(0xFF059669) : const Color(0xFF94A3B8),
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

  _GrowwChartPainter({
    required this.points,
    required this.lineColor,
    this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final isZero = points.every((p) => p == 0.0);

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = isZero ? 1.8 : 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          lineColor.withValues(alpha: isZero ? 0.05 : 0.25),
          lineColor.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    // Handle 0 sales flat baseline
    if (isZero) {
      final y = size.height - 10;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), linePaint);
      final fillRect = Rect.fromLTRB(0, y, size.width, size.height);
      canvas.drawRect(fillRect, fillPaint);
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

    // Interactive Highlight Indicator & Crosshair
    if (selectedIndex != null && selectedIndex! < offsets.length) {
      final target = offsets[selectedIndex!];

      // Vertical dashed line
      final dashPaint = Paint()
        ..color = const Color(0xFF059669).withValues(alpha: 0.5)
        ..strokeWidth = 1.0
        ..style = PaintingStyle.stroke;

      double startY = 0;
      while (startY < size.height) {
        canvas.drawLine(
          Offset(target.dx, startY),
          Offset(target.dx, startY + 4),
          dashPaint,
        );
        startY += 8;
      }

      // Outer halo circle
      final haloPaint = Paint()
        ..color = const Color(0xFF059669).withValues(alpha: 0.2)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(target, 8, haloPaint);

      // Inner white dot with border
      final dotBorderPaint = Paint()
        ..color = const Color(0xFF059669)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(target, 4, dotBorderPaint);

      final dotInnerPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(target, 2, dotInnerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GrowwChartPainter oldDelegate) {
    return oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.points != points ||
        oldDelegate.lineColor != lineColor;
  }
}
