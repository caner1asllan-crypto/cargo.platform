import 'package:cargo_mobile/core/constants/app_colors.dart';
import 'package:cargo_mobile/core/constants/app_dimensions.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

enum _ReservationGroup { active, upcoming, past }

/// Lists the current user's bookings from the repository-backed mock session.
class ReservationsScreen extends ConsumerWidget {
  const ReservationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bookings = ref.watch(bookingsProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Rezervasyonlar'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(54),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: TabBar(
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                    boxShadow: const <BoxShadow>[
                      BoxShadow(
                        color: AppColors.shadow,
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  labelColor: AppColors.textPrimary,
                  unselectedLabelColor: AppColors.textSecondary,
                  labelStyle: Theme.of(context).textTheme.labelLarge,
                  tabs: const <Tab>[
                    Tab(text: 'Aktif'),
                    Tab(text: 'Yaklaşan'),
                    Tab(text: 'Geçmiş'),
                  ],
                ),
              ),
            ),
          ),
        ),
        body: TabBarView(
          children: <Widget>[
            _ReservationList(
              group: _ReservationGroup.active,
              bookings: bookings,
            ),
            _ReservationList(
              group: _ReservationGroup.upcoming,
              bookings: bookings,
            ),
            _ReservationList(group: _ReservationGroup.past, bookings: bookings),
          ],
        ),
      ),
    );
  }
}

class _ReservationList extends ConsumerWidget {
  const _ReservationList({required this.group, required this.bookings});

  final _ReservationGroup group;
  final AsyncValue<List<Booking>> bookings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return bookings.when(
      loading: () => const AppSkeletonList(
        itemCount: 3,
        itemHeight: 226,
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.huge,
        ),
      ),
      error: (error, stackTrace) => AppErrorState(
        title: 'Rezervasyonlar yüklenemedi',
        message: 'Bağlantınızı kontrol edip yeniden deneyin.',
        onRetry: () => ref.invalidate(bookingsProvider),
      ),
      data: (items) {
        final filtered = items.where(_matchesGroup).toList()
          ..sort((a, b) => b.startAt.compareTo(a.startAt));

        if (filtered.isEmpty) {
          return _ReservationEmptyState(group: group);
        }

        return RefreshIndicator.adaptive(
          color: AppColors.accent,
          onRefresh: () async {
            ref.invalidate(bookingsProvider);
            await ref.read(bookingsProvider.future);
          },
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.huge,
                ),
                itemCount: filtered.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) =>
                    _ReservationCard(booking: filtered[index]),
              ),
            ),
          ),
        );
      },
    );
  }

  bool _matchesGroup(Booking booking) => switch (group) {
    _ReservationGroup.active => booking.status == BookingStatus.active,
    _ReservationGroup.upcoming => <BookingStatus>{
      BookingStatus.draft,
      BookingStatus.awaitingPayment,
      BookingStatus.confirmed,
    }.contains(booking.status),
    _ReservationGroup.past => <BookingStatus>{
      BookingStatus.completed,
      BookingStatus.cancelled,
    }.contains(booking.status),
  };
}

class _ReservationEmptyState extends StatelessWidget {
  const _ReservationEmptyState({required this.group});

  final _ReservationGroup group;

  @override
  Widget build(BuildContext context) {
    final (icon, title, message) = switch (group) {
      _ReservationGroup.active => (
        Icons.key_outlined,
        'Aktif kiralamanız yok',
        'Kiralamanız başladığında araç kontrolleri burada görünecek.',
      ),
      _ReservationGroup.upcoming => (
        Icons.calendar_month_outlined,
        'Yaklaşan rezervasyonunuz yok',
        'Van’daki müsait araçları keşfedin ve size uygun paketi seçin.',
      ),
      _ReservationGroup.past => (
        Icons.history_rounded,
        'Henüz geçmiş yolculuk yok',
        'Tamamlanan ve iptal edilen rezervasyonlar burada saklanır.',
      ),
    };

    return AppEmptyState(
      icon: icon,
      title: title,
      message: message,
      actionLabel: 'Haritadan Araç Bul',
      onAction: () => context.go('/map'),
    );
  }
}

class _ReservationCard extends ConsumerWidget {
  const _ReservationCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicle = ref.watch(vehicleByIdProvider(booking.vehicleId));

    return AppCard(
      padding: EdgeInsets.zero,
      semanticLabel: 'Rezervasyon ${booking.id}',
      child: vehicle.when(
        loading: () => const Padding(
          padding: AppSpacing.card,
          child: AppSkeleton(height: 190),
        ),
        error: (error, stackTrace) => _MissingVehicle(booking: booking),
        data: (item) => item == null
            ? _MissingVehicle(booking: booking)
            : _ReservationContent(booking: booking, vehicle: item),
      ),
    );
  }
}

class _ReservationContent extends StatelessWidget {
  const _ReservationContent({required this.booking, required this.vehicle});

