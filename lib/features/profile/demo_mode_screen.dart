import 'package:cargo_mobile/core/constants/app_colors.dart';
import 'package:cargo_mobile/core/constants/app_dimensions.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/data/mock/mock_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Hidden presentation controls. The profile avatar is the only UI entrypoint.
class DemoModeScreen extends ConsumerWidget {
  const DemoModeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(demoControllerProvider);
    final notifier = ref.read(demoControllerProvider.notifier);
    final vehiclesAvailable = _vehiclesAreAvailable(settings);

    return Scaffold(
      appBar: AppBar(title: const Text('Demo Mode')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.huge,
            ),
            children: <Widget>[
              const _DemoNotice(),
              const SizedBox(height: AppSpacing.xxl),
              const AppSectionHeader(
                title: 'Kullanıcı Senaryosu',
                subtitle: 'Rezervasyon uygunluğunu anında değiştirin',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: EdgeInsets.zero,
                showShadow: false,
                child: _DemoSwitch(
                  icon: Icons.verified_user_outlined,
                  title: 'Onaylı sürücü',
                  subtitle: settings.userIsVerified
                      ? 'Kullanıcı rezervasyona devam edebilir.'
                      : 'Rezervasyonda doğrulama engeli gösterilir.',
                  value: settings.userIsVerified,
                  onChanged: (value) {
                    HapticFeedback.selectionClick();
                    notifier.setUserVerified(value);
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              const AppSectionHeader(
                title: 'Servis Sonuçları',
                subtitle: 'Başarılı ve hatalı durumları güvenle simüle edin',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: EdgeInsets.zero,
                showShadow: false,
                child: Column(
                  children: <Widget>[
                    _DemoSwitch(
                      icon: Icons.credit_card_off_outlined,
                      title: 'Ödeme başarısız',
                      subtitle: settings.paymentSucceeds
                          ? 'Mock ödeme başarıyla sonuçlanır.'
                          : 'Ödeme hata ekranı gösterilir.',
                      value: !settings.paymentSucceeds,
                      isFailure: true,
                      onChanged: (value) {
                        HapticFeedback.selectionClick();
                        notifier.setPaymentSucceeds(!value);
                      },
                    ),
                    const Divider(height: 1, indent: 64),
                    _DemoSwitch(
                      icon: Icons.key_off_outlined,
                      title: 'Araç erişimi başarısız',
                      subtitle: settings.unlockSucceeds
                          ? 'Mock araç kilidi açılabilir.'
                          : 'Bağlantı hatası ve tekrar dene durumu gösterilir.',
                      value: !settings.unlockSucceeds,
                      isFailure: true,
                      onChanged: (value) {
                        HapticFeedback.selectionClick();
                        notifier.setUnlockSucceeds(!value);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              const AppSectionHeader(
                title: 'Araç Ağı',
                subtitle: 'Haritanın boş ve dolu durumlarını test edin',
              ),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: EdgeInsets.zero,
                showShadow: false,
                child: _DemoSwitch(
                  icon: Icons.directions_car_outlined,
                  title: 'Araçlar müsait',
                  subtitle: vehiclesAvailable
                      ? '15 demo araç haritada gösterilebilir.'
                      : 'Araçlar çevrimdışı; boş durum gösterilir.',
                  value: vehiclesAvailable,
                  onChanged: (value) {
                    HapticFeedback.selectionClick();
                    for (final vehicle in MockData.vehicles) {
                      notifier.setVehicleStatus(
                        vehicle.id,
                        value ? null : VehicleStatus.offline,
                      );
                    }
                  },
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              _ScenarioSummary(
                verified: settings.userIsVerified,
                paymentSucceeds: settings.paymentSucceeds,
                unlockSucceeds: settings.unlockSucceeds,
                vehiclesAvailable: vehiclesAvailable,
              ),
              const SizedBox(height: AppSpacing.xl),
              AppButton.secondary(
                label: 'Demo Ayarlarını Sıfırla',
                leadingIcon: Icons.restart_alt_rounded,
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  notifier.reset();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Demo ayarları başlangıç durumuna döndü.'),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool _vehiclesAreAvailable(DemoSettings settings) {
    if (settings.vehicleStatusOverrides.isEmpty) return true;
    return MockData.vehicles.any((vehicle) {
      final override = settings.vehicleStatusOverrides[vehicle.id];
      return (override ?? vehicle.status) == VehicleStatus.available;
    });
  }
}

class _DemoNotice extends StatelessWidget {
  const _DemoNotice();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      backgroundColor: AppColors.primary,
      showBorder: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const DecoratedBox(
            decoration: BoxDecoration(
              color: Color(0x2418B981),
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(
              dimension: 48,
              child: Icon(
                Icons.science_outlined,
                color: AppColors.accent,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Sunum Kontrolleri',
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Bu ekran yalnızca gizli demo erişiminden açılır. Değişiklikler mock repository katmanına uygulanır.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.68),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoSwitch extends StatelessWidget {
  const _DemoSwitch({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    this.isFailure = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool isFailure;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      contentPadding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.xs,
      ),
      secondary: DecoratedBox(
        decoration: BoxDecoration(
          color: isFailure && value
              ? AppColors.errorLight
              : value
              ? AppColors.accentLight
              : AppColors.surfaceMuted,
          shape: BoxShape.circle,
        ),
        child: SizedBox.square(
          dimension: 42,
          child: Icon(
            icon,
            size: 20,
            color: isFailure && value
                ? AppColors.error
                : value
                ? AppColors.accentPressed
                : AppColors.textSecondary,
          ),
        ),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      value: value,
      activeTrackColor: isFailure ? AppColors.error : AppColors.accent,
      onChanged: onChanged,
    );
  }
}

class _ScenarioSummary extends StatelessWidget {
  const _ScenarioSummary({
    required this.verified,
    required this.paymentSucceeds,
    required this.unlockSucceeds,
    required this.vehiclesAvailable,
  });

  final bool verified;
  final bool paymentSucceeds;
  final bool unlockSucceeds;
  final bool vehiclesAvailable;

  @override
  Widget build(BuildContext context) {
    final ready =
        verified && paymentSucceeds && unlockSucceeds && vehiclesAvailable;

    return AppCard(
      backgroundColor: ready ? AppColors.accentLight : AppColors.warningLight,
      showBorder: false,
      showShadow: false,
      child: Row(
        children: <Widget>[
          Icon(
            ready ? Icons.rocket_launch_outlined : Icons.tune_rounded,
            color: ready ? AppColors.accentPressed : AppColors.warning,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  ready ? 'Uçtan uca akış hazır' : 'Alternatif senaryo etkin',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  ready
                      ? 'Rezervasyon, ödeme ve araç erişimi başarıyla tamamlanabilir.'
                      : 'Uygulama seçili hata veya engel durumunu gösterecek.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
