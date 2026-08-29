import 'dart:async';

import 'package:cargo_mobile/core/constants/constants.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'booking_formatters.dart';

class BookingSuccessScreen extends ConsumerWidget {
  const BookingSuccessScreen({required this.vehicleId, super.key});

  final String vehicleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicleAsync = ref.watch(vehicleByIdProvider(vehicleId));
    final bookingsAsync = ref.watch(bookingsProvider);
    return Scaffold(
      body: SafeArea(
        child: vehicleAsync.when(
          loading: () => const Center(
            child: AppLoadingIndicator(label: 'Rezervasyon hazırlanıyor'),
          ),
          error: (_, _) => AppErrorState(
            title: 'Rezervasyon hazır, araç bilgisi yüklenemedi',
            message: 'Bilgileri yeniden yüklemek için tekrar deneyin.',
            onRetry: () => ref.invalidate(vehicleByIdProvider(vehicleId)),
          ),
          data: (vehicle) {
            if (vehicle == null) {
              return const AppErrorState(
                title: 'Araç bilgisi bulunamadı',
                message:
                    'Rezervasyonlar ekranından kaydınızı kontrol edebilirsiniz.',
              );
            }
            final booking = _latestBooking(
              bookingsAsync.valueOrNull ?? const <Booking>[],
              vehicleId,
            );
            return _SuccessContent(vehicle: vehicle, booking: booking);
          },
        ),
      ),
    );
  }

  Booking? _latestBooking(List<Booking> bookings, String targetVehicleId) {
    final matching =
        bookings
            .where(
              (booking) =>
                  booking.vehicleId == targetVehicleId &&
                  (booking.status == BookingStatus.confirmed ||
                      booking.status == BookingStatus.awaitingPayment),
            )
            .toList(growable: false)
          ..sort(
            (first, second) => second.createdAt.compareTo(first.createdAt),
          );
    return matching.isEmpty ? null : matching.first;
  }
}

class _SuccessContent extends ConsumerStatefulWidget {
  const _SuccessContent({required this.vehicle, required this.booking});

  final Vehicle vehicle;
  final Booking? booking;

  @override
  ConsumerState<_SuccessContent> createState() => _SuccessContentState();
}

