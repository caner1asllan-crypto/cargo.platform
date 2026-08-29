import 'package:cargo_mobile/core/constants/constants.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class VehicleDetailScreen extends ConsumerWidget {
  const VehicleDetailScreen({required this.vehicleId, super.key});

  final String vehicleId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicleAsync = ref.watch(vehicleByIdProvider(vehicleId));
    return vehicleAsync.when(
      data: (vehicle) {
        if (vehicle == null) {
          return Scaffold(
            appBar: AppBar(),
            body: AppEmptyState(
              title: 'Araç bulunamadı',
              message: 'Bu araç artık CarGo ağında yer almıyor olabilir.',
              actionLabel: 'Haritaya Dön',
              onAction: () => context.go('/map'),
            ),
          );
        }
        return _VehicleDetailContent(vehicle: vehicle);
      },
      loading: () => const _VehicleDetailLoading(),
      error: (error, stackTrace) => Scaffold(
        appBar: AppBar(),
        body: AppErrorState(
          title: 'Araç bilgileri yüklenemedi',
          message: 'Lütfen birkaç saniye sonra tekrar deneyin.',
          onRetry: () => ref.invalidate(vehicleByIdProvider(vehicleId)),
        ),
      ),
    );
  }
}

class _VehicleDetailContent extends ConsumerStatefulWidget {
  const _VehicleDetailContent({required this.vehicle});

  final Vehicle vehicle;

  @override
  ConsumerState<_VehicleDetailContent> createState() =>
      _VehicleDetailContentState();
}

