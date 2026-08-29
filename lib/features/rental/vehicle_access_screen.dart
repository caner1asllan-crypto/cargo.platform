import 'package:cargo_mobile/app/demo_controller.dart';
import 'package:cargo_mobile/core/constants/constants.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

enum _AccessStage { loading, inspection, connecting, unlocked, error }

class VehicleAccessScreen extends ConsumerStatefulWidget {
  const VehicleAccessScreen({super.key});

  @override
  ConsumerState<VehicleAccessScreen> createState() =>
      _VehicleAccessScreenState();
}

class _VehicleAccessScreenState extends ConsumerState<VehicleAccessScreen> {
  _AccessStage _stage = _AccessStage.loading;
  Booking? _booking;
  Rental? _rental;
  Vehicle? _vehicle;
  List<VehicleDamage> _knownDamages = const [];
  String? _errorMessage;
  bool _startingRental = false;
  bool _damagesReviewed = false;
  bool? _newDamageFound;
  bool _termsAccepted = false;
  bool _pickupDamageReported = false;

  bool get _inspectionReady =>
      _damagesReviewed &&
      _newDamageFound != null &&
      (!_newDamageFound! || _pickupDamageReported) &&
      _termsAccepted;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadPickup());
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop:
          _stage != _AccessStage.loading &&
          _stage != _AccessStage.connecting &&
          !_startingRental,
      child: Scaffold(
        appBar: AppBar(title: const Text('Aracı Teslim Al')),
        body: SafeArea(
          top: false,
          child: AnimatedSwitcher(
            duration: AppMotion.standard,
            child: switch (_stage) {
              _AccessStage.loading => const Center(
                key: ValueKey('pickup-loading'),
                child: AppLoadingIndicator(
                  label: 'Teslim alma bilgileri hazırlanıyor',
                ),
              ),
              _AccessStage.inspection => _InspectionView(
                key: const ValueKey('pickup-inspection'),
                vehicle: _vehicle,
                knownDamages: _knownDamages,
                damagesReviewed: _damagesReviewed,
                newDamageFound: _newDamageFound,
                termsAccepted: _termsAccepted,
                pickupDamageReported: _pickupDamageReported,
                onDamagesReviewed: (value) =>
                    setState(() => _damagesReviewed = value),
                onNewDamageChanged: (value) =>
                    setState(() => _newDamageFound = value),
                onTermsChanged: (value) =>
                    setState(() => _termsAccepted = value),
                onReportDamage: _reportPickupDamage,
                onContinue: _inspectionReady ? _unlockVehicle : null,
              ),
              _AccessStage.connecting => _ConnectingView(
                key: const ValueKey('connecting'),
                keyless: _vehicle?.keylessAvailable ?? false,
              ),
              _AccessStage.error => _AccessErrorView(
                key: const ValueKey('error'),
                message:
                    _errorMessage ??
                    'Lütfen birkaç saniye sonra tekrar deneyin.',
                onRetry: _retryCurrentStep,
                onBackToMap: () => context.go('/map'),
              ),
              _AccessStage.unlocked => _UnlockedView(
                key: const ValueKey('unlocked'),
                vehicle: _vehicle,
                isStarting: _startingRental,
                onStartRental: _startRental,
              ),
            },
          ),
        ),
      ),
    );
  }

  Future<void> _loadPickup() async {
    if (!mounted) return;
    setState(() {
      _stage = _AccessStage.loading;
      _errorMessage = null;
    });
    try {
      final rentalRepository = ref.read(rentalRepositoryProvider);
      var rental = await rentalRepository.getActiveRental();
      Booking? booking;
      if (rental != null) {
        booking = await ref
            .read(bookingRepositoryProvider)
            .getBookingById(rental.bookingId);
      } else {
        final bookings = await ref
            .read(bookingRepositoryProvider)
            .getBookings();
        for (final candidate in bookings.reversed) {
          if (candidate.status == BookingStatus.confirmed &&
              (candidate.effectiveReservationState ==
                      ReservationState.reserved ||
                  candidate.effectiveReservationState ==
                      ReservationState.pickup)) {
            booking = candidate;
            break;
          }
        }
        if (booking == null) {
          throw const DataException(
            'Araca erişmek için onaylı bir rezervasyon bulunamadı.',
            code: 'confirmed_booking_not_found',
          );
        }
        rental = await rentalRepository.beginPickup(booking.id);
      }
      if (booking == null) {
        throw const DataException(
          'Rezervasyon bilgisi bulunamadı.',
          code: 'booking_not_found',
        );
      }
      final vehicle = await ref
          .read(vehicleRepositoryProvider)
          .getVehicleById(rental.vehicleId);
      if (vehicle == null) {
        throw const DataException(
          'Araç bilgisi bulunamadı.',
          code: 'vehicle_not_found',
        );
      }
      final damages = await ref
          .read(damageRepositoryProvider)
          .getVehicleDamages(vehicle.id);
      if (!mounted) return;
      setState(() {
        _booking = booking;
        _rental = rental;
        _vehicle = vehicle;
        _knownDamages = damages;
        _stage = _AccessStage.inspection;
      });
    } on DataException catch (error) {
      _showError(error.message);
    } catch (_) {
      _showError('Teslim alma bilgileri hazırlanamadı. Lütfen tekrar deneyin.');
    }
  }

  Future<void> _unlockVehicle() async {
    final vehicle = _vehicle;
    if (vehicle == null || !_inspectionReady) return;
    setState(() {
      _stage = _AccessStage.connecting;
      _errorMessage = null;
    });
    try {
      if (vehicle.keylessAvailable) {
        await ref.read(vehicleAccessServiceProvider).unlockVehicle(vehicle.id);
        ref.read(demoFlowProvider.notifier).markVehicleUnlocked();
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 700));
      }
      if (!mounted) return;
      setState(() => _stage = _AccessStage.unlocked);
      HapticFeedback.heavyImpact();
    } on DataException catch (error) {
      _showError(error.message);
    } catch (_) {
      _showError('Araçla bağlantı kurulamadı. Lütfen tekrar deneyin.');
    }
  }

  Future<void> _retryCurrentStep() {
    if (_rental == null || _vehicle == null) return _loadPickup();
    return _unlockVehicle();
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() {
      _stage = _AccessStage.error;
      _errorMessage = message;
    });
    HapticFeedback.vibrate();
  }

  Future<void> _reportPickupDamage() async {
    final booking = _booking;
    final vehicle = _vehicle;
    if (booking == null || vehicle == null) return;
    final controller = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.car_crash_outlined, color: AppColors.warning),
        title: const Text('Yeni Hasar Gördüm'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Hasar açıklaması',
            hintText: 'Örn. Sağ arka kapıda çizik',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Fotoğraf Ekle ve Kaydet'),
          ),
        ],
      ),
    );
    if (submitted != true || !mounted) {
      controller.dispose();
      return;
    }
    final description = controller.text.trim().isEmpty
        ? 'Pickup kontrolünde bildirilen yeni hasar'
        : controller.text.trim();
    controller.dispose();
    try {
      await ref
          .read(damageRepositoryProvider)
          .reportDamage(
            DamageReportDraft(
              vehicleId: vehicle.id,
              bookingId: booking.id,
              area: VehicleDamageArea.other,
              description: description,
              photoPaths: <String>[
                'mock://booking/${booking.id}/pickup-damage.jpg',
              ],
              observedAt: DateTime.now(),
              phase: DamageReportPhase.pickup,
            ),
          );
      if (!mounted) return;
      setState(() => _pickupDamageReported = true);
      HapticFeedback.mediumImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Hasar kaydı incelemeye gönderildi.')),
      );
    } on DataException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _startRental() async {
    final rental = _rental;
    if (rental == null || _startingRental) return;
    HapticFeedback.mediumImpact();
    setState(() => _startingRental = true);
    try {
      await ref.read(rentalRepositoryProvider).activateRental(rental.id);
      ref.read(demoFlowProvider.notifier).markRentalStarted();
      ref.invalidate(activeRentalProvider);
      ref.invalidate(bookingsProvider);
      ref.invalidate(vehiclesProvider);
      ref.invalidate(vehicleByIdProvider(rental.vehicleId));
      ref.invalidate(favoriteVehiclesProvider);
      if (!mounted) return;
      context.go('/rental/active');
    } on DataException catch (error) {
      if (!mounted) return;
      setState(() => _startingRental = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

class _InspectionView extends StatelessWidget {
  const _InspectionView({
    required this.vehicle,
    required this.knownDamages,
    required this.damagesReviewed,
    required this.newDamageFound,
    required this.termsAccepted,
    required this.pickupDamageReported,
    required this.onDamagesReviewed,
    required this.onNewDamageChanged,
    required this.onTermsChanged,
    required this.onReportDamage,
    required this.onContinue,
    super.key,
  });

  final Vehicle? vehicle;
  final List<VehicleDamage> knownDamages;
  final bool damagesReviewed;
  final bool? newDamageFound;
  final bool termsAccepted;
  final bool pickupDamageReported;
  final ValueChanged<bool> onDamagesReviewed;
  final ValueChanged<bool> onNewDamageChanged;
  final ValueChanged<bool> onTermsChanged;
  final VoidCallback onReportDamage;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      children: [
        if (vehicle != null)
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                SizedBox(
                  height: 160,
                  width: double.infinity,
                  child: Image.asset(
                    vehicle!.imageGallery.front,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: AppColors.surfaceMuted,
                      child: Icon(Icons.directions_car_rounded, size: 52),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          vehicle!.displayName,
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      Text(
                        vehicle!.plate,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          '1. Aracı kontrol et',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          showShadow: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.fact_check_outlined,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      'Mevcut kusurlar (${knownDamages.length})',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              if (knownDamages.isEmpty)
                const Text('Kayıtlı kusur bulunmuyor.')
              else
                for (final damage in knownDamages)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Icon(Icons.circle, size: 6),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(child: Text(damage.description)),
                      ],
                    ),
                  ),
              CheckboxListTile(
                value: damagesReviewed,
                contentPadding: EdgeInsets.zero,
                title: const Text('Mevcut kusurları inceledim'),
                onChanged: (value) => onDamagesReviewed(value ?? false),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          '2. Yeni hasar var mı?',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(
              child: ChoiceChip(
                label: const SizedBox(
                  width: double.infinity,
                  child: Text('Hayır', textAlign: TextAlign.center),
                ),
                selected: newDamageFound == false,
                onSelected: (_) => onNewDamageChanged(false),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: ChoiceChip(
                label: const SizedBox(
                  width: double.infinity,
                  child: Text('Evet', textAlign: TextAlign.center),
                ),
                selected: newDamageFound == true,
                onSelected: (_) => onNewDamageChanged(true),
              ),
            ),
          ],
        ),
        if (newDamageFound == true) ...[
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            label: pickupDamageReported
                ? 'Hasar Kaydedildi'
                : 'Fotoğraf Ekle ve Hasar Bildir',
            leadingIcon: pickupDamageReported
                ? Icons.check_circle_outline_rounded
                : Icons.add_a_photo_outlined,
            onPressed: pickupDamageReported ? null : onReportDamage,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        CheckboxListTile(
          value: termsAccepted,
          contentPadding: EdgeInsets.zero,
          title: const Text(
            'Kiralama koşullarını ve araç durumunu onaylıyorum',
          ),
          subtitle: const Text(
            'Ücretlendirme yalnız “Kiralamayı Başlat” dediğinizde başlar.',
          ),
          onChanged: (value) => onTermsChanged(value ?? false),
        ),
        const SizedBox(height: AppSpacing.xl),
        AppButton.primary(
          key: const ValueKey('unlock-after-inspection-button'),
          label: vehicle?.keylessAvailable == true
              ? 'Aracı Aç'
              : 'Anahtar Teslimini Onayla',
          leadingIcon: vehicle?.keylessAvailable == true
              ? Icons.lock_open_rounded
              : Icons.key_rounded,
          onPressed: onContinue,
        ),
      ],
    );
  }
}

class _ConnectingView extends StatefulWidget {
  const _ConnectingView({required this.keyless, super.key});

  final bool keyless;

  @override
  State<_ConnectingView> createState() => _ConnectingViewState();
}

class _ConnectingViewState extends State<_ConnectingView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _controller,
              builder: (context, child) => Container(
                width: 116,
                height: 116,
                decoration: BoxDecoration(
                  color: AppColors.accentLight,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.accent.withValues(
                      alpha: .25 + (_controller.value * .25),
                    ),
                    width: 1 + (_controller.value * 3),
                  ),
                ),
                child: child,
              ),
              child: const Icon(
                Icons.directions_car_filled_rounded,
                color: AppColors.primary,
                size: 48,
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            Text(
              widget.keyless
                  ? 'Araçla bağlantı kuruluyor'
                  : 'Anahtar teslimi doğrulanıyor',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              widget.keyless
                  ? 'Yetki, rezervasyon ve araç erişimi güvenle kontrol ediliyor.'
                  : 'Sağlayıcı teslim kaydı CarGo rezervasyonuyla eşleştiriliyor.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const AppLoadingIndicator(label: 'Kontrol ediliyor'),
          ],
        ),
      ),
    );
  }
}

