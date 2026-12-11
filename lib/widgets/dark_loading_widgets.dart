import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'glass_container.dart';

class DarkPulseLoader extends StatefulWidget {
  final String message;
  final String? subMessage;

  const DarkPulseLoader({
    super.key,
    this.message = 'Loading real-time data...',
    this.subMessage,
  });

  @override
  State<DarkPulseLoader> createState() => _DarkPulseLoaderState();
}

class _DarkPulseLoaderState extends State<DarkPulseLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                final glow = 0.2 + (_controller.value * 0.45);
                final scale = 0.94 + (_controller.value * 0.08);
                return Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppTheme.surfaceElevated,
                      border: Border.all(
                        color: AppTheme.primaryAccent.withValues(alpha: 0.5),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryAccent.withValues(alpha: glow),
                          blurRadius: 24,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: CircularProgressIndicator(
                        strokeWidth: 2.8,
                        color: AppTheme.secondaryAccent,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            Text(
              widget.message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (widget.subMessage != null) ...[
              const SizedBox(height: 4),
              Text(
                widget.subMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
            const SizedBox(height: 22),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: const DarkShimmerDashboardPlaceholder(),
            ),
          ],
        ),
      ),
    );
  }
}

class DarkShimmerBox extends StatefulWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const DarkShimmerBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 12,
  });

  @override
  State<DarkShimmerBox> createState() => _DarkShimmerBoxState();
}

class _DarkShimmerBoxState extends State<DarkShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final shift = (_ctrl.value * 2) - 1.0;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            border: Border.all(color: AppTheme.borderLight),
            gradient: LinearGradient(
              begin: Alignment(shift - 1, -0.3),
              end: Alignment(shift + 1, 0.3),
              colors: const [
                AppTheme.surfaceColor,
                AppTheme.surfaceElevated,
                AppTheme.surfaceColor,
              ],
            ),
          ),
        );
      },
    );
  }
}

class DarkShimmerDashboardPlaceholder extends StatelessWidget {
  const DarkShimmerDashboardPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: const [
            Expanded(child: DarkShimmerBox(height: 110, borderRadius: 16)),
            SizedBox(width: 12),
            Expanded(child: DarkShimmerBox(height: 110, borderRadius: 16)),
          ],
        ),
        const SizedBox(height: 12),
        const DarkShimmerBox(height: 68, borderRadius: 14),
      ],
    );
  }
}

class TopSyncProgressBar extends StatelessWidget {
  final bool active;
  final String? label;

  const TopSyncProgressBar({
    super.key,
    required this.active,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: active
          ? Column(
              key: const ValueKey('sync_active'),
              mainAxisSize: MainAxisSize.min,
              children: [
                const LinearProgressIndicator(
                  minHeight: 3,
                  backgroundColor: AppTheme.surfaceMuted,
                  color: AppTheme.secondaryAccent,
                ),
                if (label != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
                    color: AppTheme.primaryAccent.withValues(alpha: 0.14),
                    child: Row(
                      children: [
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.secondaryAccent,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          label!,
                          style: const TextStyle(
                            color: AppTheme.secondaryAccent,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            )
          : const SizedBox.shrink(key: ValueKey('sync_idle')),
    );
  }
}

class MutationLoadingOverlay extends StatelessWidget {
  final bool isLoading;
  final String message;
  final Widget child;

  const MutationLoadingOverlay({
    super.key,
    required this.isLoading,
    this.message = 'Updating & refreshing...',
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          Positioned.fill(
            child: Container(
              color: Colors.black.withValues(alpha: 0.55),
              child: Center(
                child: GlassContainer(
                  borderRadius: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
                  borderColor: AppTheme.primaryAccent.withValues(alpha: 0.5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppTheme.secondaryAccent,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Text(
                        message,
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}