import 'dart:async';

import 'package:cargo_mobile/core/constants/constants.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/features/booking/booking_formatters.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class ActiveRentalScreen extends ConsumerStatefulWidget {
  const ActiveRentalScreen({super.key});

  @override
  ConsumerState<ActiveRentalScreen> createState() => _ActiveRentalScreenState();
}

class _ActiveRentalScreenState extends ConsumerState<ActiveRentalScreen> {
  DateTime _now = DateTime.now();
  Timer? _timer;
  bool _vehicleCommandRunning = false;
  bool _extending = false;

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rentalAsync = ref.watch(activeRentalProvider);
    return PopScope(
      canPop: false,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('Aktif Kiralama'),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: AppSpacing.lg),
              child: Center(
                child: AppStatusPill(
                  label: 'Aktif',
                  tone: AppStatusTone.success,
                  compact: true,
                  icon: Icons.circle,
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: rentalAsync.when(
            loading: () => const _ActiveRentalSkeleton(),
            error: (_, _) => AppErrorState(
              title: 'Kiralama bilgisi yüklenemedi',
              message: 'Aktif kiralama durumunu yeniden kontrol edin.',
              onRetry: () => ref.invalidate(activeRentalProvider),
            ),
            data: (rental) {
              if (rental == null) {
                return AppEmptyState(
                  title: 'Aktif kiralama bulunmuyor',
                  message: 'Yeni bir araç seçmek için haritaya dönebilirsiniz.',
                  icon: Icons.key_off_outlined,
                  actionLabel: 'Haritaya Dön',
                  onAction: () => context.go('/map'),
                );
              }
              final vehicleAsync = ref.watch(
                vehicleByIdProvider(rental.vehicleId),
              );
              final vehicle = vehicleAsync.valueOrNull;
              final remaining = rental.scheduledEndAt.isAfter(_now)
                  ? rental.scheduledEndAt.difference(_now)
                  : Duration.zero;
              final elapsed = _now.isAfter(rental.billingStartedAt)
                  ? _now.difference(rental.billingStartedAt)
                  : Duration.zero;
              return _ActiveRentalContent(
                rental: rental,
                vehicle: vehicle,
                remaining: remaining,
                elapsed: elapsed,
                vehicleCommandRunning: _vehicleCommandRunning,
                extending: _extending,
                onFindVehicle: () => context.go('/map'),
                onDirections: () => _openDirections(vehicle),
                onUnlock: () => _sendVehicleCommand(rental, unlock: true),
                onLock: () => _sendVehicleCommand(rental, unlock: false),
                onExtend: () => _showExtensionOptions(rental),
                onSupport: _showSupport,
                onEmergency: _showEmergency,
                onDamage: () => _showDamageReport(rental),
                onEndRental: () => context.push('/rental/end'),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _openDirections(Vehicle? vehicle) async {
    if (vehicle == null) {
      _showActionMessage('Araç konumu henüz yüklenemedi.');
      return;
    }
    HapticFeedback.selectionClick();
    final opened = await ref
        .read(directionsProvider)
        .openExternalDirections(
          destination: vehicle.position,
          label: vehicle.displayName,
        );
    if (mounted && !opened) {
      _showActionMessage('Yol tarifi uygulaması şu anda açılamadı.');
    }
  }

  Future<void> _sendVehicleCommand(
    Rental rental, {
    required bool unlock,
  }) async {
    if (_vehicleCommandRunning) return;
    setState(() => _vehicleCommandRunning = true);
    HapticFeedback.mediumImpact();
    try {
      final access = ref.read(vehicleAccessServiceProvider);
      if (unlock) {
        await access.unlockVehicle(rental.vehicleId);
      } else {
        await access.lockVehicle(rental.vehicleId);
      }
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      _showActionMessage(unlock ? 'Araç açıldı.' : 'Araç kilitlendi.');
    } on DataException catch (error) {
      if (mounted) _showActionMessage(error.message);
    } finally {
      if (mounted) setState(() => _vehicleCommandRunning = false);
    }
  }

  Future<void> _showExtensionOptions(Rental rental) async {
    final config = await ref
        .read(rentalEngineConfigRepositoryProvider)
        .getConfig();
    if (!mounted) return;
    final minutes = await showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.disabled,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'Kiralamayı Uzat',
              style: Theme.of(sheetContext).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Sonraki rezervasyon ve bakım blokları onaydan önce kontrol edilir.',
              style: Theme.of(
                sheetContext,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final option in config.extensionOptionsMinutes)
                  ActionChip(
                    label: Text(_extensionLabel(option)),
                    onPressed: () => Navigator.of(sheetContext).pop(option),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
    if (minutes == null || !mounted) return;
    setState(() => _extending = true);
    try {
      final extension = await ref
          .read(rentalRepositoryProvider)
          .extendRental(rental.id, Duration(minutes: minutes));
      ref.invalidate(activeRentalProvider);
      if (!mounted) return;
      HapticFeedback.heavyImpact();
      _showActionMessage(
        'Kiralama ${_extensionLabel(minutes)} uzatıldı. Yeni bitiş: '
        '${TimeOfDay.fromDateTime(extension.newEndAt).format(context)}',
      );
    } on DataException catch (error) {
      if (mounted) _showActionMessage(error.message);
    } finally {
      if (mounted) setState(() => _extending = false);
    }
  }

  String _extensionLabel(int minutes) {
    if (minutes < 60) return '+$minutes dk';
    return '+${minutes ~/ 60} saat';
  }

  void _showActionMessage(String message) {
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showSupport() {
    return _showContactSheet(
      title: 'CarGo Destek',
      message: 'Aktif kiralama ekibimiz 7/24 yanınızda.',
      icon: Icons.support_agent_rounded,
      primaryLabel: 'Canlı Desteği Başlat',
      onPrimary: () => _showActionMessage('Demo destek oturumu başlatıldı.'),
    );
  }

  Future<void> _showEmergency() {
    return _showContactSheet(
      title: 'Kaza / Acil Durum',
      message: 'Önce güvenli bir konuma geçin. Yaralanma varsa 112’yi arayın.',
      icon: Icons.emergency_rounded,
      primaryLabel: 'CarGo Acil Desteği',
      onPrimary: () => _showActionMessage('Demo acil destek kaydı açıldı.'),
    );
  }

  Future<void> _showContactSheet({
    required String title,
    required String message,
    required IconData icon,
    required String primaryLabel,
    required VoidCallback onPrimary,
  }) {
    HapticFeedback.selectionClick();
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 44, color: AppColors.primary),
            const SizedBox(height: AppSpacing.md),
            Text(title, style: Theme.of(sheetContext).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(
                sheetContext,
              ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppSpacing.xl),
            AppButton.primary(
              label: primaryLabel,
              onPressed: () {
                Navigator.of(sheetContext).pop();
                onPrimary();
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            AppButton.secondary(
              label: '112 Acil Çağrı',
              leadingIcon: Icons.phone_outlined,
              onPressed: () {
                Navigator.of(sheetContext).pop();
                _showActionMessage(
                  'Telefon araması demo modunda simüle edildi.',
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDamageReport(Rental rental) async {
    HapticFeedback.selectionClick();
    final controller = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.car_crash_outlined, color: AppColors.warning),
        title: const Text('Hasar Bildir'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Açıklama',
            hintText: 'Örn. Sağ arka kapıda yeni çizik…',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('İptal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Fotoğraf Ekle ve Bildir'),
          ),
        ],
      ),
    );
    if (submitted != true || !mounted) {
      controller.dispose();
      return;
    }
    final description = controller.text.trim().isEmpty
        ? 'Aktif kiralama sırasında bildirilen hasar'
        : controller.text.trim();
    controller.dispose();
    try {
      await ref
          .read(damageRepositoryProvider)
          .reportDamage(
            DamageReportDraft(
              vehicleId: rental.vehicleId,
              rentalId: rental.id,
              area: VehicleDamageArea.other,
              description: description,
              photoPaths: <String>[
                'mock://rental/${rental.id}/active-damage.jpg',
              ],
              observedAt: DateTime.now(),
              phase: DamageReportPhase.activeRental,
            ),
          );
      if (mounted) {
        HapticFeedback.mediumImpact();
        _showActionMessage('Hasar bildirimi incelemeye gönderildi.');
      }
    } on DataException catch (error) {
      if (mounted) _showActionMessage(error.message);
    }
  }
}

class _ActiveRentalContent extends StatelessWidget {
  const _ActiveRentalContent({
    required this.rental,
    required this.vehicle,
    required this.remaining,
    required this.elapsed,
    required this.vehicleCommandRunning,
    required this.extending,
    required this.onFindVehicle,
    required this.onDirections,
    required this.onUnlock,
    required this.onLock,
    required this.onExtend,
    required this.onSupport,
    required this.onEmergency,
    required this.onDamage,
    required this.onEndRental,
  });

  final Rental rental;
  final Vehicle? vehicle;
  final Duration remaining;
  final Duration elapsed;
  final bool vehicleCommandRunning;
  final bool extending;
  final VoidCallback onFindVehicle;
  final VoidCallback onDirections;
  final VoidCallback onUnlock;
  final VoidCallback onLock;
  final VoidCallback onExtend;
  final VoidCallback onSupport;
  final VoidCallback onEmergency;
  final VoidCallback onDamage;
  final VoidCallback onEndRental;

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
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            borderRadius: AppRadius.cardLarge,
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (vehicle != null)
                SizedBox(
                  height: 150,
                  width: double.infinity,
                  child: Image.asset(
                    vehicle!.imageGallery.front,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const ColoredBox(
                      color: AppColors.primary,
                      child: Icon(
                        Icons.directions_car_rounded,
                        color: Colors.white54,
                        size: 54,
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vehicle?.displayName ?? 'CarGo Aracı',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(color: AppColors.surface),
                    ),
                    const SizedBox(height: AppSpacing.xxs),
                    Text(
                      '${vehicle?.plate ?? 'Plaka yükleniyor'}'
                      '${vehicle == null ? '' : ' • Yakıt %${vehicle!.fuelLevel}'}',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white70,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Row(
                      children: [
                        Expanded(
                          child: _TimeMetric(
                            label: 'Geçen süre',
                            value: formatClock(elapsed),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: _TimeMetric(
                            label: 'Kalan süre',
                            value: formatClock(remaining),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .08),
                        borderRadius: AppRadius.card,
                      ),
                      child: Row(
                        children: [
                          Text(
                            'Tahmini toplam',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: Colors.white70),
                          ),
                          const Spacer(),
                          Text(
                            formatTry(rental.usagePrice),
                            style: Theme.of(context).textTheme.titleMedium
                                ?.copyWith(color: AppColors.surface),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text('Hızlı işlemler', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        GridView.count(
          crossAxisCount: 2,
          childAspectRatio: 1.42,
          crossAxisSpacing: AppSpacing.sm,
          mainAxisSpacing: AppSpacing.sm,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _RentalAction(
              icon: Icons.my_location_rounded,
              label: 'Aracı Bul',
              onTap: onFindVehicle,
            ),
            _RentalAction(
              icon: Icons.directions_outlined,
              label: 'Yol Tarifi',
              onTap: onDirections,
            ),
            _RentalAction(
              icon: Icons.lock_open_rounded,
              label: vehicleCommandRunning ? 'İşleniyor' : 'Aracı Aç',
              onTap: onUnlock,
            ),
            _RentalAction(
              icon: Icons.lock_outline_rounded,
              label: vehicleCommandRunning ? 'İşleniyor' : 'Aracı Kilitle',
              onTap: onLock,
            ),
            _RentalAction(
              icon: Icons.more_time_rounded,
              label: extending ? 'Kontrol ediliyor' : 'Kiralamayı Uzat',
              onTap: onExtend,
            ),
            _RentalAction(
              icon: Icons.car_crash_outlined,
              label: 'Hasar Bildir',
              onTap: onDamage,
            ),
            _RentalAction(
              icon: Icons.support_agent_rounded,
              label: 'Destek',
              onTap: onSupport,
            ),
            _RentalAction(
              icon: Icons.emergency_outlined,
              label: 'Kaza / Acil',
              onTap: onEmergency,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        AppButton.danger(
          key: const ValueKey('end-rental-button'),
          label: 'Kiralamayı Bitir',
          leadingIcon: Icons.stop_circle_outlined,
          onPressed: onEndRental,
        ),
      ],
    );
  }
}

class _TimeMetric extends StatelessWidget {
  const _TimeMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: Colors.white60),
        ),
        const SizedBox(height: AppSpacing.xs),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: AppColors.surface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _RentalAction extends StatelessWidget {
  const _RentalAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      showShadow: false,
      semanticLabel: label,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: AppRadius.card,
            ),
            child: Icon(icon, size: 21),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActiveRentalSkeleton extends StatelessWidget {
  const _ActiveRentalSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: const [
        AppSkeleton(height: 430),
        SizedBox(height: AppSpacing.xl),
        AppSkeleton(height: 24, width: 150),
        SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            Expanded(child: AppSkeleton(height: 94)),
            SizedBox(width: AppSpacing.sm),
            Expanded(child: AppSkeleton(height: 94)),
          ],
        ),
      ],
    );
  }
}
