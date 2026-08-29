import 'dart:async';

import 'package:cargo_mobile/app/demo_controller.dart';
import 'package:cargo_mobile/core/constants/constants.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/features/booking/booking_flow_state.dart';
import 'package:cargo_mobile/features/booking/booking_formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class _CheckoutQuote {
  const _CheckoutQuote({
    required this.breakdown,
    required this.rateLabel,
    this.startAt,
    this.endAt,
  });

  factory _CheckoutQuote.fromLegacy(PricingQuote quote) => _CheckoutQuote(
    breakdown: quote.breakdown,
    rateLabel: quote.pricingPackage.title,
  );

  factory _CheckoutQuote.fromRange(RentalRangeQuote quote) => _CheckoutQuote(
    breakdown: quote.breakdown,
    rateLabel: quote.appliedRateLabel,
    startAt: quote.request.startAt,
    endAt: quote.request.endAt,
  );

  final PriceBreakdown breakdown;
  final String rateLabel;
  final DateTime? startAt;
  final DateTime? endAt;
}

class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({
    required this.vehicleId,
    required this.packageId,
    this.bookingId,
    super.key,
  });

  final String vehicleId;
  final String packageId;
  final String? bookingId;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  String? _selectedMethodId;
  Booking? _booking;
  bool _processing = false;
  bool _showSuccess = false;
  String? _errorMessage;

  @override
  Widget build(BuildContext context) {
    final vehicle = ref.watch(vehicleByIdProvider(widget.vehicleId));
    final selection = ref.watch(
      pendingBookingSelectionProvider(widget.vehicleId),
    );
    final AsyncValue<_CheckoutQuote> quote = selection == null
        ? ref
              .watch(
                pricingQuoteProvider(
                  PricingQuoteRequest(
                    vehicleId: widget.vehicleId,
                    packageId: widget.packageId,
                  ),
                ),
              )
              .whenData(_CheckoutQuote.fromLegacy)
        : ref
              .watch(
                rentalRangeQuoteProvider(
                  RentalRangeQuoteProviderRequest(
                    vehicleId: widget.vehicleId,
                    startAt: selection.startAt,
                    endAt: selection.endAt,
                    reservationType: selection.reservationType,
                  ),
                ),
              )
              .whenData(_CheckoutQuote.fromRange);
    final methods = ref.watch(paymentMethodsProvider);

    return PopScope(
      canPop: !_processing && !_showSuccess,
      child: Scaffold(
        appBar: _showSuccess ? null : AppBar(title: const Text('Ödeme')),
        body: SafeArea(
          top: _showSuccess,
          child: AnimatedSwitcher(
            duration: AppMotion.emphasized,
            switchInCurve: AppMotion.standardCurve,
            child: _showSuccess
                ? const _PaymentSuccess(key: ValueKey('payment-success'))
                : _buildContent(vehicle, quote, methods),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    AsyncValue<Vehicle?> vehicleAsync,
    AsyncValue<_CheckoutQuote> quoteAsync,
    AsyncValue<List<PaymentMethod>> methodsAsync,
  ) {
    if (vehicleAsync.isLoading ||
        quoteAsync.isLoading ||
        methodsAsync.isLoading) {
      return const _PaymentSkeleton();
    }
    if (vehicleAsync.hasError || quoteAsync.hasError || methodsAsync.hasError) {
      return AppErrorState(
        title: 'Ödeme bilgileri yüklenemedi',
        message: 'Fiyat ve ödeme yöntemlerini yeniden yükleyin.',
        onRetry: () {
          ref.invalidate(vehicleByIdProvider(widget.vehicleId));
          _invalidateCheckoutQuote();
          ref.invalidate(paymentMethodsProvider);
        },
      );
    }

    final vehicle = vehicleAsync.value;
    final quote = quoteAsync.value;
    final methods = methodsAsync.value ?? const <PaymentMethod>[];
    if (vehicle == null || quote == null || methods.isEmpty) {
      return const AppErrorState(
        title: 'Ödeme başlatılamadı',
        message: 'Araç veya ödeme yöntemi bilgisi eksik.',
      );
    }

    final selectedMethod = _resolveMethod(methods);
    return AppLoadingOverlay(
      isLoading: _processing,
      label: 'Ödemeniz güvenle işleniyor',
      child: ListView(
        key: const ValueKey('payment-content'),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.xxxl,
        ),
        children: [
          _SecureHeader(vehicle: vehicle),
          if (_errorMessage != null) ...[
            const SizedBox(height: AppSpacing.md),
            _PaymentError(
              message: _errorMessage!,
              onDismiss: () => setState(() => _errorMessage = null),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text('Ödeme yöntemi', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          RadioGroup<String>(
            groupValue: selectedMethod.id,
            onChanged: (id) {
              if (id != null) setState(() => _selectedMethodId = id);
            },
            child: Column(
              children: [
                for (final method in methods)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: _PaymentMethodCard(
                      method: method,
                      selected: method.id == selectedMethod.id,
                      onTap: () =>
                          setState(() => _selectedMethodId = method.id),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Rezervasyon özeti',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          _PaymentSummary(vehicle: vehicle, quote: quote),
          const SizedBox(height: AppSpacing.xl),
          AppButton.primary(
            key: const ValueKey('pay-button'),
            label: '${formatTry(quote.breakdown.total)} Öde',
            leadingIcon: Icons.lock_outline_rounded,
            isLoading: _processing,
            onPressed: () => _processPayment(quote, selectedMethod),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.shield_outlined,
                size: 16,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xxs),
              Flexible(
                child: Text(
                  'Bu ekran demo ödemesidir; gerçek tahsilat yapılmaz.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  PaymentMethod _resolveMethod(List<PaymentMethod> methods) {
    for (final method in methods) {
      if (method.id == _selectedMethodId) return method;
    }
    return methods.firstWhere(
      (method) => method.isDefault,
      orElse: () => methods.first,
    );
  }

  void _invalidateCheckoutQuote() {
    final selection = ref.read(
      pendingBookingSelectionProvider(widget.vehicleId),
    );
    if (selection == null) {
      ref.invalidate(
        pricingQuoteProvider(
          PricingQuoteRequest(
            vehicleId: widget.vehicleId,
            packageId: widget.packageId,
          ),
        ),
      );
      return;
    }
    ref.invalidate(
      rentalRangeQuoteProvider(
        RentalRangeQuoteProviderRequest(
          vehicleId: widget.vehicleId,
          startAt: selection.startAt,
          endAt: selection.endAt,
          reservationType: selection.reservationType,
        ),
      ),
    );
  }

  Future<void> _processPayment(
    _CheckoutQuote quote,
    PaymentMethod method,
  ) async {
    if (_processing) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _processing = true;
      _errorMessage = null;
    });

    try {
      final bookingRepository = ref.read(bookingRepositoryProvider);
      _booking ??= await _resolveBooking(bookingRepository, quote);
      _refreshVehicleAvailability();

      final transaction = await ref
          .read(paymentRepositoryProvider)
          .processPayment(
            PaymentRequest(
              bookingId: _booking!.id,
              paymentMethodId: method.id,
              amount: quote.breakdown.total,
            ),
          );
      if (!transaction.isSuccessful) {
        throw PaymentFailedException(
          transaction.failureMessage ?? 'Ödeme tamamlanamadı.',
        );
      }

      final confirmedBooking = await bookingRepository.getBookingById(
        _booking!.id,
      );
      if (confirmedBooking != null) {
        _booking = confirmedBooking;
        await ref
            .read(rentalNotificationServiceProvider)
            .scheduleForBooking(confirmedBooking);
      }
      ref.read(demoFlowProvider.notifier).markReservationCreated();
      ref.invalidate(bookingsProvider);
      ref.invalidate(paymentTransactionsProvider);
      if (!mounted) return;
      setState(() {
        _processing = false;
        _showSuccess = true;
      });
      HapticFeedback.heavyImpact();
      await Future<void>.delayed(const Duration(milliseconds: 1150));
      if (!mounted) return;
      context.go('/booking-success/${widget.vehicleId}');
    } on DataException catch (error) {
      _showFailure(error.message);
    } catch (_) {
      _showFailure('Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.');
    }
  }

  void _refreshVehicleAvailability() {
    ref.invalidate(vehiclesProvider);
    ref.invalidate(vehicleByIdProvider(widget.vehicleId));
    ref.invalidate(favoriteVehiclesProvider);
  }

  Future<Booking> _resolveBooking(
    BookingRepository repository,
    _CheckoutQuote quote,
  ) async {
    final selection = ref.read(
      pendingBookingSelectionProvider(widget.vehicleId),
    );
    final startAt =
        selection?.startAt ??
        ref.read(pendingBookingStartProvider(widget.vehicleId)) ??
        DateTime.now();
    final existingId = widget.bookingId;
    if (existingId == null) {
      return repository.createBooking(
        BookingDraft(
          vehicleId: widget.vehicleId,
          packageId: widget.packageId,
          startAt: startAt,
          endAt: selection?.endAt,
          reservationType:
              selection?.reservationType ?? ReservationType.scheduled,
          idempotencyKey:
              'checkout-${widget.vehicleId}-${startAt.toIso8601String()}',
        ),
      );
    }

    final existing = await repository.getBookingById(existingId);
    if (existing == null) {
      throw const DataException(
        'Ödeme bekleyen rezervasyon bulunamadı.',
        code: 'booking_not_found',
      );
    }
    if (existing.vehicleId != widget.vehicleId ||
        existing.packageId != widget.packageId ||
        existing.priceBreakdown.total != quote.breakdown.total) {
      throw const DataException(
        'Rezervasyon ile ödeme bilgileri eşleşmiyor.',
        code: 'booking_payment_mismatch',
      );
    }
    if (existing.status != BookingStatus.awaitingPayment) {
      throw const DataException(
        'Bu rezervasyon artık ödeme beklemiyor.',
        code: 'booking_not_awaiting_payment',
      );
    }
    return existing;
  }

  void _showFailure(String message) {
    if (!mounted) return;
    setState(() {
      _processing = false;
      _errorMessage = message;
    });
    HapticFeedback.vibrate();
  }
}

class _SecureHeader extends StatelessWidget {
  const _SecureHeader({required this.vehicle});

  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: const BoxDecoration(
        color: AppColors.primary,
        borderRadius: AppRadius.cardLarge,
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: .14),
              borderRadius: AppRadius.card,
            ),
            child: const Icon(
              Icons.lock_outline_rounded,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Güvenli ödeme',
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: AppColors.surface),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  '${vehicle.displayName} • ${vehicle.plate}',
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: Colors.white70),
                ),
              ],
            ),
          ),
          const AppStatusPill(
            label: 'Demo',
            tone: AppStatusTone.brand,
            compact: true,
          ),
        ],
      ),
    );
  }
}

class _PaymentMethodCard extends StatelessWidget {
  const _PaymentMethodCard({
    required this.method,
    required this.selected,
    required this.onTap,
  });

  final PaymentMethod method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final icon = switch (method.type) {
      PaymentMethodType.card => Icons.credit_card_rounded,
      PaymentMethodType.applePay => Icons.apple_rounded,
      PaymentMethodType.googlePay => Icons.account_balance_wallet_outlined,
    };
    final title = method.type == PaymentMethodType.card
        ? 'Visa  •••• 4242'
        : method.displayName;
    final subtitle = method.type == PaymentMethodType.card
        ? 'Son kullanma 12/29'
        : 'UI mock • entegrasyon aktif değil';

    return AppCard(
      onTap: onTap,
      isSelected: selected,
      showShadow: false,
      semanticLabel: '$title ödeme yöntemi',
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: selected ? AppColors.accentLight : AppColors.surfaceMuted,
              borderRadius: AppRadius.card,
            ),
            child: Icon(
              icon,
              color: selected ? AppColors.accent : AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    if (method.type != PaymentMethodType.card) ...[
                      const SizedBox(width: AppSpacing.xs),
                      const AppStatusPill(
                        label: 'Mock',
                        tone: AppStatusTone.info,
                        compact: true,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Radio<String>(value: method.id),
        ],
      ),
    );
  }
}

class _PaymentSummary extends StatelessWidget {
  const _PaymentSummary({required this.vehicle, required this.quote});

  final Vehicle vehicle;
  final _CheckoutQuote quote;

  @override
  Widget build(BuildContext context) {
    final breakdown = quote.breakdown;
    return AppCard(
      showShadow: false,
      child: Column(
        children: [
          if (quote.startAt != null && quote.endAt != null) ...[
            _SummaryRow(
              label: 'Başlangıç',
              value: formatBookingDate(quote.startAt!),
            ),
            const SizedBox(height: AppSpacing.sm),
            _SummaryRow(label: 'Bitiş', value: formatBookingDate(quote.endAt!)),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Divider(),
            ),
          ],
          _SummaryRow(
            label: quote.rateLabel,
            value: formatTry(breakdown.packagePrice),
          ),
          const SizedBox(height: AppSpacing.sm),
          _SummaryRow(
            label: 'Hizmet bedeli',
            value: formatTry(breakdown.serviceFee),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (breakdown.discount > 0) ...[
            _SummaryRow(
              label: 'İndirim',
              value: '-${formatTry(breakdown.discount)}',
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          _SummaryRow(label: 'Vergi', value: formatTry(breakdown.tax)),
          if (breakdown.deposit > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            _SummaryRow(
              label: 'Provizyon',
              value: formatTry(breakdown.deposit),
            ),
          ],
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(),
          ),
          _SummaryRow(
            label: 'Toplam',
            value: formatTry(breakdown.total),
            emphasized: true,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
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
        ? Theme.of(context).textTheme.titleLarge
        : Theme.of(context).textTheme.bodyMedium;
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style),
      ],
    );
  }
}

class _PaymentError extends StatelessWidget {
  const _PaymentError({required this.message, required this.onDismiss});

  final String message;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: const BoxDecoration(
          color: AppColors.errorLight,
          borderRadius: AppRadius.card,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline_rounded, color: AppColors.error),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ödeme tamamlanamadı',
                    style: Theme.of(
                      context,
                    ).textTheme.titleSmall?.copyWith(color: AppColors.error),
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(message, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Uyarıyı kapat',
              onPressed: onDismiss,
              icon: const Icon(Icons.close_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentSuccess extends StatefulWidget {
  const _PaymentSuccess({super.key});

  @override
  State<_PaymentSuccess> createState() => _PaymentSuccessState();
}

class _PaymentSuccessState extends State<_PaymentSuccess>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.emphasized,
  )..forward();
  late final Animation<double> _scale = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutBack,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(
              scale: _scale,
              child: Container(
                width: 92,
                height: 92,
                decoration: const BoxDecoration(
                  color: AppColors.accentLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_rounded,
                  color: AppColors.accent,
                  size: 48,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Ödeme Başarılı',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Rezervasyonunuz hazırlanıyor…',
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentSkeleton extends StatelessWidget {
  const _PaymentSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: const [
        AppSkeleton(height: 88),
        SizedBox(height: AppSpacing.xl),
        AppSkeleton(height: 24, width: 170),
        SizedBox(height: AppSpacing.sm),
        AppSkeleton(height: 82),
        SizedBox(height: AppSpacing.sm),
        AppSkeleton(height: 82),
        SizedBox(height: AppSpacing.xl),
        AppSkeleton(height: 190),
      ],
    );
  }
}