class _UnlockedView extends StatelessWidget {
  const _UnlockedView({
    required this.vehicle,
    required this.isStarting,
    required this.onStartRental,
    super.key,
  });

  final Vehicle? vehicle;
  final bool isStarting;
  final VoidCallback onStartRental;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight - 48),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 112,
                height: 112,
                decoration: const BoxDecoration(
                  color: AppColors.accentLight,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  vehicle?.keylessAvailable == true
                      ? Icons.lock_open_rounded
                      : Icons.key_rounded,
                  color: AppColors.accent,
                  size: 54,
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              Text(
                vehicle?.keylessAvailable == true
                    ? 'Araç Açıldı'
                    : 'Anahtar Teslim Alındı',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                vehicle == null
                    ? 'Aracınız kullanıma hazır.'
                    : '${vehicle!.displayName} kullanıma hazır.',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.xl),
              const AppCard(
                showShadow: false,
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: AppColors.info),
                    SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        'Ücretlendirme henüz başlamadı. Araca yerleştikten sonra kiralamayı başlatın.',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxxl),
              AppButton.primary(
                key: const ValueKey('start-rental-button'),
                label: 'Kiralamayı Başlat',
                leadingIcon: Icons.play_arrow_rounded,
                isLoading: isStarting,
                onPressed: onStartRental,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AccessErrorView extends StatelessWidget {
  const _AccessErrorView({
    required this.message,
    required this.onRetry,
    required this.onBackToMap,
    super.key,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onBackToMap;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: const BoxDecoration(
                color: AppColors.errorLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.signal_wifi_connected_no_internet_4_rounded,
                color: AppColors.error,
                size: 40,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Araç erişimi hazırlanamadı',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton.primary(
              key: const ValueKey('retry-unlock-button'),
              label: 'Tekrar Dene',
              leadingIcon: Icons.refresh_rounded,
              onPressed: onRetry,
            ),
            const SizedBox(height: AppSpacing.xs),
            AppButton.ghost(
              label: 'Haritaya Dön',
              isFullWidth: true,
              onPressed: onBackToMap,
            ),
          ],
        ),
      ),
    );
  }
}
