import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';
import '../constants/app_motion.dart';

/// Premium surface used for grouped content throughout the application.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    super.key,
    this.padding = AppSpacing.card,
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.isSelected = false,
    this.backgroundColor,
    this.borderRadius = AppRadius.card,
    this.showBorder = true,
    this.showShadow = true,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final bool isSelected;
  final Color? backgroundColor;
  final BorderRadius borderRadius;
  final bool showBorder;
  final bool showShadow;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final borderColor = isSelected
        ? AppColors.accent
        : showBorder
        ? AppColors.border
        : Colors.transparent;

    final content = AnimatedContainer(
      duration: AppMotion.quick,
      curve: AppMotion.standardCurve,
      margin: margin,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.surface,
        borderRadius: borderRadius,
        border: Border.all(color: borderColor, width: isSelected ? 1.5 : 1),
        boxShadow: showShadow
            ? const [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.selectionClick();
                  onTap?.call();
                },
          borderRadius: borderRadius,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );

    if (onTap == null && semanticLabel == null) return content;
    return Semantics(
      button: onTap != null,
      label: semanticLabel,
      selected: isSelected,
      child: content,
    );
  }
}