  final Booking booking;
  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final date = DateFormat('dd.MM.yyyy • HH:mm').format(booking.startAt);
    final amount = NumberFormat.currency(
      locale: 'tr_TR',
      symbol: '₺',
      decimalDigits: 0,
    ).format(booking.priceBreakdown.total);
    final status = _statusPresentation(booking.status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: AppSpacing.card,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: ColoredBox(
                  color: AppColors.surfaceMuted,
                  child: Image.asset(
                    vehicle.imageGallery.front,
                    width: 108,
                    height: 98,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox(
                          width: 108,
                          height: 98,
                          child: Icon(
                            Icons.directions_car_rounded,
                            color: AppColors.textSecondary,
                            size: 34,
                          ),
                        ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            vehicle.displayName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        AppStatusPill(
                          label: status.label,
                          tone: status.tone,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      vehicle.plate,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.textSecondary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _CompactInfo(icon: Icons.schedule_rounded, text: date),
                    const SizedBox(height: AppSpacing.xs),
                    _CompactInfo(
                      icon: Icons.location_on_outlined,
                      text: vehicle.locationName,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.xs,
            AppSpacing.sm,
          ),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Toplam',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Text(
                      amount,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: () => _openReservation(context),
                icon: Icon(_actionIcon, size: 18),
                label: Text(_actionLabel),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String get _actionLabel => switch (booking.status) {
    BookingStatus.active => 'Kiralamayı Aç',
    BookingStatus.confirmed => 'Araca Git',
    BookingStatus.awaitingPayment => 'Ödemeye Devam Et',
    _ => 'Detaylar',
  };

  IconData get _actionIcon => switch (booking.status) {
    BookingStatus.active => Icons.key_rounded,
    BookingStatus.confirmed => Icons.near_me_outlined,
    BookingStatus.awaitingPayment => Icons.credit_card_rounded,
    _ => Icons.arrow_forward_rounded,
  };

  void _openReservation(BuildContext context) {
    switch (booking.status) {
      case BookingStatus.active:
        context.push('/rental/active');
      case BookingStatus.confirmed:
        context.push('/vehicle-access');
      case BookingStatus.awaitingPayment:
        context.push(
          Uri(
            path: '/payment/${booking.vehicleId}/${booking.packageId}',
            queryParameters: <String, String>{'bookingId': booking.id},
          ).toString(),
        );
      case BookingStatus.draft:
      case BookingStatus.completed:
      case BookingStatus.cancelled:
        _showReservationDetails(context, booking, vehicle);
    }
  }
}

class _CompactInfo extends StatelessWidget {
  const _CompactInfo({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 15, color: AppColors.textSecondary),
        const SizedBox(width: AppSpacing.xxs),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _MissingVehicle extends StatelessWidget {
  const _MissingVehicle({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: AppSpacing.cardComfortable,
      child: Row(
        children: <Widget>[
          const Icon(Icons.directions_car_outlined),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Araç bilgisi şu anda görüntülenemiyor.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

({String label, AppStatusTone tone}) _statusPresentation(
  BookingStatus status,
) => switch (status) {
  BookingStatus.draft => (label: 'Taslak', tone: AppStatusTone.neutral),
  BookingStatus.awaitingPayment => (
    label: 'Ödeme Bekliyor',
    tone: AppStatusTone.warning,
  ),
  BookingStatus.confirmed => (label: 'Onaylandı', tone: AppStatusTone.success),
  BookingStatus.active => (label: 'Aktif', tone: AppStatusTone.brand),
  BookingStatus.completed => (label: 'Tamamlandı', tone: AppStatusTone.success),
  BookingStatus.cancelled => (label: 'İptal Edildi', tone: AppStatusTone.error),
};

Future<void> _showReservationDetails(
  BuildContext context,
  Booking booking,
  Vehicle vehicle,
) {
  final start = DateFormat('dd.MM.yyyy • HH:mm').format(booking.startAt);
  final end = DateFormat('dd.MM.yyyy • HH:mm').format(booking.estimatedEndAt);
  final price = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '₺',
    decimalDigits: 0,
  ).format(booking.priceBreakdown.total);

  return showAppBottomSheet<void>(
    context: context,
    builder: (sheetContext) => AppBottomSheet(
      title: 'Rezervasyon Detayı',
      subtitle: vehicle.displayName,
      showCloseButton: true,
      child: SingleChildScrollView(
        child: Column(
          children: <Widget>[
            _DetailRow(label: 'Plaka', value: vehicle.plate),
            _DetailRow(label: 'Konum', value: vehicle.locationName),
            _DetailRow(label: 'Başlangıç', value: start),
            _DetailRow(label: 'Tahmini bitiş', value: end),
            _DetailRow(label: 'Toplam', value: price, isEmphasized: true),
          ],
        ),
      ),
    ),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.isEmphasized = false,
  });

  final String label;
  final String value;
  final bool isEmphasized;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style:
                  (isEmphasized
                          ? Theme.of(context).textTheme.titleMedium
                          : Theme.of(context).textTheme.bodyMedium)
                      ?.copyWith(
                        fontWeight: isEmphasized
                            ? FontWeight.w700
                            : FontWeight.w600,
                      ),
            ),
          ),
        ],
      ),
    );
  }
}
