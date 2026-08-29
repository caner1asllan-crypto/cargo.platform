import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';
import '../constants/app_motion.dart';

/// Branded progress indicator for short, determinate or indeterminate waits.
class AppLoadingIndicator extends StatelessWidget {
  const AppLoadingIndicator({
    super.key,
    this.label,
    this.size = 24,
    this.strokeWidth = 2.5,
    this.color = AppColors.accent,
  });

  final String? label;
  final double size;
  final double strokeWidth;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final indicator = SizedBox.square(
      dimension: size,
      child: CircularProgressIndicator(color: color, strokeWidth: strokeWidth),
    );

    return Semantics(
      container: true,
      liveRegion: true,
      label: label ?? 'Yükleniyor',
      child: ExcludeSemantics(
        child: label == null
            ? indicator
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  indicator,
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    child: Text(
                      label!,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Animated neutral placeholder. Motion automatically stops when the platform
/// accessibility setting requests reduced animations.
class AppSkeleton extends StatefulWidget {
  const AppSkeleton({
    required this.height,
    super.key,
    this.width = double.infinity,
    this.borderRadius = AppRadius.card,
  });

  const AppSkeleton.circle({required double diameter, super.key})
    : width = diameter,
      height = diameter,
      borderRadius = const BorderRadius.all(Radius.circular(AppRadius.pill));

  final double width;
  final double height;
  final BorderRadius borderRadius;

  @override
  State<AppSkeleton> createState() => _AppSkeletonState();
}

class _AppSkeletonState extends State<AppSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.skeleton,
  );

  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_reduceMotion == reduceMotion && _controller.isAnimating) return;
    _reduceMotion = reduceMotion;
    if (_reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: ClipRRect(
          borderRadius: widget.borderRadius,
          child: _reduceMotion
              ? const ColoredBox(color: AppColors.surfaceMuted)
              : AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    final position = (_controller.value * 3) - 1.5;
                    return DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(position - 1, 0),
                          end: Alignment(position + 1, 0),
                          colors: const [
                            AppColors.surfaceMuted,
                            AppColors.surface,
                            AppColors.surfaceMuted,
                          ],
                          stops: const [0.2, 0.5, 0.8],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}

/// Ready-made list skeleton for vehicle and reservation loading states.
class AppSkeletonList extends StatelessWidget {
  const AppSkeletonList({
    super.key,
    this.itemCount = 3,
    this.itemHeight = 112,
    this.padding = AppSpacing.screen,
  });

  final int itemCount;
  final double itemHeight;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: padding,
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (_, _) => AppSkeleton(height: itemHeight),
    );
  }
}

/// Blocks interaction while preserving the current screen beneath a soft scrim.
class AppLoadingOverlay extends StatelessWidget {
  const AppLoadingOverlay({
    required this.child,
    required this.isLoading,
    super.key,
    this.label,
  });

  final Widget child;
  final bool isLoading;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading) ...[
          const Positioned.fill(
            child: ModalBarrier(dismissible: false, color: Color(0x520B1F2A)),
          ),
          Positioned.fill(
            child: Center(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppRadius.cardLarge,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.shadow,
                      blurRadius: 24,
                      offset: Offset(0, 10),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: AppLoadingIndicator(label: label),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
