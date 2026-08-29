import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';

enum AppStatusTone { success, warning, error, info, neutral, brand }

/// Compact semantic status indicator. Colour is never the only state cue;
/// callers provide a visible [label] and can add an [icon].
class AppStatusPill extends StatelessWidget {
  const AppStatusPill({
    required this.label,
    super.key,
    this.tone = AppStatusTone.neutral,
    this.icon,
    this.compact = false,
  });

  final String label;
  final AppStatusTone tone;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = _colorsFor(tone);
    final textStyle =
        (compact
                ? Theme.of(context).textTheme.labelSmall
                : Theme.of(context).textTheme.labelMedium)
            ?.copyWith(color: colors.foreground, fontWeight: FontWeight.w700);

    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: colors.background,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: colors.border),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? AppSpacing.xs : AppSpacing.sm,
              vertical: compact ? AppSpacing.xxs : 6,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon case final statusIcon?) ...[
                  Icon(
                    statusIcon,
                    size: compact ? 13 : 15,
                    color: colors.foreground,
                  ),
                  const SizedBox(width: AppSpacing.xxs),
                ],
                Flexible(
                  child: Text(
                    label,
                    style: textStyle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  _StatusColors _colorsFor(AppStatusTone value) => switch (value) {
    AppStatusTone.success => const _StatusColors(
      AppColors.accentLight,
      Color(0xFF08714E),
      Color(0xFFB9ECD9),
    ),
    AppStatusTone.warning => const _StatusColors(
      AppColors.warningLight,
      Color(0xFF82550B),
      Color(0xFFF0D59F),
    ),
    AppStatusTone.error => const _StatusColors(
      AppColors.errorLight,
      Color(0xFFA02D2D),
      Color(0xFFF2C5C5),
    ),
    AppStatusTone.info => const _StatusColors(
      AppColors.infoLight,
      Color(0xFF245F79),
      Color(0xFFC5E4F1),
    ),
    AppStatusTone.neutral => const _StatusColors(
      AppColors.surfaceMuted,
      AppColors.textSecondary,
      AppColors.border,
    ),
    AppStatusTone.brand => const _StatusColors(
      Color(0xFF173946),
      AppColors.surface,
      Color(0xFF285363),
    ),
  };
}

class _StatusColors {
  const _StatusColors(this.background, this.foreground, this.border);

  final Color background;
  final Color foreground;
  final Color border;
}
