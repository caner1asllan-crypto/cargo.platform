import 'package:cargo_mobile/app/demo_controller.dart';
import 'package:cargo_mobile/core/constants/constants.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'rental_flow_state.dart';

class EndRentalScreen extends ConsumerStatefulWidget {
  const EndRentalScreen({super.key});

  @override
  ConsumerState<EndRentalScreen> createState() => _EndRentalScreenState();
}

class _EndRentalScreenState extends ConsumerState<EndRentalScreen> {
  bool _parked = false;
  bool _belongingsRemoved = false;
  bool _keyInside = false;
  bool _windowsClosed = false;
  bool? _hasNewDamage;
  bool _frontPhotoAdded = false;
  bool _rearPhotoAdded = false;
  bool _submitting = false;
  String? _errorMessage;
  DropoffEligibility? _dropoffEligibility;
  GeoPoint? _dropoffLocation;
  bool _checkingZone = false;
  String? _zoneError;
  String? _evaluatedRentalId;
  bool _returnDamageReported = false;

  int get _completedChecklistCount =>
      <bool>[
        _parked,
        _belongingsRemoved,
        _keyInside,
        _windowsClosed,
      ].where((value) => value).length +
      (_hasNewDamage == null ? 0 : 1);

  bool get _isReady =>
      _parked &&
      _belongingsRemoved &&
      _keyInside &&
      _windowsClosed &&
      _hasNewDamage != null &&
      _frontPhotoAdded &&
      _rearPhotoAdded &&
      (_dropoffEligibility?.allowed ?? false);

