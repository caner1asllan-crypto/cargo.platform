import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';

enum AppButtonVariant { primary, secondary, ghost, danger }

/// Accessible CarGo action button with consistent loading and haptic behaviour.
class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.isFullWidth = true,
    this.leadingIcon,
    this.trailingIcon,
    this.semanticLabel,
    this.hapticFeedback = true,
  });

  const AppButton.primary({
    required this.label,
    required this.onPressed,
    super.key,
    this.isLoading = false,
    this.isFullWidth = true,
    this.leadingIcon,
    this.trailingIcon,
    this.semanticLabel,
    this.hapticFeedback = true,
  }) : variant = AppButtonVariant.primary;

  const AppButton.secondary({
    required this.label,
    required this.onPressed,
    super.key,
    this.isLoading = false,
    this.isFullWidth = true,
    this.leadingIcon,
    this.trailingIcon,
    this.semanticLabel,
    this.hapticFeedback = true,
  }) : variant = AppButtonVariant.secondary;

  const AppButton.ghost({
    required this.label,
    required this.onPressed,
    super.key,
    this.isLoading = false,
    this.isFullWidth = false,
    this.leadingIcon,
    this.trailingIcon,
    this.semanticLabel,
    this.hapticFeedback = true,
  }) : variant = AppButtonVariant.ghost;

  const AppButton.danger({
    required this.label,
    required this.onPressed,
    super.key,
    this.isLoading = false,
    this.isFullWidth = true,
    this.leadingIcon,
    this.trailingIcon,
    this.semanticLabel,
    this.hapticFeedback = true,
  }) : variant = AppButtonVariant.danger;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final bool isFullWidth;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final String? semanticLabel;
  final bool hapticFeedback;

  bool get _isEnabled => onPressed != null && !isLoading;

  @override
  Widget build(BuildContext context) {
    final callback = _isEnabled ? _handlePressed : null;
    final child = AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: isLoading
          ? _ButtonLoadingIndicator(
              key: const ValueKey('loading'),
              variant: variant,
            )
          : _ButtonLabel(
              key: const ValueKey('label'),
              label: label,
              leadingIcon: leadingIcon,
              trailingIcon: trailingIcon,
            ),
    );

    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(
        onPressed: callback,
        child: child,
      ),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: callback,
        child: child,
      ),
      AppButtonVariant.ghost => TextButton(onPressed: callback, child: child),
      AppButtonVariant.danger => FilledButton(
        onPressed: callback,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.error,
          foregroundColor: AppColors.surface,
          disabledBackgroundColor: AppColors.surfaceMuted,
          disabledForegroundColor: AppColors.disabled,
        ),
        child: child,
      ),
    };

    return Semantics(
      button: true,
      enabled: _isEnabled,
      label: semanticLabel ?? label,
      value: isLoading ? 'Yükleniyor' : null,
      child: SizedBox(
        width: isFullWidth ? double.infinity : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSizes.minTouchTarget,
            minHeight: AppSizes.minTouchTarget,
          ),
          child: ExcludeSemantics(child: button),
        ),
      ),
    );
  }

  void _handlePressed() {
    if (hapticFeedback) HapticFeedback.selectionClick();
    onPressed?.call();
  }
}

class _ButtonLabel extends StatelessWidget {
  const _ButtonLabel({
    required this.label,
    required this.leadingIcon,
    required this.trailingIcon,
    super.key,
  });

  final String label;
  final IconData? leadingIcon;
  final IconData? trailingIcon;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xxs,
      children: [
        if (leadingIcon case final icon?) Icon(icon, size: 19),
        Text(label, textAlign: TextAlign.center),
        if (trailingIcon case final icon?) Icon(icon, size: 19),
      ],
    );
  }
}

class _ButtonLoadingIndicator extends StatelessWidget {
  const _ButtonLoadingIndicator({required this.variant, super.key});

  final AppButtonVariant variant;

  @override
  Widget build(BuildContext context) {
    final color = switch (variant) {
      AppButtonVariant.primary => AppColors.onAccent,
      AppButtonVariant.secondary || AppButtonVariant.ghost => AppColors.primary,
      AppButtonVariant.danger => AppColors.surface,
    };

    return SizedBox.square(
      dimension: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2,
        color: color,
        semanticsLabel: 'Yükleniyor',
      ),
    );
  }
}
