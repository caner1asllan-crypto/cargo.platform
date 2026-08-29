import 'package:cargo_mobile/core/constants/app_colors.dart';
import 'package:cargo_mobile/core/constants/app_dimensions.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:flutter/material.dart';

import 'support_detail_sheet.dart';

/// Standalone support hub, ready to be mounted at `/support` when needed.
class SupportCenterScreen extends StatelessWidget {
  const SupportCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Yardım Merkezi')),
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
              AppCard(
                backgroundColor: AppColors.primary,
                showBorder: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Icon(
                      Icons.support_agent_rounded,
                      color: AppColors.accent,
                      size: 30,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Yolculuğun boyunca yanındayız',
                      style: Theme.of(
                        context,
                      ).textTheme.titleLarge?.copyWith(color: Colors.white),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Demo destek merkezi sık karşılaşılan konular için çalışan bilgi akışları sunar.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.68),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xxl),
              const AppSectionHeader(title: 'Nasıl yardımcı olabiliriz?'),
              const SizedBox(height: AppSpacing.sm),
              AppCard(
                padding: EdgeInsets.zero,
                showShadow: false,
                child: Column(
                  children: <Widget>[
                    _SupportTile(
                      icon: Icons.key_outlined,
                      title: 'Araç erişimi',
                      subtitle: 'Aracı açma ve bağlantı sorunları',
                      onTap: () => showSupportDetailSheet(
                        context: context,
                        title: 'Araç erişimi',
                        description:
                            'Aracın yanında olduğunuzdan ve internet bağlantınızın açık olduğundan emin olun.',
                        icon: Icons.key_outlined,
                        details: const <String>[
                          'Bluetooth ve konum izinlerini kontrol edin.',
                          'Araç durumunun “Hazır” olduğunu doğrulayın.',
                          'Bağlantı kurulmazsa birkaç saniye sonra tekrar deneyin.',
                        ],
                      ),
                    ),
                    const Divider(height: 1, indent: 68),
                    _SupportTile(
                      icon: Icons.credit_card_outlined,
                      title: 'Ödeme ve iadeler',
                      subtitle: 'Provizyon, ödeme ve kredi işlemleri',
                      onTap: () => showSupportDetailSheet(
                        context: context,
                        title: 'Ödeme ve iadeler',
                        description:
                            'Demo sürümünde gerçek kart tahsilatı veya banka provizyonu yapılmaz.',
                        icon: Icons.credit_card_outlined,
                        details: const <String>[
                          'Ödeme sonucu Demo Mode üzerinden değiştirilebilir.',
                          'Başarılı işlemler cüzdan geçmişinde görüntülenir.',
                          'Gerçek ödeme altyapısı sonraki entegrasyon fazına hazırdır.',
                        ],
                      ),
                    ),
                    const Divider(height: 1, indent: 68),
                    _SupportTile(
                      icon: Icons.verified_user_outlined,
                      title: 'Sürücü doğrulaması',
                      subtitle: 'Kimlik, ehliyet ve adres adımları',
                      onTap: () => showSupportDetailSheet(
                        context: context,
                        title: 'Sürücü doğrulaması',
                        description:
                            'Araç kiralamadan önce gerekli doğrulamaların tamamlanması gerekir.',
                        icon: Icons.verified_user_outlined,
                        details: const <String>[
                          'Telefon, kimlik ve ehliyet bilgileriniz kontrol edilir.',
                          'Bekleyen adımlar Güven Merkezi’nde görünür.',
                          'İnceleme sonucu uygulama içinden bildirilir.',
                        ],
                      ),
                    ),
                    const Divider(height: 1, indent: 68),
                    _SupportTile(
                      icon: Icons.car_crash_outlined,
                      title: 'Hasar ve acil durum',
                      subtitle: 'Güvenli duruş ve bildirim adımları',
                      onTap: () => showSupportDetailSheet(
                        context: context,
                        title: 'Hasar ve acil durum',
                        description:
                            'Önce güvenliğinizi sağlayın; acil bir durumda 112’yi arayın.',
                        icon: Icons.car_crash_outlined,
                        details: const <String>[
                          'Aracı güvenli bir konumda durdurun.',
                          'Yeni hasarı fotoğraflarla kayıt altına alın.',
                          'CarGo desteğe rezervasyon bilgisiyle ulaşın.',
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SupportTile extends StatelessWidget {
  const _SupportTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      minTileHeight: 74,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      leading: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surfaceMuted,
          shape: BoxShape.circle,
        ),
        child: SizedBox.square(
          dimension: 42,
          child: Icon(icon, size: 20, color: AppColors.primary),
        ),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}