  @override
  Widget build(BuildContext context) {
    final rental = ref.watch(activeRentalProvider);
    return PopScope(
      canPop: !_submitting,
      child: Scaffold(
        appBar: AppBar(title: const Text('Kiralamayı Bitir')),
        body: SafeArea(
          top: false,
          child: rental.when(
            loading: () => const _EndRentalSkeleton(),
            error: (_, _) => AppErrorState(
              title: 'Kiralama bilgisi yüklenemedi',
              message: 'Teslim adımlarını açmak için yeniden deneyin.',
              onRetry: () => ref.invalidate(activeRentalProvider),
            ),
            data: (value) {
              if (value == null) {
                return AppEmptyState(
                  title: 'Aktif kiralama bulunmuyor',
                  message: 'Haritaya dönerek araçları keşfedebilirsiniz.',
                  actionLabel: 'Haritaya Dön',
                  onAction: () => context.go('/map'),
                );
              }
              if (_evaluatedRentalId != value.id) {
                _evaluatedRentalId = value.id;
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => _checkDropoffZone(value),
                );
              }
              return AppLoadingOverlay(
                isLoading: _submitting,
                label: 'Araç kilitleniyor ve kiralama bitiriliyor',
                child: _buildContent(value),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildContent(Rental rental) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.lg,
        AppSpacing.xxxl,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: AppRadius.cardLarge,
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: .14),
                  borderRadius: AppRadius.card,
                ),
                child: const Icon(
                  Icons.fact_check_outlined,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Güvenli teslim',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppColors.surface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      'Tüm adımları kontrol ederek aracı güvenle bırakın.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white70,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _DropoffZoneCard(
          eligibility: _dropoffEligibility,
          isLoading: _checkingZone,
          errorMessage: _zoneError,
          onRetry: () => _checkDropoffZone(rental),
          onDirections: _directionsToNearestZone,
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          children: [
            Expanded(
              child: Text(
                'Teslim kontrolü',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            AppStatusPill(
              label: '$_completedChecklistCount / 5',
              tone: _completedChecklistCount == 5
                  ? AppStatusTone.success
                  : AppStatusTone.neutral,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        _ChecklistTile(
          title: 'Aracı uygun alana park ettiniz mi?',
          icon: Icons.local_parking_rounded,
          value: _parked,
          onChanged: (value) => setState(() => _parked = value),
        ),
        _ChecklistTile(
          title: 'Kişisel eşyalarınızı aldınız mı?',
          icon: Icons.shopping_bag_outlined,
          value: _belongingsRemoved,
          onChanged: (value) => setState(() => _belongingsRemoved = value),
        ),
        _ChecklistTile(
          title: 'Anahtar araç içerisinde mi?',
          icon: Icons.key_outlined,
          value: _keyInside,
          onChanged: (value) => setState(() => _keyInside = value),
        ),
        _ChecklistTile(
          title: 'Camlar kapalı mı?',
          icon: Icons.window_outlined,
          value: _windowsClosed,
          onChanged: (value) => setState(() => _windowsClosed = value),
        ),
        _DamageQuestion(
          value: _hasNewDamage,
          onChanged: (value) => setState(() => _hasNewDamage = value),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(
          'Teslim fotoğrafları',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Aracın ön ve arka görünümünü ekleyin. Demo modunda kamera kaydı simüle edilir.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: AppColors.textSecondary,
            height: 1.4,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _PhotoSlot(
                label: 'Ön',
                isAdded: _frontPhotoAdded,
                onTap: () => _togglePhoto(front: true),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _PhotoSlot(
                label: 'Arka',
                isAdded: _rearPhotoAdded,
                onTap: () => _togglePhoto(front: false),
              ),
            ),
          ],
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: AppSpacing.md),
          Container(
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
                Expanded(child: Text(_errorMessage!)),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        AppButton.danger(
          key: const ValueKey('lock-and-complete-button'),
          label: 'Aracı Kilitle ve Kiralamayı Bitir',
          leadingIcon: Icons.lock_outline_rounded,
          isLoading: _submitting,
          onPressed: _isReady ? () => _completeRental(rental) : null,
        ),
        if (!_isReady) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Devam etmek için 5 kontrolü ve 2 teslim fotoğrafını tamamlayın.',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
        if (_dropoffEligibility?.allowed != true) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Teslim kontrolünü tamamlamak için önce geçerli bir CarGo teslim alanına gidin.',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }

  Future<void> _checkDropoffZone(Rental rental) async {
    if (_checkingZone) return;
    setState(() {
      _checkingZone = true;
      _zoneError = null;
    });
    try {
      final positions = await ref
          .read(vehicleLocationServiceProvider)
          .getLatestPositions();
      VehiclePosition? position;
      for (final candidate in positions) {
        if (candidate.vehicleId == rental.vehicleId) {
          position = candidate;
          break;
        }
      }
      if (position == null) {
        throw const DataException(
          'Araç konumu doğrulanamadı.',
          code: 'vehicle_location_unavailable',
        );
      }
      final vehicle = await ref
          .read(vehicleRepositoryProvider)
          .getVehicleById(rental.vehicleId);
      final eligibility = await ref
          .read(zoneRepositoryProvider)
          .evaluateDropoff(
            location: position.position,
            at: DateTime.now(),
            providerId: vehicle?.providerId,
          );
      if (!mounted) return;
      setState(() {
        _dropoffLocation = position!.position;
        _dropoffEligibility = eligibility;
        _checkingZone = false;
      });
    } on DataException catch (error) {
      if (!mounted) return;
      setState(() {
        _checkingZone = false;
        _zoneError = error.message;
      });
    }
  }

  Future<void> _directionsToNearestZone() async {
    final zone = _dropoffEligibility?.nearestZone;
    if (zone == null) return;
    HapticFeedback.selectionClick();
    final opened = await ref
        .read(directionsProvider)
        .openExternalDirections(
          destination: zone.polygon.first,
          label: zone.name,
        );
    if (!mounted || opened) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Yol tarifi uygulaması açılamadı.')),
    );
  }

  void _togglePhoto({required bool front}) {
    HapticFeedback.selectionClick();
    setState(() {
      if (front) {
        _frontPhotoAdded = !_frontPhotoAdded;
      } else {
        _rearPhotoAdded = !_rearPhotoAdded;
      }
    });
  }

  Future<void> _completeRental(Rental rental) async {
    if (!_isReady || _submitting) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _submitting = true;
      _errorMessage = null;
    });
    try {
      if (_hasNewDamage == true && !_returnDamageReported) {
        await ref
            .read(damageRepositoryProvider)
            .reportDamage(
              DamageReportDraft(
                vehicleId: rental.vehicleId,
                rentalId: rental.id,
                area: VehicleDamageArea.other,
                description: 'Teslim kontrolünde bildirilen yeni hasar',
                photoPaths: <String>[
                  'mock://rental/${rental.id}/return-damage.jpg',
                ],
                observedAt: DateTime.now(),
                phase: DamageReportPhase.returnInspection,
              ),
            );
        _returnDamageReported = true;
      }
      await ref
          .read(vehicleAccessServiceProvider)
          .lockVehicle(rental.vehicleId);
      final completed = await ref
          .read(rentalRepositoryProvider)
          .completeRentalInZone(
            rental.id,
            RentalCompletionChecklist(
              parkedInAllowedArea: _parked,
              personalBelongingsRemoved: _belongingsRemoved,
              keyLeftInside: _keyInside,
              windowsClosed: _windowsClosed,
              hasNewDamage: _hasNewDamage!,
              frontPhotoPath: 'mock://rental/${rental.id}/front.jpg',
              rearPhotoPath: 'mock://rental/${rental.id}/rear.jpg',
            ),
            _dropoffLocation!,
          );
      ref.read(completedRentalSnapshotProvider.notifier).state = completed;
      ref.read(demoFlowProvider.notifier).markRentalCompleted();
      ref.invalidate(activeRentalProvider);
      ref.invalidate(bookingsProvider);
      ref.invalidate(vehiclesProvider);
      ref.invalidate(vehicleByIdProvider(rental.vehicleId));
      ref.invalidate(favoriteVehiclesProvider);
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      context.go('/rental/completed');
    } on DataException catch (error) {
      _showError(error.message);
    } catch (_) {
      _showError(
        'Araç kilitlenemedi. Lütfen birkaç saniye sonra tekrar deneyin.',
      );
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _errorMessage = message;
    });
    HapticFeedback.vibrate();
  }
}

class _DropoffZoneCard extends StatelessWidget {
  const _DropoffZoneCard({
    required this.eligibility,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.onDirections,
  });

  final DropoffEligibility? eligibility;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final VoidCallback onDirections;

  @override
  Widget build(BuildContext context) {
    if (isLoading || (eligibility == null && errorMessage == null)) {
      return const AppCard(
        showShadow: false,
        child: Row(
          children: [
            AppLoadingIndicator(),
            SizedBox(width: AppSpacing.md),
            Expanded(child: Text('Teslim alanı kontrol ediliyor…')),
          ],
        ),
      );
    }
    if (errorMessage != null) {
      return AppCard(
        showShadow: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Teslim konumu doğrulanamadı'),
            const SizedBox(height: AppSpacing.xs),
            Text(
              errorMessage!,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Tekrar Dene'),
            ),
          ],
        ),
      );
    }
    final value = eligibility!;
    final allowed = value.allowed;
    final distance = value.distanceToNearestZoneMeters.isFinite
        ? value.distanceToNearestZoneMeters.round()
        : 0;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: allowed ? AppColors.accentLight : AppColors.errorLight,
        borderRadius: AppRadius.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                allowed
                    ? Icons.location_on_rounded
                    : Icons.wrong_location_rounded,
                color: allowed ? AppColors.accent : AppColors.error,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  allowed
                      ? '${value.zone!.name} teslim alanındasınız'
                      : 'Kiralamayı bu konumda bitiremezsiniz',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
          ),
          if (!allowed) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'En yakın alan: ${value.nearestZone?.name ?? 'CarGo teslim alanı'} • $distance m',
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton.secondary(
              label: 'Teslim Noktasına Git',
              leadingIcon: Icons.directions_outlined,
              onPressed: onDirections,
            ),
          ],
        ],
      ),
    );
  }
}