class _VehicleDetailContentState extends ConsumerState<_VehicleDetailContent> {
  final _pageController = PageController();
  late final DateTime _availabilityFrom = DateUtils.dateOnly(DateTime.now());
  int _photoIndex = 0;
  bool _favorite = false;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = widget.vehicle;
    final images = vehicle.imageGallery.orderedImages;
    final imageLabels = <String>[
      'Ön',
      'Arka',
      'Sağ',
      'Sol',
      'Ön iç',
      'Arka iç',
      if (vehicle.imageGallery.dashboard != null) 'Dashboard',
      if (vehicle.imageGallery.trunk != null) 'Bagaj',
    ];
    final packagesAsync = ref.watch(pricingPackagesProvider(vehicle.id));
    final providerAsync = ref.watch(
      vehicleProviderCompanyProvider(vehicle.providerId),
    );
    final damagesAsync = ref.watch(vehicleDamagesProvider(vehicle.id));
    final availabilityRequest = VehicleAvailabilityRequest(
      vehicleId: vehicle.id,
      from: _availabilityFrom,
      to: _availabilityFrom.add(const Duration(days: 7)),
    );
    final availabilityAsync = ref.watch(
      vehicleAvailabilityProvider(availabilityRequest),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 330,
            backgroundColor: AppColors.surface,
            leading: Padding(
              padding: const EdgeInsets.all(7),
              child: _OverlayButton(
                icon: Icons.arrow_back_rounded,
                label: 'Geri',
                onTap: () => context.pop(),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 10, top: 7, bottom: 7),
                child: _OverlayButton(
                  icon: _favorite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  label: 'Favori',
                  iconColor: _favorite ? AppColors.error : AppColors.primary,
                  onTap: () async {
                    final favorite = await ref
                        .read(vehicleRepositoryProvider)
                        .toggleFavorite(vehicle.id);
                    if (mounted) setState(() => _favorite = favorite);
                  },
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    key: const ValueKey('vehicle-gallery'),
                    controller: _pageController,
                    itemCount: images.length,
                    onPageChanged: (index) =>
                        setState(() => _photoIndex = index),
                    itemBuilder: (context, index) {
                      return Image.asset(
                        images[index],
                        fit: BoxFit.cover,
                        cacheWidth: 1400,
                        frameBuilder: (context, child, frame, _) {
                          return AnimatedSwitcher(
                            duration: const Duration(milliseconds: 260),
                            child: frame == null
                                ? const ColoredBox(
                                    key: ValueKey('loading'),
                                    color: AppColors.surfaceMuted,
                                    child: Center(child: AppLoadingIndicator()),
                                  )
                                : SizedBox.expand(
                                    key: const ValueKey('image'),
                                    child: child,
                                  ),
                          );
                        },
                        errorBuilder: (context, error, stackTrace) =>
                            const ColoredBox(
                              color: AppColors.surfaceMuted,
                              child: Center(
                                child: Icon(
                                  Icons.directions_car_rounded,
                                  size: 72,
                                ),
                              ),
                            ),
                      );
                    },
                  ),
                  Positioned(
                    left: 18,
                    bottom: 18,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        imageLabels[_photoIndex],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 18,
                    bottom: 18,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '${_photoIndex + 1} / ${images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 120),
            sliver: SliverList.list(
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            vehicle.displayNameWithTrim,
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${vehicle.year}  •  ${vehicle.plate}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppStatusPill(
                      label: vehicle.status.label,
                      tone: switch (vehicle.status) {
                        VehicleStatus.available => AppStatusTone.success,
                        VehicleStatus.reserved => AppStatusTone.warning,
                        VehicleStatus.inUse => AppStatusTone.brand,
                        VehicleStatus.offline => AppStatusTone.neutral,
                        VehicleStatus.maintenance => AppStatusTone.error,
                        VehicleStatus.disabled => AppStatusTone.neutral,
                      },
                      icon: Icons.circle,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                AppCard(
                  showShadow: false,
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.accentLight,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.location_on_outlined,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Konum',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              vehicle.locationName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const AppSectionHeader(title: 'Araç Bilgileri'),
                const SizedBox(height: 12),
                AppCard(
                  showShadow: false,
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      _InfoGridRow(
                        children: [
                          _InfoTile(
                            icon: Icons.sync_alt_rounded,
                            label: 'Şanzıman',
                            value: vehicle.transmission.label,
                          ),
                          _InfoTile(
                            icon: Icons.local_gas_station_outlined,
                            label: 'Yakıt',
                            value: vehicle.fuelType.label,
                          ),
                          _InfoTile(
                            icon: Icons.battery_5_bar_rounded,
                            label: 'Yakıt seviyesi',
                            value: '%${vehicle.fuelLevel}',
                          ),
                        ],
                      ),
                      const Divider(height: 1),
                      _InfoGridRow(
                        children: [
                          _InfoTile(
                            icon: Icons.route_outlined,
                            label: 'Menzil',
                            value: '${vehicle.estimatedRange} km',
                          ),
                          _InfoTile(
                            icon: Icons.speed_rounded,
                            label: 'Kilometre',
                            value: NumberFormat.decimalPattern(
                              'tr',
                            ).format(vehicle.mileage),
                          ),
                          _InfoTile(
                            icon: Icons.event_outlined,
                            label: 'Model yılı',
                            value: '${vehicle.year}',
                          ),
                        ],
                      ),
                      const Divider(height: 1),
                      _InfoGridRow(
                        children: [
                          _InfoTile(
                            icon: Icons.airline_seat_recline_normal_rounded,
                            label: 'Koltuk',
                            value: '${vehicle.seatCount}',
                          ),
                          _InfoTile(
                            icon: Icons.luggage_outlined,
                            label: 'Bagaj',
                            value: '${vehicle.luggageCount}',
                          ),
                          const _InfoTile(
                            icon: Icons.ac_unit_rounded,
                            label: 'Konfor',
                            value: 'Klima',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const AppSectionHeader(title: 'Donanım'),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: vehicle.features
                      .map((feature) => _EquipmentChip(label: feature.label))
                      .toList(),
                ),
                const SizedBox(height: 28),
                const AppSectionHeader(
                  title: 'Mevcut Kusurlar',
                  subtitle:
                      'Teslim almadan önce kayıtlı araç durumunu inceleyin',
                ),
                const SizedBox(height: 12),
                _VehicleDamageSection(
                  damagesAsync: damagesAsync,
                  onRetry: () =>
                      ref.invalidate(vehicleDamagesProvider(vehicle.id)),
                ),
                const SizedBox(height: 28),
                const AppSectionHeader(
                  title: 'Müsaitlik',
                  subtitle: 'Önümüzdeki 7 günün rezervasyon özeti',
                ),
                const SizedBox(height: 12),
                _VehicleAvailabilitySection(
                  from: _availabilityFrom,
                  availabilityAsync: availabilityAsync,
                  onRetry: () => ref.invalidate(
                    vehicleAvailabilityProvider(availabilityRequest),
                  ),
                ),
                const SizedBox(height: 28),
                const AppSectionHeader(
                  title: 'Fiyatlandırma',
                  subtitle: 'Demo fiyatlar • ticari teklif değildir',
                ),
                const SizedBox(height: 12),
                packagesAsync.when(
                  data: (packages) => _PricingGrid(packages: packages),
                  loading: () => const AppSkeleton(height: 170),
                  error: (error, stackTrace) => _PricingGrid(
                    packages: [
                      PricingPackage(
                        id: '${vehicle.id}-1h',
                        vehicleId: vehicle.id,
                        duration: PricingDuration.oneHour,
                        price: vehicle.hourlyPrice,
                      ),
                      PricingPackage(
                        id: '${vehicle.id}-3h',
                        vehicleId: vehicle.id,
                        duration: PricingDuration.threeHours,
                        price: vehicle.threeHourPrice,
                      ),
                      PricingPackage(
                        id: '${vehicle.id}-6h',
                        vehicleId: vehicle.id,
                        duration: PricingDuration.sixHours,
                        price: vehicle.sixHourPrice,
                      ),
                      PricingPackage(
                        id: '${vehicle.id}-24h',
                        vehicleId: vehicle.id,
                        duration: PricingDuration.twentyFourHours,
                        price: vehicle.dailyPrice,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const AppSectionHeader(title: 'Araç Sağlayıcısı'),
                const SizedBox(height: 12),
                providerAsync.when(
                  data: (provider) => _ProviderCard(provider: provider),
                  loading: () => const AppSkeleton(height: 92),
                  error: (error, stackTrace) => const SizedBox.shrink(),
                ),
                const SizedBox(height: 22),
                const _SafetyNote(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _BookingBar(vehicle: vehicle),
    );
  }
}

class _BookingBar extends ConsumerWidget {
  const _BookingBar({required this.vehicle});

  final Vehicle vehicle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final verified = ref.watch(demoModeProvider).userIsVerified;
    final isAvailable = vehicle.status == VehicleStatus.available;
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        13,
        20,
        MediaQuery.paddingOf(context).bottom + 13,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 18,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Saatlik',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 11),
              ),
              Text(
                '₺${vehicle.hourlyPrice}',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(width: 18),
          Expanded(
            child: AppButton.primary(
              key: const ValueKey('reserve-button'),
              label: isAvailable ? 'Rezerve Et' : vehicle.status.label,
              trailingIcon: isAvailable ? Icons.arrow_forward_rounded : null,
              onPressed: isAvailable
                  ? () {
                      HapticFeedback.mediumImpact();
                      if (verified) {
                        context.push('/booking/${vehicle.id}');
                      } else {
                        _showVerificationRequired(context);
                      }
                    }
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showVerificationRequired(BuildContext context) {
    return showAppBottomSheet<void>(
      context: context,
      builder: (sheetContext) => AppBottomSheet(
        maxHeightFactor: 0.94,
        footer: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            AppButton.primary(
              label: 'Doğrulamayı Başlat',
              onPressed: () {
                Navigator.pop(sheetContext);
                context.push('/verification');
              },
            ),
            const SizedBox(height: 8),
            AppButton.ghost(
              label: 'Daha Sonra',
              onPressed: () => Navigator.pop(sheetContext),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 66,
                height: 66,
                decoration: const BoxDecoration(
                  color: AppColors.warningLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_user_outlined,
                  color: Color(0xFF82550B),
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Sürücü doğrulamanızı tamamlayın',
                textAlign: TextAlign.center,
                style: Theme.of(sheetContext).textTheme.headlineSmall,
              ),
              const SizedBox(height: 10),
              const Text(
                'Araç kiralayabilmek için sürücü hesabınızın doğrulanması gerekiyor. İşlem yalnızca birkaç adım sürer.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OverlayButton extends StatelessWidget {
  const _OverlayButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor = AppColors.primary,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(14),
      child: IconButton(
        tooltip: label,
        onPressed: onTap,
        icon: Icon(icon, color: iconColor),
      ),
    );
  }
}

class _InfoGridRow extends StatelessWidget {
  const _InfoGridRow({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            Expanded(child: children[i]),
            if (i != children.length - 1) const VerticalDivider(width: 1),
          ],
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 15),
      child: Column(
        children: [
          Icon(icon, size: 21, color: AppColors.primary),
          const SizedBox(height: 7),
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 9.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _EquipmentChip extends StatelessWidget {
  const _EquipmentChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: AppColors.accent,
            size: 17,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _VehicleDamageSection extends StatelessWidget {
  const _VehicleDamageSection({
    required this.damagesAsync,
    required this.onRetry,
  });

  final AsyncValue<List<VehicleDamage>> damagesAsync;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return damagesAsync.when(
      data: (damages) {
        if (damages.isEmpty) {
          return const _DetailMessageCard(
            icon: Icons.verified_rounded,
            iconColor: AppColors.accent,
            title: 'Kayıtlı kusur bulunmuyor',
            message: 'Araç teslim öncesi kontrol sürecine yine dahil edilir.',
          );
        }
        return Column(
          children: [
            for (var index = 0; index < damages.length; index++) ...[
              _DamageCard(damage: damages[index]),
              if (index != damages.length - 1) const SizedBox(height: 10),
            ],
          ],
        );
      },
      loading: () => const Column(
        children: [
          AppSkeleton(height: 112),
          SizedBox(height: 10),
          AppSkeleton(height: 112),
        ],
      ),
      error: (error, stackTrace) => _DetailMessageCard(
        icon: Icons.image_not_supported_outlined,
        iconColor: AppColors.error,
        title: 'Kusur kayıtları yüklenemedi',
        message: 'Araç durumunu tekrar yüklemek için dokunun.',
        onTap: onRetry,
      ),
    );
  }
}

class _DamageCard extends StatelessWidget {
  const _DamageCard({required this.damage});

  final VehicleDamage damage;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      showShadow: false,
      padding: EdgeInsets.zero,
      semanticLabel:
          '${damage.area.label}: ${damage.description}, ${_formatDate(damage.recordedAt)} tarihinde kaydedildi',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(19),
            ),
            child: SizedBox(
              width: 112,
              height: 112,
              child: Image.asset(
                damage.photoPaths.first,
                fit: BoxFit.cover,
                cacheWidth: 360,
                errorBuilder: (context, error, stackTrace) => const ColoredBox(
                  color: AppColors.surfaceMuted,
                  child: Center(
                    child: Icon(
                      Icons.car_crash_outlined,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          damage.area.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(
                        Icons.verified_user_outlined,
                        size: 17,
                        color: AppColors.accent,
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    damage.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'Kayıt: ${_formatDate(damage.recordedAt)}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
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

class _VehicleAvailabilitySection extends StatelessWidget {
  const _VehicleAvailabilitySection({
    required this.from,
    required this.availabilityAsync,
    required this.onRetry,
  });

  final DateTime from;
  final AsyncValue<List<VehicleAvailabilityWindow>> availabilityAsync;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return availabilityAsync.when(
      data: (windows) => AppCard(
        showShadow: false,
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var dayIndex = 0; dayIndex < 7; dayIndex++) ...[
              _AvailabilityDayRow(
                day: from.add(Duration(days: dayIndex)),
                dayIndex: dayIndex,
                windows: windows,
              ),
              if (dayIndex != 6) const Divider(height: 1),
            ],
          ],
        ),
      ),
      loading: () => const AppSkeleton(height: 328),
      error: (error, stackTrace) => _DetailMessageCard(
        icon: Icons.event_busy_outlined,
        iconColor: AppColors.error,
        title: 'Müsaitlik yüklenemedi',
        message: 'Takvimi tekrar yüklemek için dokunun.',
        onTap: onRetry,
      ),
    );
  }
}

class _AvailabilityDayRow extends StatelessWidget {
  const _AvailabilityDayRow({
    required this.day,
    required this.dayIndex,
    required this.windows,
  });

  final DateTime day;
  final int dayIndex;
  final List<VehicleAvailabilityWindow> windows;

  @override
  Widget build(BuildContext context) {
    final nextDay = day.add(const Duration(days: 1));
    final blockingWindows =
        windows
            .where(
              (window) => window.blocksBooking && window.overlaps(day, nextDay),
            )
            .toList()
          ..sort((first, second) => first.startAt.compareTo(second.startAt));
    final available = blockingWindows.isEmpty;
    return Semantics(
      label:
          '${_dayLabel(day, dayIndex)}, ${available ? 'tüm gün müsait' : _blockedIntervals(blockingWindows, day, nextDay)}',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 86,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _dayLabel(day, dayIndex),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    DateFormat('dd.MM').format(day),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                available
                    ? 'Tüm gün müsait'
                    : _blockedIntervals(blockingWindows, day, nextDay),
                style: TextStyle(
                  color: available
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: available ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: available
                    ? AppColors.accentLight
                    : AppColors.warningLight,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                available ? 'Müsait' : 'Kısıtlı',
                style: TextStyle(
                  color: available
                      ? AppColors.accentPressed
                      : const Color(0xFF82550B),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailMessageCard extends StatelessWidget {
  const _DetailMessageCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    this.onTap,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      showShadow: false,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: iconColor),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 8),
            const Icon(Icons.refresh_rounded, color: AppColors.primary),
          ],
        ],
      ),
    );
  }
}

String _formatDate(DateTime value) => DateFormat('dd.MM.yyyy').format(value);

String _dayLabel(DateTime day, int dayIndex) {
  if (dayIndex == 0) return 'Bugün';
  if (dayIndex == 1) return 'Yarın';
  const weekdays = <String>[
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];
  return weekdays[day.weekday - 1];
}

String _blockedIntervals(
  List<VehicleAvailabilityWindow> windows,
  DateTime day,
  DateTime nextDay,
) {
  return windows
      .map((window) {
        final start = window.startAt.isBefore(day) ? day : window.startAt;
        final end = window.endAt.isAfter(nextDay) ? nextDay : window.endAt;
        final startLabel = DateFormat('HH:mm').format(start);
        final endLabel = end == nextDay
            ? '23:59'
            : DateFormat('HH:mm').format(end);
        return '$startLabel – $endLabel dolu';
      })
      .join('\n');
}

extension on VehicleDamageArea {
  String get label => switch (this) {
    VehicleDamageArea.frontBumper => 'Ön tampon',
    VehicleDamageArea.rearBumper => 'Arka tampon',
    VehicleDamageArea.leftFrontWheel => 'Sol ön jant',
    VehicleDamageArea.rightFrontWheel => 'Sağ ön jant',
    VehicleDamageArea.leftRearWheel => 'Sol arka jant',
    VehicleDamageArea.rightRearWheel => 'Sağ arka jant',
    VehicleDamageArea.leftSide => 'Sol gövde',
    VehicleDamageArea.rightSide => 'Sağ gövde',
    VehicleDamageArea.windshield => 'Ön cam',
    VehicleDamageArea.roof => 'Tavan',
    VehicleDamageArea.interior => 'İç bölüm',
    VehicleDamageArea.other => 'Diğer',
  };
}

class _PricingGrid extends StatelessWidget {
  const _PricingGrid({required this.packages});

  final List<PricingPackage> packages;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: packages.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.55,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemBuilder: (context, index) {
        final package = packages[index];
        return AppCard(
          showShadow: false,
          isSelected: package.isRecommended,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                children: [
                  Text(
                    package.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  if (package.isRecommended) ...[
                    const Spacer(),
                    const Icon(
                      Icons.auto_awesome_rounded,
                      color: AppColors.accent,
                      size: 16,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 7),
              Text(
                '₺${NumberFormat.decimalPattern('tr').format(package.price)}',
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProviderCard extends StatelessWidget {
  const _ProviderCard({required this.provider});

  final VehicleProviderCompany? provider;

  @override
  Widget build(BuildContext context) {
    if (provider == null) return const SizedBox.shrink();
    return AppCard(
      showShadow: false,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.apartment_rounded, color: AppColors.accent),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  provider!.name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.star_rounded,
                      color: AppColors.warning,
                      size: 17,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${provider!.rating}  •  ${provider!.reviewCount} değerlendirme',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.verified_rounded, color: AppColors.accent),
        ],
      ),
    );
  }
}

class _SafetyNote extends StatelessWidget {
  const _SafetyNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.accentLight,
        borderRadius: BorderRadius.circular(17),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, color: AppColors.accent),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Araç CarGo standartlarına göre listelenmiş profesyonel bir rent a car sağlayıcısı tarafından sunulur.',
              style: TextStyle(fontSize: 12.5, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _VehicleDetailLoading extends StatelessWidget {
  const _VehicleDetailLoading();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSkeleton(height: 300),
                SizedBox(height: 22),
                AppSkeleton(width: 230, height: 30),
                SizedBox(height: 10),
                AppSkeleton(width: 130, height: 17),
                SizedBox(height: 28),
                AppSkeleton(height: 180),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
