import 'package:cargo_mobile/core/constants/constants.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'booking_flow_state.dart';
import 'booking_formatters.dart';

class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({required this.vehicleId, super.key});

  final String vehicleId;

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  ReservationType _reservationType = ReservationType.instant;
  late DateTime _startAt;
  late DateTime _endAt;
  bool _checkingAvailability = false;
  String? _availabilityError;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startAt = DateTime(now.year, now.month, now.day, now.hour, now.minute);
    _endAt = _startAt.add(const Duration(hours: 1));
  }

  @override
  Widget build(BuildContext context) {
    final vehicleAsync = ref.watch(vehicleByIdProvider(widget.vehicleId));
    final config =
        ref.watch(rentalEngineConfigProvider).valueOrNull ??
        const RentalEngineConfig();
    final quoteRequest = RentalRangeQuoteProviderRequest(
      vehicleId: widget.vehicleId,
      startAt: _startAt,
      endAt: _endAt,
      reservationType: _reservationType,
    );
    final quote = ref.watch(rentalRangeQuoteProvider(quoteRequest));
    final availabilityRequest = VehicleAvailabilityRequest(
      vehicleId: widget.vehicleId,
      from: _startAt,
      to: _endAt,
    );
    final availability = ref.watch(
      vehicleAvailabilityProvider(availabilityRequest),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Rezervasyon')),
      body: SafeArea(
        top: false,
        child: vehicleAsync.when(
          loading: () => const _BookingSkeleton(),
          error: (_, _) => AppErrorState(
            title: 'Araç bilgileri yüklenemedi',
            message: 'Bağlantınızı kontrol edip yeniden deneyin.',
            onRetry: () =>
                ref.invalidate(vehicleByIdProvider(widget.vehicleId)),
          ),
          data: (vehicle) {
            if (vehicle == null) {
              return const AppErrorState(
                title: 'Araç bulunamadı',
                message: 'Bu araç artık CarGo ağında yer almıyor olabilir.',
              );
            }
            return _BookingContent(
              vehicle: vehicle,
              reservationType: _reservationType,
              startAt: _startAt,
              endAt: _endAt,
              pickupWindowMinutes: config.pickupWindowMinutes,
              quote: quote,
              availability: availability,
              checkingAvailability: _checkingAvailability,
              availabilityError: _availabilityError,
              onReservationTypeChanged: _changeReservationType,
              onQuickAction: _applyQuickAction,
              onStartPressed: () =>
                  _pickDateTime(isStart: true, config: config),
              onEndPressed: () => _pickDateTime(isStart: false, config: config),
              onContinue: quote.hasValue ? _continueToPayment : null,
              onRetryQuote: () =>
                  ref.invalidate(rentalRangeQuoteProvider(quoteRequest)),
            );
          },
        ),
      ),
    );
  }

  void _changeReservationType(ReservationType value) {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final rounded = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    );
    setState(() {
      _reservationType = value;
      _availabilityError = null;
      switch (value) {
        case ReservationType.instant:
          _startAt = rounded;
          _endAt = rounded.add(const Duration(hours: 1));
        case ReservationType.scheduled:
          _startAt = rounded.add(const Duration(hours: 1));
          _endAt = _startAt.add(const Duration(hours: 3));
        case ReservationType.multiDay:
          _startAt = rounded.add(const Duration(days: 1));
          _endAt = _startAt.add(const Duration(days: 2));
      }
    });
  }

  void _applyQuickAction(_QuickBookingAction action) {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final rounded = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute,
    );
    setState(() {
      _availabilityError = null;
      switch (action) {
        case _QuickBookingAction.now:
          _reservationType = ReservationType.instant;
          _startAt = rounded;
          _endAt = rounded.add(const Duration(hours: 1));
        case _QuickBookingAction.oneHour:
          _reservationType = ReservationType.scheduled;
          _startAt = rounded.add(const Duration(hours: 1));
          _endAt = _startAt.add(const Duration(hours: 3));
        case _QuickBookingAction.laterToday:
          _reservationType = ReservationType.scheduled;
          _startAt = rounded.add(const Duration(hours: 3));
          _endAt = _startAt.add(const Duration(hours: 3));
        case _QuickBookingAction.tomorrow:
          _reservationType = ReservationType.scheduled;
          _startAt = rounded.add(const Duration(days: 1));
          _endAt = _startAt.add(const Duration(hours: 6));
      }
    });
  }

  Future<void> _pickDateTime({
    required bool isStart,
    required RentalEngineConfig config,
  }) async {
    HapticFeedback.selectionClick();
    final now = DateTime.now();
    final current = isStart ? _startAt : _endAt;
    final date = await showDatePicker(
      context: context,
      initialDate: current.isBefore(now) ? now : current,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(config.maximumAdvance),
      helpText: isStart ? 'BAŞLANGIÇ TARİHİ' : 'BİTİŞ TARİHİ',
      confirmText: 'DEVAM',
      cancelText: 'İPTAL',
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      helpText: isStart ? 'BAŞLANGIÇ SAATİ' : 'BİTİŞ SAATİ',
      confirmText: 'SEÇ',
      cancelText: 'İPTAL',
    );
    if (time == null || !mounted) return;
    final selected = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      _availabilityError = null;
      if (isStart) {
        final duration = _endAt.difference(_startAt);
        _startAt = selected;
        _endAt = selected.add(duration);
      } else {
        _endAt = selected;
      }
      if (!_endAt.isAfter(_startAt)) {
        _endAt = _startAt.add(config.minimumRental);
      }
      if (_endAt.difference(_startAt) > const Duration(days: 1)) {
        _reservationType = ReservationType.multiDay;
      } else if (_reservationType == ReservationType.instant &&
          _startAt.isAfter(now.add(const Duration(minutes: 2)))) {
        _reservationType = ReservationType.scheduled;
      }
    });
  }

  Future<void> _continueToPayment() async {
    if (_checkingAvailability) return;
    final demoMode = ref.read(demoModeProvider);
    final currentUser = ref.read(currentUserProvider).asData?.value;
    final isVerified =
        demoMode.userIsVerified || (currentUser?.canBook ?? false);
    if (!isVerified) {
      await _showVerificationRequired();
      return;
    }

    setState(() {
      _checkingAvailability = true;
      _availabilityError = null;
    });
    try {
      final available = await ref
          .read(availabilityRepositoryProvider)
          .isAvailable(widget.vehicleId, startAt: _startAt, endAt: _endAt);
      if (!available) {
        if (mounted) {
          setState(() {
            _checkingAvailability = false;
            _availabilityError = 'Bu araç seçtiğiniz tarihlerde müsait değil.';
          });
        }
        return;
      }

      ref.read(pendingBookingStartProvider(widget.vehicleId).notifier).state =
          _startAt;
      ref
          .read(pendingBookingSelectionProvider(widget.vehicleId).notifier)
          .state = PendingBookingSelection(
        startAt: _startAt,
        endAt: _endAt,
        reservationType: _reservationType,
      );
      if (!mounted) return;
      setState(() => _checkingAvailability = false);
      HapticFeedback.mediumImpact();
      context.push('/payment/${widget.vehicleId}/${_packageIdForDuration()}');
    } on DataException catch (error) {
      if (!mounted) return;
      setState(() {
        _checkingAvailability = false;
        _availabilityError = error.message;
      });
    }
  }

  String _packageIdForDuration() {
    final minutes = _endAt.difference(_startAt).inMinutes;
    final suffix = switch (minutes) {
      <= 60 => '1h',
      <= 180 => '3h',
      <= 360 => '6h',
      _ => '24h',
    };
    return '${widget.vehicleId}-$suffix';
  }

  Future<void> _showVerificationRequired() {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.xs,
          AppSpacing.lg,
          AppSpacing.xl + MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppSizes.bottomSheetHandleWidth,
              height: AppSizes.bottomSheetHandleHeight,
              decoration: BoxDecoration(
                color: AppColors.disabled,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const _RoundIcon(
              icon: Icons.verified_user_outlined,
              backgroundColor: AppColors.warningLight,
              foregroundColor: AppColors.warning,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Sürücü doğrulamanızı tamamlayın',
              textAlign: TextAlign.center,
              style: Theme.of(sheetContext).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Araç kiralayabilmek için sürücü hesabınızın doğrulanması '
              'gerekiyor. İşlem yalnızca birkaç adım sürer.',
              textAlign: TextAlign.center,
              style: Theme.of(sheetContext).textTheme.bodyLarge?.copyWith(
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton.primary(
              label: 'Doğrulamayı Başlat',
              leadingIcon: Icons.shield_outlined,
              onPressed: () {
                Navigator.of(sheetContext).pop();
                context.push('/verification');
              },
            ),
            const SizedBox(height: AppSpacing.xs),
            AppButton.ghost(
              label: 'Daha Sonra',
              isFullWidth: true,
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

enum _QuickBookingAction { now, oneHour, laterToday, tomorrow }

class _BookingContent extends StatelessWidget {
  const _BookingContent({
    required this.vehicle,
    required this.reservationType,
    required this.startAt,
    required this.endAt,
    required this.pickupWindowMinutes,
    required this.quote,
    required this.availability,
    required this.checkingAvailability,
    required this.availabilityError,
    required this.onReservationTypeChanged,
    required this.onQuickAction,
    required this.onStartPressed,
    required this.onEndPressed,
    required this.onContinue,
    required this.onRetryQuote,
  });

  final Vehicle vehicle;
  final ReservationType reservationType;
  final DateTime startAt;
  final DateTime endAt;
  final int pickupWindowMinutes;
  final AsyncValue<RentalRangeQuote> quote;
  final AsyncValue<List<VehicleAvailabilityWindow>> availability;
  final bool checkingAvailability;
  final String? availabilityError;
  final ValueChanged<ReservationType> onReservationTypeChanged;
  final ValueChanged<_QuickBookingAction> onQuickAction;
  final VoidCallback onStartPressed;
  final VoidCallback onEndPressed;
  final VoidCallback? onContinue;
  final VoidCallback onRetryQuote;

  @override
  Widget build(BuildContext context) {
    final hasConflict = availability.valueOrNull?.isNotEmpty ?? false;
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            AppSpacing.xxxl,
          ),
          sliver: SliverList.list(
            children: [
              _VehicleHeader(vehicle: vehicle),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Ne zaman kullanacaksınız?',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              SegmentedButton<ReservationType>(
                key: const ValueKey('reservation-type-selector'),
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ReservationType.instant,
                    label: Text('Şimdi'),
                    icon: Icon(Icons.bolt_rounded),
                  ),
                  ButtonSegment(
                    value: ReservationType.scheduled,
                    label: Text('Planla'),
                    icon: Icon(Icons.schedule_rounded),
                  ),
                  ButtonSegment(
                    value: ReservationType.multiDay,
                    label: Text('Çok Gün'),
                    icon: Icon(Icons.date_range_rounded),
                  ),
                ],
                selected: {reservationType},
                onSelectionChanged: (selection) =>
                    onReservationTypeChanged(selection.first),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: [
                  _QuickChip(
                    label: 'Şimdi',
                    onPressed: () => onQuickAction(_QuickBookingAction.now),
                  ),
                  _QuickChip(
                    label: '1 saat sonra',
                    onPressed: () => onQuickAction(_QuickBookingAction.oneHour),
                  ),
                  _QuickChip(
                    label: 'Bugün daha sonra',
                    onPressed: () =>
                        onQuickAction(_QuickBookingAction.laterToday),
                  ),
                  _QuickChip(
                    label: 'Yarın',
                    onPressed: () =>
                        onQuickAction(_QuickBookingAction.tomorrow),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: [
                  Expanded(
                    child: _DateTimeCard(
                      label: 'Başlangıç',
                      value: startAt,
                      onTap: onStartPressed,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: _DateTimeCard(
                      label: 'Bitiş',
                      value: endAt,
                      onTap: onEndPressed,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              _PickupWindowNote(
                reservationType: reservationType,
                minutes: pickupWindowMinutes,
              ),
              if (hasConflict || availabilityError != null) ...[
                const SizedBox(height: AppSpacing.sm),
                _AvailabilityWarning(
                  message:
                      availabilityError ??
                      'Bu araç seçtiğiniz tarihlerde müsait değil.',
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Fiyat özeti',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const AppStatusPill(
                    label: 'Demo fiyat',
                    tone: AppStatusTone.info,
                    compact: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              quote.when(
                loading: () => const AppSkeleton(height: 244),
                error: (_, _) => AppCard(
                  showShadow: false,
                  child: AppErrorState(
                    title: 'Fiyat hesaplanamadı',
                    message: 'Tarih aralığını kontrol edip tekrar deneyin.',
                    onRetry: onRetryQuote,
                  ),
                ),
                data: (value) => _RangePriceSummary(quote: value),
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton.primary(
                key: const ValueKey('booking-continue-button'),
                label: reservationType == ReservationType.instant
                    ? '$pickupWindowMinutes Dakika Ayır'
                    : 'Ödemeye Devam Et',
                trailingIcon: Icons.arrow_forward_rounded,
                isLoading: checkingAvailability,
                onPressed: hasConflict ? null : onContinue,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Müsaitlik ve fiyat ödeme öncesinde sunucu tarafından yeniden '
                'doğrulanır. Henüz ücret alınmaz.',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickChip extends StatelessWidget {
  const _QuickChip({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      label: Text(label),
      avatar: const Icon(Icons.add_rounded, size: 17),
      onPressed: onPressed,
    );
  }
}

class _DateTimeCard extends StatelessWidget {
  const _DateTimeCard({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final DateTime value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      showShadow: false,
      padding: const EdgeInsets.all(AppSpacing.md),
      semanticLabel: '$label tarih ve saatini değiştir',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(
              context,
            ).textTheme.labelMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            formatBookingDate(value),
            maxLines: 2,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ],
      ),
    );
  }
}

class _PickupWindowNote extends StatelessWidget {
  const _PickupWindowNote({
    required this.reservationType,
    required this.minutes,
  });

  final ReservationType reservationType;
  final int minutes;

  @override
  Widget build(BuildContext context) {
    final message = reservationType == ReservationType.instant
        ? 'Araç ödeme sonrası $minutes dakika sizin için ayrılır.'
        : 'Teslim alma süreniz başlangıç saatinde açılır ve $minutes dakika sürer.';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.info_outline_rounded,
          size: 18,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            message,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _AvailabilityWarning extends StatelessWidget {
  const _AvailabilityWarning({required this.message});

  final String message;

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
          children: [
            const Icon(Icons.event_busy_rounded, color: AppColors.error),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}

class _VehicleHeader extends StatelessWidget {
  const _VehicleHeader({required this.vehicle});

  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      child: Row(
        children: [
          SizedBox(
            width: 126,
            height: 116,
            child: Image.asset(
              vehicle.imageGallery.front,
              fit: BoxFit.cover,
              cacheWidth: 378,
              errorBuilder: (_, _, _) => const ColoredBox(
                color: AppColors.surfaceMuted,
                child: Icon(Icons.directions_car_rounded, size: 38),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vehicle.displayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    vehicle.plate,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    vehicle.locationName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RangePriceSummary extends StatelessWidget {
  const _RangePriceSummary({required this.quote});

  final RentalRangeQuote quote;

  @override
  Widget build(BuildContext context) {
    final price = quote.breakdown;
    return AppCard(
      showShadow: false,
      child: Column(
        children: [
          _PriceRow(label: quote.appliedRateLabel, amount: price.packagePrice),
          const SizedBox(height: AppSpacing.sm),
          _PriceRow(label: 'Hizmet bedeli', amount: price.serviceFee),
          if (price.discount > 0) ...[
            const SizedBox(height: AppSpacing.sm),
            _PriceRow(label: 'İndirim', amount: -price.discount),
          ],
          const SizedBox(height: AppSpacing.sm),
          _PriceRow(label: 'Vergi', amount: price.tax),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(),
          ),
          _PriceRow(label: 'Toplam', amount: price.total, emphasized: true),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${price.includedKm} km dahil • Ek km ${formatTry(price.extraKmPrice)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Text(
                '${formatTry(price.deposit)} provizyon',
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PriceRow extends StatelessWidget {
  const _PriceRow({
    required this.label,
    required this.amount,
    this.emphasized = false,
  });

  final String label;
  final int amount;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = emphasized
        ? Theme.of(context).textTheme.titleLarge
        : Theme.of(context).textTheme.bodyMedium;
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(formatTry(amount), style: style),
      ],
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    required this.icon,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 72,
      height: 72,
      decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
      child: Icon(icon, color: foregroundColor, size: 32),
    );
  }
}

class _BookingSkeleton extends StatelessWidget {
  const _BookingSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: const [
        AppSkeleton(height: 116),
        SizedBox(height: AppSpacing.xl),
        AppSkeleton(height: 48),
        SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(child: AppSkeleton(height: 96)),
            SizedBox(width: AppSpacing.sm),
            Expanded(child: AppSkeleton(height: 96)),
          ],
        ),
        SizedBox(height: AppSpacing.xl),
        AppSkeleton(height: 240),
      ],
    );
  }
}
