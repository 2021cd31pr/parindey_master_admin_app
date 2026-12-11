import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'glass_container.dart';

class GraphBarItem {
  final String label;
  final double value;
  final String displayValue;
  final Color color;
  final String? sublabel;

  const GraphBarItem({
    required this.label,
    required this.value,
    required this.displayValue,
    required this.color,
    this.sublabel,
  });
}

class AnimatedBarKpiGraph extends StatefulWidget {
  final String title;
  final String? subtitle;
  final List<GraphBarItem> items;
  final int animationSeed;
  final double chartHeight;
  final String? badgeText;

  const AnimatedBarKpiGraph({
    super.key,
    required this.title,
    this.subtitle,
    required this.items,
    this.animationSeed = 0,
    this.chartHeight = 175,
    this.badgeText,
  });

  @override
  State<AnimatedBarKpiGraph> createState() => _AnimatedBarKpiGraphState();
}

class _AnimatedBarKpiGraphState extends State<AnimatedBarKpiGraph> {
  int? _activeIndex;

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final activeItem =
        (_activeIndex != null && _activeIndex! < items.length)
            ? items[_activeIndex!]
            : null;

    return GlassContainer(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (widget.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle!,
                        style: const TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (activeItem != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: activeItem.color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: activeItem.color.withValues(alpha: 0.45)),
                  ),
                  child: Text(
                    '${activeItem.label}: ${activeItem.displayValue}',
                    style: TextStyle(
                      color: activeItem.color,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              else if (widget.badgeText != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceElevated,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Text(
                    widget.badgeText!,
                    style: const TextStyle(
                      color: AppTheme.secondaryAccent,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (items.isEmpty)
            SizedBox(
              height: widget.chartHeight,
              child: const Center(
                child: Text(
                  'No graph data yet',
                  style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                ),
              ),
            )
          else
            TweenAnimationBuilder<double>(
              key: ValueKey('bar_${widget.title}_${widget.animationSeed}_${items.map((e) => e.value).join("_")}'),
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 850),
              curve: Curves.easeOutCubic,
              builder: (context, t, _) {
                final maxRaw = items
                    .map((e) => e.value.abs())
                    .fold<double>(0.0, (a, b) => math.max(a, b));
                final safeMax = maxRaw <= 0 ? 1.0 : maxRaw;

                return Column(
                  children: [
                    SizedBox(
                      height: widget.chartHeight,
                      child: LayoutBuilder(
                        builder: (ctx, constraints) {
                          return MouseRegion(
                            onHover: (ev) => _updateIndex(ev.localPosition.dx, constraints.maxWidth, items.length),
                            onExit: (_) => setState(() => _activeIndex = null),
                            child: GestureDetector(
                              onTapDown: (d) => _updateIndex(d.localPosition.dx, constraints.maxWidth, items.length),
                              child: CustomPaint(
                                size: Size(constraints.maxWidth, widget.chartHeight),
                                painter: _AnimatedBarPainter(
                                  items: items,
                                  progress: t,
                                  maxValue: safeMax,
                                  activeIndex: _activeIndex,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: items.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final item = entry.value;
                        final isSelected = _activeIndex == idx;
                        return Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _activeIndex = isSelected ? null : idx),
                            borderRadius: BorderRadius.circular(8),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
                              child: Column(
                                children: [
                                  Text(
                                    item.displayValue,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isSelected ? item.color : AppTheme.textPrimary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.label,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isSelected ? item.color : AppTheme.textSecondary,
                                      fontSize: 10,
                                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                                    ),
                                  ),
                                  if (item.sublabel != null)
                                    Text(
                                      item.sublabel!,
                                      textAlign: TextAlign.center,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppTheme.textSecondary.withValues(alpha: 0.75),
                                        fontSize: 9,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  void _updateIndex(double dx, double width, int count) {
    if (count <= 0 || width <= 0) return;
    final idx = (dx / (width / count)).floor().clamp(0, count - 1);
    if (_activeIndex != idx) {
      setState(() => _activeIndex = idx);
    }
  }
}

class _AnimatedBarPainter extends CustomPainter {
  final List<GraphBarItem> items;
  final double progress;
  final double maxValue;
  final int? activeIndex;

  _AnimatedBarPainter({
    required this.items,
    required this.progress,
    required this.maxValue,
    this.activeIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Horizontal dashed gridlines
    final gridPaint = Paint()
      ..color = AppTheme.borderLight.withValues(alpha: 0.8)
      ..strokeWidth = 1;
    const gridSteps = 4;
    for (int i = 0; i <= gridSteps; i++) {
      final y = (size.height - 14) * (i / gridSteps) + 6;
      double startX = 0;
      while (startX < size.width) {
        canvas.drawLine(
          Offset(startX, y),
          Offset(math.min(startX + 5, size.width), y),
          gridPaint,
        );
        startX += 10;
      }
    }

    if (items.isEmpty) return;

    final slotWidth = size.width / items.length;
    final barWidth = math.min(44.0, slotWidth * 0.52);
    final usableHeight = size.height - 20;

    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      final ratio = (item.value.abs() / maxValue).clamp(0.0, 1.0);
      final animatedHeight = math.max(item.value == 0 ? 4.0 : 10.0, usableHeight * ratio * progress);
      final left = (i * slotWidth) + (slotWidth - barWidth) / 2;
      final top = (size.height - 8) - animatedHeight;
      final bottom = size.height - 8;
      final isActive = activeIndex == i;

      // Subtle background track
      final trackRect = RRect.fromRectAndRadius(
        Rect.fromLTRB(left, 6, left + barWidth, bottom),
        const Radius.circular(8),
      );
      canvas.drawRRect(
        trackRect,
        Paint()..color = AppTheme.surfaceElevated.withValues(alpha: 0.45),
      );

      if (isActive) {
        final glowPaint = Paint()
          ..color = item.color.withValues(alpha: 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(left - 3, top - 3, left + barWidth + 3, bottom),
            const Radius.circular(10),
          ),
          glowPaint,
        );
      }

      final barRect = RRect.fromRectAndCorners(
        Rect.fromLTRB(left, top, left + barWidth, bottom),
        topLeft: const Radius.circular(8),
        topRight: const Radius.circular(8),
        bottomLeft: const Radius.circular(3),
        bottomRight: const Radius.circular(3),
      );

      final barPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            item.color,
            item.color.withValues(alpha: 0.35),
          ],
        ).createShader(barRect.outerRect);
      canvas.drawRRect(barRect, barPaint);

      // Crisp top cap highlight
      canvas.drawLine(
        Offset(left + 4, top + 1.5),
        Offset(left + barWidth - 4, top + 1.5),
        Paint()
          ..color = Colors.white.withValues(alpha: isActive ? 0.85 : 0.45)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedBarPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeIndex != activeIndex ||
        oldDelegate.maxValue != maxValue ||
        oldDelegate.items != items;
  }
}

class DonutSegment {
  final String label;
  final double value;
  final String displayValue;
  final Color color;

  const DonutSegment({
    required this.label,
    required this.value,
    required this.displayValue,
    required this.color,
  });
}

class AnimatedDonutKpiGraph extends StatefulWidget {
  final String title;
  final String? subtitle;
  final List<DonutSegment> segments;
  final String centerTitle;
  final String centerValue;
  final int animationSeed;

  const AnimatedDonutKpiGraph({
    super.key,
    required this.title,
    this.subtitle,
    required this.segments,
    required this.centerTitle,
    required this.centerValue,
    this.animationSeed = 0,
  });

  @override
  State<AnimatedDonutKpiGraph> createState() => _AnimatedDonutKpiGraphState();
}

class _AnimatedDonutKpiGraphState extends State<AnimatedDonutKpiGraph> {
  int? _selectedIndex;

  @override
  Widget build(BuildContext context) {
    final total = widget.segments.fold<double>(0.0, (sum, s) => sum + s.value.abs());
    final selected = (_selectedIndex != null && _selectedIndex! < widget.segments.length)
        ? widget.segments[_selectedIndex!]
        : null;

    return GlassContainer(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (widget.subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              widget.subtitle!,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
            ),
          ],
          const SizedBox(height: 14),
          TweenAnimationBuilder<double>(
            key: ValueKey('donut_${widget.title}_${widget.animationSeed}_${widget.segments.map((e) => e.value).join("_")}'),
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) {
              final donutWidget = SizedBox(
                width: 148,
                height: 148,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CustomPaint(
                      size: const Size(148, 148),
                      painter: _DonutPainter(
                        segments: widget.segments,
                        progress: progress,
                        selectedIndex: _selectedIndex,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            selected != null ? selected.displayValue : widget.centerValue,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: selected != null ? selected.color : AppTheme.textPrimary,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            selected != null ? selected.label : widget.centerTitle,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );

              final legendWidget = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: widget.segments.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final seg = entry.value;
                  final pct = total > 0 ? ((seg.value.abs() / total) * 100) : 0.0;
                  final isSelected = _selectedIndex == idx;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 7),
                    child: MouseRegion(
                      onEnter: (_) => setState(() => _selectedIndex = idx),
                      onExit: (_) => setState(() => _selectedIndex = null),
                      child: InkWell(
                        onTap: () => setState(() => _selectedIndex = isSelected ? null : idx),
                        borderRadius: BorderRadius.circular(10),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? seg.color.withValues(alpha: 0.16)
                                : AppTheme.surfaceElevated.withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected ? seg.color.withValues(alpha: 0.55) : AppTheme.borderLight,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: seg.color,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(color: seg.color.withValues(alpha: 0.5), blurRadius: 5),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  seg.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.textSecondary,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                seg.displayValue,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '(${pct.toStringAsFixed(0)}%)',
                                style: TextStyle(
                                  color: seg.color,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );

              return LayoutBuilder(
                builder: (ctx, c) {
                  if (c.maxWidth >= 340) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        donutWidget,
                        const SizedBox(width: 16),
                        Expanded(child: legendWidget),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      donutWidget,
                      const SizedBox(height: 14),
                      legendWidget,
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutSegment> segments;
  final double progress;
  final int? selectedIndex;

  _DonutPainter({
    required this.segments,
    required this.progress,
    this.selectedIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 14;
    final trackPaint = Paint()
      ..color = AppTheme.surfaceElevated
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16;
    canvas.drawCircle(center, radius, trackPaint);

    final total = segments.fold<double>(0.0, (sum, s) => sum + s.value.abs());
    if (total <= 0) return;

    double startAngle = -math.pi / 2;
    final nonZeroCount = segments.where((s) => s.value.abs() > 0).length;
    final gap = nonZeroCount > 1 ? 0.045 : 0.0;

    for (int i = 0; i < segments.length; i++) {
      final val = segments[i].value.abs();
      if (val <= 0) continue;

      final rawSweep = (val / total) * math.pi * 2 * progress;
      final sweep = math.max(0.02, rawSweep - gap);
      final isSelected = selectedIndex == i;

      if (isSelected) {
        final glow = Paint()
          ..color = segments[i].color.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 22
          ..strokeCap = StrokeCap.round
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          startAngle,
          sweep,
          false,
          glow,
        );
      }

      final paint = Paint()
        ..color = segments[i].color
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSelected ? 19 : 16
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        false,
        paint,
      );

      startAngle += rawSweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.segments != segments;
  }
}

class ProgressMetricItem {
  final String label;
  final double value;
  final double maxValue;
  final String displayValue;
  final Color color;
  final String? badge;

  const ProgressMetricItem({
    required this.label,
    required this.value,
    required this.maxValue,
    required this.displayValue,
    required this.color,
    this.badge,
  });
}

class AnimatedProgressGraph extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<ProgressMetricItem> items;
  final int animationSeed;

  const AnimatedProgressGraph({
    super.key,
    required this.title,
    this.subtitle,
    required this.items,
    this.animationSeed = 0,
  });

  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle!,
              style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11),
            ),
          ],
          const SizedBox(height: 14),
          TweenAnimationBuilder<double>(
            key: ValueKey('prog_${title}_${animationSeed}_${items.map((e) => e.value).join("_")}'),
            tween: Tween<double>(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 850),
            curve: Curves.easeOutCubic,
            builder: (context, progress, _) {
              return Column(
                children: items.map((item) {
                  final safeMax = item.maxValue <= 0 ? 1.0 : item.maxValue;
                  final ratio = (item.value / safeMax).clamp(0.0, 1.0) * progress;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                item.label,
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            if (item.badge != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: item.color.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  item.badge!,
                                  style: TextStyle(
                                    color: item.color,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Text(
                              item.displayValue,
                              style: TextStyle(
                                color: item.color,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: SizedBox(
                            height: 9,
                            child: Stack(
                              children: [
                                Container(color: AppTheme.surfaceElevated),
                                FractionallySizedBox(
                                  widthFactor: ratio == 0 ? 0.02 : ratio,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(6),
                                      gradient: LinearGradient(
                                        colors: [
                                          item.color.withValues(alpha: 0.6),
                                          item.color,
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}