class _ChecklistTile extends StatelessWidget {
  const _ChecklistTile({
    required this.title,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: AppCard(
        padding: EdgeInsets.zero,
        showShadow: false,
        onTap: () => onChanged(!value),
        semanticLabel: title,
        child: CheckboxListTile(
          value: value,
          onChanged: (next) => onChanged(next ?? false),
          controlAffinity: ListTileControlAffinity.trailing,
          secondary: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: value ? AppColors.accentLight : AppColors.surfaceMuted,
              borderRadius: AppRadius.card,
            ),
            child: Icon(
              icon,
              size: 21,
              color: value ? AppColors.accent : AppColors.textPrimary,
            ),
          ),
          title: Text(title),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xxs,
          ),
        ),
      ),
    );
  }
}

class _DamageQuestion extends StatelessWidget {
  const _DamageQuestion({required this.value, required this.onChanged});

  final bool? value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: value == null
                      ? AppColors.surfaceMuted
                      : value == true
                      ? AppColors.warningLight
                      : AppColors.accentLight,
                  borderRadius: AppRadius.card,
                ),
                child: Icon(
                  Icons.car_crash_outlined,
                  size: 21,
                  color: value == true
                      ? AppColors.warning
                      : value == false
                      ? AppColors.accent
                      : AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Yeni hasar var mı?',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const SizedBox(
                    width: double.infinity,
                    child: Text('Hayır', textAlign: TextAlign.center),
                  ),
                  selected: value == false,
                  onSelected: (_) => onChanged(false),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: ChoiceChip(
                  label: const SizedBox(
                    width: double.infinity,
                    child: Text('Evet', textAlign: TextAlign.center),
                  ),
                  selected: value == true,
                  onSelected: (_) => onChanged(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({
    required this.label,
    required this.isAdded,
    required this.onTap,
  });

  final String label;
  final bool isAdded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$label teslim fotoğrafı ${isAdded ? 'eklendi' : 'ekle'}',
      child: Material(
        color: isAdded ? AppColors.accentLight : AppColors.surface,
        borderRadius: AppRadius.card,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.card,
          child: Container(
            height: 136,
            decoration: BoxDecoration(
              borderRadius: AppRadius.card,
              border: Border.all(
                color: isAdded ? AppColors.accent : AppColors.border,
                width: isAdded ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isAdded
                      ? Icons.check_circle_rounded
                      : Icons.add_a_photo_outlined,
                  color: isAdded ? AppColors.accent : AppColors.textSecondary,
                  size: 30,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  isAdded ? '$label fotoğraf eklendi' : '$label fotoğraf ekle',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
                if (isAdded) ...[
                  const SizedBox(height: AppSpacing.xxs),
                  Text(
                    'Değiştirmek için dokun',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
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

class _EndRentalSkeleton extends StatelessWidget {
  const _EndRentalSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: const [
        AppSkeleton(height: 94),
        SizedBox(height: AppSpacing.xl),
        AppSkeleton(height: 24, width: 160),
        SizedBox(height: AppSpacing.sm),
        AppSkeleton(height: 76),
        SizedBox(height: AppSpacing.sm),
        AppSkeleton(height: 76),
        SizedBox(height: AppSpacing.sm),
        AppSkeleton(height: 76),
      ],
    );
  }
}