class _SuccessContentState extends ConsumerState<_SuccessContent>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  )..forward();
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );
  Timer? _timer;
  DateTime _now = DateTime.now();
  bool _openingDirections = false;
  bool _cancelling = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Duration? get _pickupRemaining {
    final expiresAt = widget.booking?.pickupWindowExpiresAt;
    if (expiresAt == null || !_now.isBefore(expiresAt)) return null;
    return expiresAt.difference(_now);
  }

  bool get _pickupHasStarted {
    final startsAt = widget.booking?.pickupWindowStartsAt;
    return startsAt == null || !_now.isBefore(startsAt);
  }

  @override
  Widget build(BuildContext context) {
    final distance = widget.vehicle.distanceMeters ?? 320;
    final walkMinutes = ((distance / 80).ceil()).clamp(1, 99);
    final remaining = _pickupRemaining;
    return FadeTransition(
      opacity: _fade,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 32),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Haritaya dön',
                    onPressed: () => context.go('/map'),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: .72, end: 1),
                  duration: AppMotion.emphasized,
                  curve: Curves.easeOutBack,
                  builder: (context, value, child) =>
                      Transform.scale(scale: value, child: child),
                  child: Container(
                    width: 82,
                    height: 82,
                    decoration: const BoxDecoration(
                      color: AppColors.accentLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: AppColors.accent,
                      size: 44,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  _pickupHasStarted
                      ? 'Araç sizin için ayrıldı'
                      : 'Rezervasyonunuz Hazır',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _pickupHasStarted
                      ? '${widget.vehicle.displayName} sizi bekliyor.'
                      : 'Teslim alma süreniz başlangıç saatinde açılacak.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (remaining != null && _pickupHasStarted) ...[
                  const SizedBox(height: AppSpacing.lg),
                  Semantics(
                    liveRegion: true,
                    label:
                        'Teslim alma süresinde ${_formatCountdown(remaining)} kaldı',
                    child: Text(
                      _formatCountdown(remaining),
                      key: const ValueKey('pickup-countdown'),
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  Text(
                    'teslim alma süresi kaldı',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ] else if (!_pickupHasStarted &&
                    widget.booking?.pickupWindowStartsAt != null) ...[
                  const SizedBox(height: AppSpacing.lg),
                  AppStatusPill(
                    label:
                        'Başlangıç ${formatBookingDate(widget.booking!.pickupWindowStartsAt!)}',
                    tone: AppStatusTone.info,
                    icon: Icons.schedule_rounded,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                AppCard(
                  padding: EdgeInsets.zero,
                  onTap: () => context.push('/vehicle/${widget.vehicle.id}'),
                  semanticLabel: 'Araç fotoğraf galerisine git',
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 172,
                        child: Image.asset(
                          widget.vehicle.imageGallery.front,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const ColoredBox(
                            color: AppColors.surfaceMuted,
                            child: Icon(Icons.directions_car_rounded, size: 56),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        widget.vehicle.displayName,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleLarge,
                                      ),
                                      const SizedBox(height: AppSpacing.xxs),
                                      Text(
                                        '${widget.vehicle.plate} • Yakıt %${widget.vehicle.fuelLevel}',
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
                                  label: 'Rezerve',
                                  tone: AppStatusTone.success,
                                  icon: Icons.check_circle_outline_rounded,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.md),
                            const Divider(),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                const Icon(
                                  Icons.directions_walk_rounded,
                                  color: AppColors.accent,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Text(
                                    '$distance m • $walkMinutes dk yürüme',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                widget.vehicle.locationName,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: AppColors.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AppButton.secondary(
                  label: 'Yol Tarifi',
                  leadingIcon: Icons.directions_outlined,
                  isLoading: _openingDirections,
                  onPressed: _openDirections,
                ),
                const SizedBox(height: AppSpacing.sm),
                AppButton.primary(
                  key: const ValueKey('go-to-vehicle-button'),
                  label: _pickupHasStarted
                      ? 'Aracı Teslim Al'
                      : 'Rezervasyon Detayı',
                  leadingIcon: _pickupHasStarted
                      ? Icons.key_rounded
                      : Icons.event_available_rounded,
                  onPressed: _pickupHasStarted
                      ? () => context.go('/vehicle-access')
                      : () => context.go('/reservations'),
                ),
                const SizedBox(height: AppSpacing.xs),
                AppButton.ghost(
                  label: 'Rezervasyonu İptal Et',
                  isFullWidth: true,
                  isLoading: _cancelling,
                  onPressed: widget.booking == null ? null : _cancelBooking,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openDirections() async {
    if (_openingDirections) return;
    setState(() => _openingDirections = true);
    HapticFeedback.selectionClick();
    final opened = await ref
        .read(directionsProvider)
        .openExternalDirections(
          destination: GeoPoint(
            latitude: widget.vehicle.latitude,
            longitude: widget.vehicle.longitude,
          ),
          label: widget.vehicle.displayName,
        );
    if (!mounted) return;
    setState(() => _openingDirections = false);
    if (!opened) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Yol tarifi uygulaması şu anda açılamadı.'),
        ),
      );
    }
  }

  Future<void> _cancelBooking() async {
    final booking = widget.booking;
    if (booking == null || _cancelling) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Rezervasyon iptal edilsin mi?'),
        content: const Text(
          'İptal kuralları rezervasyon başlangıcına göre uygulanır.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('İptal Et'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _cancelling = true);
    try {
      await ref.read(bookingRepositoryProvider).cancelBooking(booking.id);
      await ref
          .read(rentalNotificationServiceProvider)
          .cancelForBooking(booking.id);
      ref.invalidate(bookingsProvider);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      context.go('/map');
    } on DataException catch (error) {
      if (!mounted) return;
      setState(() => _cancelling = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  String _formatCountdown(Duration value) {
    final totalSeconds = value.inSeconds.clamp(0, 359999);
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:'
        '${seconds.toString().padLeft(2, '0')}';
  }
}
