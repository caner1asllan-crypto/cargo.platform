import 'package:cargo_mobile/core/constants/constants.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/features/booking/booking_formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'rental_flow_state.dart';

class RentalCompletedScreen extends ConsumerWidget {
  const RentalCompletedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rental = ref.watch(completedRentalSnapshotProvider);
    final vehicle = rental == null
        ? const AsyncValue<Vehicle?>.data(null)
        : ref.watch(vehicleByIdProvider(rental.vehicleId));

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: SafeArea(
          child: vehicle.when(
            loading: () => const Center(
              child: AppLoadingIndicator(label: 'Kiralama özeti hazırlanıyor'),
            ),
            error: (_, _) => _CompletedContent(rental: rental, vehicle: null),
            data: (value) => _CompletedContent(rental: rental, vehicle: value),
          ),
        ),
      ),
    );
  }
}

class _CompletedContent extends StatefulWidget {
  const _CompletedContent({required this.rental, required this.vehicle});

  final Rental? rental;
  final Vehicle? vehicle;

  @override
  State<_CompletedContent> createState() => _CompletedContentState();
}

class _CompletedContentState extends State<_CompletedContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  )..forward();
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vehicleName = widget.vehicle?.displayName ?? 'Renault Clio';
    final plate = widget.vehicle?.plate ?? '65 CG 001';
    final price = widget.rental?.usagePrice ?? 599;
    return FadeTransition(
      opacity: _fade,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xxl,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 56),
            child: IntrinsicHeight(
              child: Column(
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: .55, end: 1),
                    duration: AppMotion.emphasized,
                    curve: Curves.easeOutBack,
                    builder: (context, value, child) =>
                        Transform.scale(scale: value, child: child),
                    child: Container(
                      width: 104,
                      height: 104,
                      decoration: const BoxDecoration(
                        color: AppColors.accentLight,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: AppColors.accent,
                        size: 56,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'Kiralama Tamamlandı',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Araç güvenle kilitlendi. Yolculuğunuz için teşekkürler.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  AppCard(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: const BoxDecoration(
                                color: AppColors.surfaceMuted,
                                borderRadius: AppRadius.card,
                              ),
                              child: const Icon(Icons.directions_car_rounded),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    vehicleName,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    plate,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: AppColors.textSecondary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const AppStatusPill(
                              label: 'Tamamlandı',
                              tone: AppStatusTone.success,
                              compact: true,
                            ),
                          ],
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            vertical: AppSpacing.md,
                          ),
                          child: Divider(),
                        ),
                        _CompletedRow(
                          icon: Icons.schedule_rounded,
                          label: 'Kiralama süresi',
                          value: '3 saat',
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _CompletedRow(
                          icon: Icons.payments_outlined,
                          label: 'Kullanım ücreti',
                          value: formatTry(price),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const _CompletedRow(
                          icon: Icons.lock_outline_rounded,
                          label: 'Araç durumu',
                          value: 'Kilitli',
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  const SizedBox(height: AppSpacing.xxl),
                  AppButton.secondary(
                    label: 'Kiralama Özeti',
                    leadingIcon: Icons.receipt_long_outlined,
                    onPressed: () => _showReceipt(
                      context,
                      vehicleName: vehicleName,
                      plate: plate,
                      price: price,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppButton.primary(
                    key: const ValueKey('completed-back-to-map-button'),
                    label: 'Haritaya Dön',
                    leadingIcon: Icons.map_outlined,
                    onPressed: () => context.go('/map'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showReceipt(
    BuildContext context, {
    required String vehicleName,
    required String plate,
    required int price,
  }) {
    return showAppBottomSheet<void>(
      context: context,
      builder: (sheetContext) => AppBottomSheet(
        title: 'Kiralama Özeti',
        showCloseButton: true,
        footer: AppButton.primary(
          label: 'Kapat',
          onPressed: () => Navigator.of(sheetContext).pop(),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ReceiptRow(label: 'Araç', value: vehicleName),
              _ReceiptRow(label: 'Plaka', value: plate),
              const _ReceiptRow(label: 'Süre', value: '3 saat'),
              _ReceiptRow(label: 'Kullanım', value: formatTry(price)),
              const _ReceiptRow(
                label: 'Teslim fotoğrafları',
                value: '2 eklendi',
              ),
              const Divider(height: AppSpacing.xxl),
              _ReceiptRow(
                label: 'Toplam',
                value: formatTry(price),
                emphasized: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompletedRow extends StatelessWidget {
  const _CompletedRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.textSecondary),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
      ],
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = emphasized
        ? Theme.of(context).textTheme.titleMedium
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: style?.copyWith(
                color: emphasized ? null : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(value, textAlign: TextAlign.right, style: style),
          ),
        ],
      ),
    );
  }
}
