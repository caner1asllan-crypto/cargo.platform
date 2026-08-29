import 'package:cargo_mobile/core/constants/app_colors.dart';
import 'package:cargo_mobile/core/constants/app_dimensions.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:flutter/material.dart';

/// Shared, functional detail surface for account, support and legal entries.
Future<void> showSupportDetailSheet({
  required BuildContext context,
  required String title,
  required String description,
  required IconData icon,
  List<String> details = const <String>[],
  String? actionLabel,
  VoidCallback? onAction,
}) {
  return showAppBottomSheet<void>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: title,
      subtitle: description,
      showCloseButton: true,
      footer: actionLabel == null
          ? null
          : AppButton.primary(
              label: actionLabel,
              onPressed: () {
                Navigator.of(sheetContext).pop();
                onAction?.call();
              },
            ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.accentLight,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: 58,
                  child: Icon(icon, color: AppColors.accentPressed, size: 27),
                ),
              ),
            ),
            if (details.isNotEmpty) ...<Widget>[
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                padding: EdgeInsets.zero,
                showShadow: false,
                child: Column(
                  children: <Widget>[
                    for (
                      var index = 0;
                      index < details.length;
                      index++
                    ) ...<Widget>[
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Padding(
                              padding: EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.check_circle_outline_rounded,
                                color: AppColors.accentPressed,
                                size: 19,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                details[index],
                                style: Theme.of(
                                  sheetContext,
                                ).textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (index < details.length - 1)
                        const Divider(height: 1, indent: 48),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
