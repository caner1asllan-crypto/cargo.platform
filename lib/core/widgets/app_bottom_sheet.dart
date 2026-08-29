import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';

/// Presents a modal sheet with safe-area, keyboard and tablet-width handling.
Future<T?> showAppBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool useRootNavigator = false,
  bool isDismissible = true,
  bool enableDrag = true,
  RouteSettings? routeSettings,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useRootNavigator: useRootNavigator,
    isDismissible: isDismissible,
    enableDrag: enableDrag,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: AppColors.scrim,
    routeSettings: routeSettings,
    builder: (sheetContext) => Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: builder(sheetContext),
      ),
    ),
  );
}

/// Standard content shell for [showAppBottomSheet].
///
/// For long content, pass a `ListView` or `SingleChildScrollView` as [child].
class AppBottomSheet extends StatelessWidget {
  const AppBottomSheet({
    required this.child,
    super.key,
    this.title,
    this.subtitle,
    this.footer,
    this.leading,
    this.trailing,
    this.showCloseButton = false,
    this.showHandle = true,
    this.contentPadding = const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.sm,
      AppSpacing.lg,
      AppSpacing.lg,
    ),
    this.maxHeightFactor = 0.92,
  }) : assert(maxHeightFactor > 0 && maxHeightFactor <= 1);

  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? footer;
  final Widget? leading;
  final Widget? trailing;
  final bool showCloseButton;
  final bool showHandle;
  final EdgeInsetsGeometry contentPadding;
  final double maxHeightFactor;

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final maxHeight = mediaQuery.size.height * maxHeightFactor;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: Material(
          color: AppColors.surface,
          surfaceTintColor: Colors.transparent,
          clipBehavior: Clip.antiAlias,
          shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheet),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showHandle) const _BottomSheetHandle(),
                if (title != null ||
                    subtitle != null ||
                    leading != null ||
                    trailing != null ||
                    showCloseButton)
                  _BottomSheetHeader(
                    title: title,
                    subtitle: subtitle,
                    leading: leading,
                    trailing: trailing,
                    showCloseButton: showCloseButton,
                  ),
                Flexible(
                  fit: FlexFit.loose,
                  child: Padding(padding: contentPadding, child: child),
                ),
                if (footer case final footerWidget?) ...[
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.md,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: footerWidget,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomSheetHandle extends StatelessWidget {
  const _BottomSheetHandle();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.xs),
      child: ExcludeSemantics(
        child: Container(
          width: AppSizes.bottomSheetHandleWidth,
          height: AppSizes.bottomSheetHandleHeight,
          decoration: BoxDecoration(
            color: AppColors.border,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
        ),
      ),
    );
  }
}

class _BottomSheetHeader extends StatelessWidget {
  const _BottomSheetHeader({
    required this.title,
    required this.subtitle,
    required this.leading,
    required this.trailing,
    required this.showCloseButton,
  });

  final String? title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final bool showCloseButton;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (leading case final leadingWidget?) ...[
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs),
              child: leadingWidget,
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title case final titleText?)
                  Text(titleText, style: theme.textTheme.titleLarge),
                if (subtitle case final subtitleText?) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    subtitleText,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
          if (showCloseButton)
            IconButton(
              tooltip: 'Kapat',
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.close_rounded),
            ),
        ],
      ),
    );
  }
}
