import 'package:cargo_mobile/app/app_config.dart';
import 'package:cargo_mobile/core/constants/app_colors.dart';
import 'package:cargo_mobile/core/constants/app_dimensions.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/features/support/support_detail_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Customer account, verification status and all product/support entry points.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final demoSettings = ref.watch(demoControllerProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: user.when(
        loading: () => const _ProfileLoading(),
        error: (error, stackTrace) => AppErrorState(
          title: 'Profil yüklenemedi',
          message: 'Hesap bilgilerinizi almak için yeniden deneyin.',
          onRetry: () => ref.invalidate(currentUserProvider),
        ),
        data: (profile) => profile == null
            ? AppEmptyState(
                icon: Icons.person_outline_rounded,
                title: 'Oturum açmanız gerekiyor',
                message:
                    'Profilinize erişmek için telefon numaranızla devam edin.',
                actionLabel: 'Devam Et',
                onAction: () => context.go('/welcome'),
              )
            : _ProfileContent(
                user: profile,
                isVerified: demoSettings.userIsVerified,
              ),
      ),
    );
  }
}

class _ProfileContent extends ConsumerWidget {
  const _ProfileContent({required this.user, required this.isVerified});

  final UserProfile user;
  final bool isVerified;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Center(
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
            _ProfileHero(
              user: user,
              isVerified: isVerified,
              onAvatarLongPress: AppConfig.demoMode
                  ? () => context.push('/demo')
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            _VerificationOverview(
              isVerified: isVerified,
              onTap: () => context.push('/verification'),
            ),
            const SizedBox(height: AppSpacing.xxl),
            _ProfileSection(
              title: 'Hesabım',
              items: <_ProfileItem>[
                _ProfileItem(
                  icon: Icons.person_outline_rounded,
                  title: 'Kişisel Bilgiler',
                  onTap: () => _showPersonalInformation(context, user),
                ),
                _ProfileItem(
                  icon: Icons.verified_user_outlined,
                  title: 'Güven Merkezi',
                  trailingLabel: isVerified ? 'Tamamlandı' : '72%',
                  trailingTone: isVerified
                      ? AppStatusTone.success
                      : AppStatusTone.warning,
                  onTap: () => context.push('/verification'),
                ),
                _ProfileItem(
                  icon: Icons.badge_outlined,
                  title: 'Ehliyet',
                  trailingLabel: 'Doğrulandı',
                  trailingTone: AppStatusTone.success,
                  onTap: () => showSupportDetailSheet(
                    context: context,
                    title: 'Ehliyet Bilgileri',
                    description:
                        'Sürücü belgeniz demo doğrulama sistemi tarafından onaylandı.',
                    icon: Icons.badge_outlined,
                    details: const <String>[
                      'Belge durumu: Doğrulandı',
                      'Sınıf: B',
                      'Güncel belge kontrolü gerçek KYC sağlayıcısına bağlanmaya hazırdır.',
                    ],
                  ),
                ),
                _ProfileItem(
                  icon: Icons.credit_card_outlined,
                  title: 'Ödeme Yöntemleri',
                  trailingLabel: '•••• 4242',
                  onTap: () => context.go('/wallet'),
                ),
                _ProfileItem(
                  icon: Icons.home_outlined,
                  title: 'Adres',
                  trailingLabel: isVerified ? 'Doğrulandı' : 'Bekliyor',
                  trailingTone: isVerified
                      ? AppStatusTone.success
                      : AppStatusTone.warning,
                  onTap: () => showSupportDetailSheet(
                    context: context,
                    title: 'Adres Bilgileri',
                    description: isVerified
                        ? 'Adres doğrulamanız tamamlandı.'
                        : 'Rezervasyon yapabilmek için adres adımını tamamlayın.',
                    icon: Icons.home_outlined,
                    details: <String>[
                      'İl: Van',
                      if (!isVerified)
                        'Bekleyen doğrulama adımı Güven Merkezi’nden tamamlanabilir.',
                      'Adres verileri yalnızca doğrulama amacıyla kullanılır.',
                    ],
                    actionLabel: isVerified ? null : 'Güven Merkezi’ne Git',
                    onAction: isVerified
                        ? null
                        : () => context.push('/verification'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
            _ProfileSection(
              title: 'CarGo',
              items: <_ProfileItem>[
                _ProfileItem(
                  icon: Icons.favorite_border_rounded,
                  title: 'Favoriler',
                  trailingLabel: '${user.favoriteVehicleIds.length}',
                  onTap: () => context.push('/favorites'),
                ),
                _ProfileItem(
                  icon: Icons.notifications_none_rounded,
                  title: 'Bildirimler',
                  onTap: () => showSupportDetailSheet(
                    context: context,
                    title: 'Bildirimler',
                    description:
                        'Rezervasyon, doğrulama ve kampanya bildirimlerinizi yönetin.',
                    icon: Icons.notifications_none_rounded,
                    details: const <String>[
                      'Rezervasyon hatırlatmaları açık',
                      'Güvenlik bildirimleri açık',
                      'Kampanya bildirimleri açık',
                    ],
                  ),
                ),
                _ProfileItem(
                  icon: Icons.local_offer_outlined,
                  title: 'Kampanyalar',
                  onTap: () => showSupportDetailSheet(
                    context: context,
                    title: 'Kampanyalar',
                    description: 'Van’a özel fırsatlar yakında burada.',
                    icon: Icons.local_offer_outlined,
                    details: const <String>[
                      'İlk kiralamaya özel demo kredi',
                      'Uzun süreli paketlerde avantajlı fiyatlar',
                      'Yeni kampanyalar uygulama içinden duyurulur',
                    ],
                  ),
                ),
                _ProfileItem(
                  icon: Icons.ios_share_outlined,
                  title: 'Davet Et',
                  onTap: () => _showInviteSheet(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
            _ProfileSection(
              title: 'Destek',
              items: <_ProfileItem>[
                _ProfileItem(
                  icon: Icons.help_outline_rounded,
                  title: 'Yardım Merkezi',
                  onTap: () => _showHelpCenter(context),
                ),
                _ProfileItem(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: 'Canlı Destek',
                  trailingLabel: 'Çevrimiçi',
                  trailingTone: AppStatusTone.success,
                  onTap: () => showSupportDetailSheet(
                    context: context,
                    title: 'Canlı Destek',
                    description:
                        'Demo destek ekibi, yolculukla ilgili konularda yanınızda.',
                    icon: Icons.support_agent_rounded,
                    details: const <String>[
                      'Ortalama yanıt süresi: 2 dakika',
                      'Rezervasyon bilgilerinizi hazır bulundurun',
                      'Acil durumlarda önce 112’yi arayın',
                    ],
                    actionLabel: 'Görüşmeyi Başlat',
                    onAction: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Demo canlı destek görüşmesi başlatıldı.',
                        ),
                      ),
                    ),
                  ),
                ),
                _ProfileItem(
                  icon: Icons.report_problem_outlined,
                  title: 'Sorun Bildir',
                  onTap: () => _showIssueReport(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
            _ProfileSection(
              title: 'Yasal',
              items: <_ProfileItem>[
                _ProfileItem(
                  icon: Icons.description_outlined,
                  title: 'Kullanım Koşulları',
                  onTap: () => _showLegalDetail(
                    context,
                    title: 'Kullanım Koşulları',
                    description:
                        'CarGo demo uygulamasının kullanım ve rezervasyon esasları.',
                  ),
                ),
                _ProfileItem(
                  icon: Icons.lock_outline_rounded,
                  title: 'Gizlilik',
                  onTap: () => _showLegalDetail(
                    context,
                    title: 'Gizlilik Politikası',
                    description:
                        'Hesap ve kullanım verilerinizin nasıl korunduğuna ilişkin özet.',
                  ),
                ),
                _ProfileItem(
                  icon: Icons.shield_outlined,
                  title: 'KVKK',
                  onTap: () => _showLegalDetail(
                    context,
                    title: 'KVKK Aydınlatma Metni',
                    description:
                        'Kişisel verilerin işlenmesi ve haklarınıza ilişkin demo bilgilendirme.',
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
            _ProfileSection(
              title: 'Hesap',
              items: <_ProfileItem>[
                _ProfileItem(
                  icon: Icons.logout_rounded,
                  title: 'Çıkış Yap',
                  onTap: () => _confirmSignOut(context, ref),
                ),
                _ProfileItem(
                  icon: Icons.delete_outline_rounded,
                  title: 'Hesabı Sil',
                  isDestructive: true,
                  onTap: () => _confirmAccountDeletion(context),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            Text(
              'CarGo V1 • Demo sürümü',
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero({
    required this.user,
    required this.isVerified,
    required this.onAvatarLongPress,
  });

  final UserProfile user;
  final bool isVerified;
  final VoidCallback? onAvatarLongPress;

  @override
  Widget build(BuildContext context) {
    final initials = user.fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return AppCard(
      child: Row(
        children: <Widget>[
          Tooltip(
            message: 'Profil fotoğrafı',
            child: InkWell(
              onLongPress: onAvatarLongPress,
              customBorder: const CircleBorder(),
              child: Semantics(
                image: true,
                label: 'Caner Aslan profil fotoğrafı',
                child: CircleAvatar(
                  radius: 34,
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  child: Text(
                    initials,
                    style: Theme.of(
                      context,
                    ).textTheme.titleLarge?.copyWith(color: Colors.white),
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
                Text(
                  user.fullName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  user.phone,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppStatusPill(
                  label: isVerified ? 'Onaylı Sürücü' : 'Doğrulama Gerekli',
                  tone: isVerified
                      ? AppStatusTone.success
                      : AppStatusTone.warning,
                  icon: isVerified
                      ? Icons.verified_rounded
                      : Icons.schedule_rounded,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _VerificationOverview extends StatelessWidget {
  const _VerificationOverview({required this.isVerified, required this.onTap});

  final bool isVerified;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final progress = isVerified ? 1.0 : 0.72;

    return AppCard(
      onTap: onTap,
      backgroundColor: isVerified
          ? AppColors.accentLight
          : AppColors.warningLight,
      showBorder: false,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  shape: BoxShape.circle,
                ),
                child: SizedBox.square(
                  dimension: 44,
                  child: Icon(
                    isVerified
                        ? Icons.verified_user_rounded
                        : Icons.shield_outlined,
                    color: isVerified
                        ? AppColors.accentPressed
                        : AppColors.warning,
                    size: 22,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Sürücü Doğrulaması',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(
                      isVerified
                          ? 'Tüm gerekli adımlar tamamlandı'
                          : 'Son adımı tamamlayarak kiralamaya başlayın',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                isVerified ? '%100' : '%72',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(Icons.chevron_right_rounded, size: 20),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Semantics(
            label: 'Sürücü doğrulama ilerlemesi',
            value: isVerified ? '%100' : '%72',
            child: ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  color: isVerified ? AppColors.accent : AppColors.warning,
                  backgroundColor: Colors.white.withValues(alpha: 0.7),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.title, required this.items});

  final String title;
  final List<_ProfileItem> items;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AppSectionHeader(
          title: title,
          titleStyle: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        AppCard(
          padding: EdgeInsets.zero,
          showShadow: false,
          child: Column(
            children: <Widget>[
              for (var index = 0; index < items.length; index++) ...<Widget>[
                _ProfileTile(item: items[index]),
                if (index < items.length - 1)
                  const Divider(height: 1, indent: 64),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ProfileItem {
  const _ProfileItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailingLabel,
    this.trailingTone,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? trailingLabel;
  final AppStatusTone? trailingTone;
  final bool isDestructive;
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({required this.item});

  final _ProfileItem item;

  @override
  Widget build(BuildContext context) {
    final foreground = item.isDestructive
        ? AppColors.error
        : AppColors.textPrimary;

    return ListTile(
      minTileHeight: 62,
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      leading: Icon(item.icon, size: 22, color: foreground),
      title: Text(
        item.title,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (item.trailingLabel case final label?) ...<Widget>[
            if (item.trailingTone case final tone?)
              AppStatusPill(label: label, tone: tone, compact: true)
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 92),
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Icon(
            Icons.chevron_right_rounded,
            size: 20,
            color: item.isDestructive
                ? AppColors.error
                : AppColors.textSecondary,
          ),
        ],
      ),
      onTap: item.onTap,
    );
  }
}

class _ProfileLoading extends StatelessWidget {
  const _ProfileLoading();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: const SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: <Widget>[
              AppSkeleton(height: 124),
              SizedBox(height: AppSpacing.md),
              AppSkeleton(height: 132),
              SizedBox(height: AppSpacing.xxl),
              AppSkeleton(height: 310),
              SizedBox(height: AppSpacing.xxl),
              AppSkeleton(height: 248),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _showPersonalInformation(BuildContext context, UserProfile user) =>
    showAppBottomSheet<void>(
      context: context,
      builder: (context) => AppBottomSheet(
        title: 'Kişisel Bilgiler',
        subtitle: 'Hesabınızda kayıtlı temel bilgiler',
        showCloseButton: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _InformationRow(label: 'Ad Soyad', value: user.fullName),
            _InformationRow(label: 'Telefon', value: user.phone),
            _InformationRow(label: 'E-posta', value: user.email),
          ],
        ),
      ),
    );

class _InformationRow extends StatelessWidget {
  const _InformationRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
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
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _showInviteSheet(BuildContext context) => showAppBottomSheet<void>(
  context: context,
  builder: (sheetContext) => AppBottomSheet(
    title: 'Arkadaşını Davet Et',
    subtitle: 'Demo davet kodunu paylaşın.',
    showCloseButton: true,
    footer: AppButton.primary(
      label: 'Kodu Kopyala',
      leadingIcon: Icons.copy_rounded,
      onPressed: () async {
        await Clipboard.setData(const ClipboardData(text: 'CARGOVAN65'));
        if (!sheetContext.mounted) return;
        Navigator.of(sheetContext).pop();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Davet kodu kopyalandı.')));
      },
    ),
    child: AppCard(
      backgroundColor: AppColors.accentLight,
      showBorder: false,
      showShadow: false,
      child: Center(
        child: Text(
          'CARGOVAN65',
          style: Theme.of(
            sheetContext,
          ).textTheme.headlineSmall?.copyWith(letterSpacing: 2),
        ),
      ),
    ),
  ),
);

Future<void> _showHelpCenter(BuildContext context) => showSupportDetailSheet(
  context: context,
  title: 'Yardım Merkezi',
  description: 'En sık sorulan konular için hızlı yanıtlar.',
  icon: Icons.help_outline_rounded,
  details: const <String>[
    'Araç rezervasyonu ve paket seçimi',
    'Sürücü doğrulama adımları',
    'Araç erişimi ve bağlantı sorunları',
    'Ödeme, iade ve CarGo kredisi',
  ],
);

Future<void> _showIssueReport(BuildContext context) => showAppBottomSheet<void>(
  context: context,
  builder: (sheetContext) => AppBottomSheet(
    title: 'Sorun Bildir',
    subtitle: 'Deneyiminizi geliştirmemize yardımcı olun.',
    showCloseButton: true,
    footer: AppButton.primary(
      label: 'Bildirimi Gönder',
      onPressed: () {
        Navigator.of(sheetContext).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bildiriminiz alındı. Teşekkürler.')),
        );
      },
    ),
    child: const SingleChildScrollView(
      child: Column(
        children: <Widget>[
          TextField(
            maxLines: 4,
            decoration: InputDecoration(
              labelText: 'Sorunu açıklayın',
              hintText: 'Neler olduğunu kısaca anlatın…',
              alignLabelWithHint: true,
            ),
          ),
          SizedBox(height: AppSpacing.md),
          TextField(
            decoration: InputDecoration(
              labelText: 'Rezervasyon numarası (isteğe bağlı)',
              prefixIcon: Icon(Icons.tag_rounded),
            ),
          ),
        ],
      ),
    ),
  ),
);

Future<void> _showLegalDetail(
  BuildContext context, {
  required String title,
  required String description,
}) => showSupportDetailSheet(
  context: context,
  title: title,
  description: description,
  icon: Icons.gavel_outlined,
  details: const <String>[
    'Bu metin ürün prototipi için hazırlanmış kısa bir demo özetidir.',
    'Gerçek hizmete geçişte hukuk ve uyum ekiplerince güncellenecektir.',
    'Kişisel veri talepleri için destek kanalları kullanılabilir.',
  ],
);

Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Çıkış yapılsın mı?'),
      content: const Text(
        'Rezervasyonlarınız hesabınızda kalır; dilediğiniz zaman yeniden giriş yapabilirsiniz.',
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Çıkış Yap'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  await ref.read(authRepositoryProvider).signOut();
  if (context.mounted) context.go('/welcome');
}

Future<void> _confirmAccountDeletion(BuildContext context) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      icon: const Icon(Icons.warning_amber_rounded, color: AppColors.error),
      title: const Text('Hesabınızı silmek istiyor musunuz?'),
      content: const Text(
        'Bu demo sürümünde hesap silme işlemi gerçek veri kaybına neden olmaz.',
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Talep Oluştur'),
        ),
      ],
    ),
  );
  if (confirmed == true && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Demo hesap silme talebi oluşturuldu.')),
    );
  }
}
