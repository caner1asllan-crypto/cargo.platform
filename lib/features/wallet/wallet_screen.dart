import 'package:cargo_mobile/core/constants/app_colors.dart';
import 'package:cargo_mobile/core/constants/app_dimensions.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

/// Repository-backed payment methods, credit and transaction history.
class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paymentMethods = ref.watch(paymentMethodsProvider);
    final transactions = ref.watch(paymentTransactionsProvider);
    final walletSummary = ref.watch(walletSummaryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cüzdan'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Cüzdan bilgisi',
            onPressed: () => _showWalletInfo(context),
            icon: const Icon(Icons.info_outline_rounded),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: RefreshIndicator.adaptive(
        color: AppColors.accent,
        onRefresh: () async {
          ref.invalidate(paymentMethodsProvider);
          ref.invalidate(paymentTransactionsProvider);
          ref.invalidate(walletSummaryProvider);
          await Future.wait<Object?>(<Future<Object?>>[
            ref.read(paymentMethodsProvider.future),
            ref.read(paymentTransactionsProvider.future),
            ref.read(walletSummaryProvider.future),
          ]);
        },
        child: Center(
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
                _CreditCard(summary: walletSummary),
                const SizedBox(height: AppSpacing.xxl),
                AppSectionHeader(
                  title: 'Ödeme Yöntemleri',
                  subtitle: 'Güvenli ve hızlı ödeme için kayıtlı yöntemleriniz',
                  trailing: IconButton(
                    tooltip: 'Ödeme yöntemi ekle',
                    onPressed: () => _showAddPaymentMethod(context),
                    icon: const Icon(Icons.add_rounded),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _PaymentMethods(value: paymentMethods),
                const SizedBox(height: AppSpacing.xxl),
                const AppSectionHeader(
                  title: 'Promosyonlar',
                  subtitle: 'Size özel fırsatları cüzdanınıza ekleyin',
                ),
                const SizedBox(height: AppSpacing.sm),
                _PromotionCard(
                  summary: walletSummary,
                  onTap: () => _showPromoSheet(context),
                ),
                const SizedBox(height: AppSpacing.xxl),
                const AppSectionHeader(
                  title: 'Geçmiş İşlemler',
                  subtitle: 'Rezervasyon ve kredi hareketleriniz',
                ),
                const SizedBox(height: AppSpacing.sm),
                _Transactions(value: transactions),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CreditCard extends StatelessWidget {
  const _CreditCard({required this.summary});

  final AsyncValue<WalletSummary> summary;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'CarGo kredisi, 250 Türk lirası',
      child: Container(
        constraints: const BoxConstraints(minHeight: 174),
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          boxShadow: const <BoxShadow>[
            BoxShadow(
              color: Color(0x290B1F2A),
              blurRadius: 28,
              offset: Offset(0, 14),
            ),
          ],
        ),
        child: Stack(
          children: <Widget>[
            const Positioned(
              right: -12,
              bottom: -22,
              child: ExcludeSemantics(
                child: Icon(
                  Icons.directions_car_filled_rounded,
                  size: 126,
                  color: Color(0x1518B981),
                ),
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: const SizedBox.square(
                        dimension: 42,
                        child: Icon(
                          Icons.account_balance_wallet_rounded,
                          color: AppColors.accent,
                          size: 21,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'CarGo Kredisi',
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                summary.when(
                  loading: () => const AppSkeleton(
                    width: 112,
                    height: 42,
                    borderRadius: BorderRadius.all(Radius.circular(8)),
                  ),
                  error: (error, stackTrace) => Text(
                    '—',
                    style: Theme.of(
                      context,
                    ).textTheme.displaySmall?.copyWith(color: Colors.white),
                  ),
                  data: (value) => Text(
                    NumberFormat.currency(
                      locale: 'tr_TR',
                      symbol: '₺',
                      decimalDigits: 0,
                    ).format(value.creditBalance),
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Bir sonraki kiralamanda otomatik kullanılabilir',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.68),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentMethods extends StatelessWidget {
  const _PaymentMethods({required this.value});

  final AsyncValue<List<PaymentMethod>> value;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => const Column(
        children: <Widget>[
          AppSkeleton(height: 78),
          SizedBox(height: AppSpacing.sm),
          AppSkeleton(height: 78),
        ],
      ),
      error: (error, stackTrace) => const _InlineState(
        icon: Icons.credit_card_off_outlined,
        title: 'Ödeme yöntemleri yüklenemedi',
        message: 'Yenilemek için sayfayı aşağı çekin.',
      ),
      data: (methods) {
        if (methods.isEmpty) {
          return const _InlineState(
            icon: Icons.add_card_rounded,
            title: 'Kayıtlı ödeme yöntemi yok',
            message: 'Rezervasyon öncesinde güvenli bir kart ekleyebilirsiniz.',
          );
        }

        return AppCard(
          padding: EdgeInsets.zero,
          showShadow: false,
          child: Column(
            children: <Widget>[
              for (var index = 0; index < methods.length; index++) ...<Widget>[
                _PaymentMethodTile(method: methods[index]),
                if (index < methods.length - 1)
                  const Divider(height: 1, indent: 68),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PaymentMethodTile extends StatelessWidget {
  const _PaymentMethodTile({required this.method});

  final PaymentMethod method;

  @override
  Widget build(BuildContext context) {
    final icon = switch (method.type) {
      PaymentMethodType.card => Icons.credit_card_rounded,
      PaymentMethodType.applePay => Icons.phone_iphone_rounded,
      PaymentMethodType.googlePay => Icons.phone_android_rounded,
    };

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      leading: DecoratedBox(
        decoration: BoxDecoration(
          color: method.isDefault
              ? AppColors.accentLight
              : AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: SizedBox.square(
          dimension: 42,
          child: Icon(
            icon,
            size: 21,
            color: method.isDefault
                ? AppColors.accentPressed
                : AppColors.textSecondary,
          ),
        ),
      ),
      title: Text(
        method.type == PaymentMethodType.card
            ? '${method.brand ?? 'Kart'}  •••• ${method.lastFour ?? ''}'
            : method.displayName,
      ),
      subtitle: Text(
        method.isDefault ? 'Varsayılan ödeme yöntemi' : 'Demo ödeme seçeneği',
      ),
      trailing: method.isDefault
          ? const AppStatusPill(
              label: 'Varsayılan',
              tone: AppStatusTone.success,
              compact: true,
            )
          : const Icon(Icons.chevron_right_rounded),
      onTap: () => _showPaymentMethodDetail(context, method),
    );
  }
}

class _PromotionCard extends StatelessWidget {
  const _PromotionCard({required this.summary, required this.onTap});

  final AsyncValue<WalletSummary> summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      backgroundColor: AppColors.accentLight,
      showShadow: false,
      showBorder: false,
      child: Row(
        children: <Widget>[
          const DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(
              dimension: 48,
              child: Icon(
                Icons.local_offer_outlined,
                color: AppColors.accentPressed,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  summary.maybeWhen(
                    data: (value) =>
                        value.promotions.any((promotion) => promotion.isApplied)
                        ? 'Promosyon cüzdana eklendi'
                        : 'Promosyon kodun mu var?',
                    orElse: () => 'Promosyon kodun mu var?',
                  ),
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  'Kodunu ekle, avantajın cüzdanına tanımlansın.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          const Icon(Icons.arrow_forward_rounded, size: 20),
        ],
      ),
    );
  }
}

class _Transactions extends StatelessWidget {
  const _Transactions({required this.value});

  final AsyncValue<List<PaymentTransaction>> value;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => const AppSkeleton(height: 156),
      error: (error, stackTrace) => const _InlineState(
        icon: Icons.receipt_long_outlined,
        title: 'İşlemler yüklenemedi',
        message: 'Yenilemek için sayfayı aşağı çekin.',
      ),
      data: (transactions) {
        if (transactions.isEmpty) {
          return const _InlineState(
            icon: Icons.receipt_long_outlined,
            title: 'Henüz işlem yok',
            message: 'Ödeme ve iade hareketleriniz burada görünecek.',
          );
        }

        final sorted = List<PaymentTransaction>.of(transactions)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return AppCard(
          padding: EdgeInsets.zero,
          showShadow: false,
          child: Column(
            children: <Widget>[
              for (var index = 0; index < sorted.length; index++) ...<Widget>[
                _TransactionTile(transaction: sorted[index]),
                if (index < sorted.length - 1)
                  const Divider(height: 1, indent: 68),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({required this.transaction});

  final PaymentTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final successful = transaction.status == PaymentStatus.succeeded;
    final refunded = transaction.status == PaymentStatus.refunded;
    final amount = NumberFormat.currency(
      locale: 'tr_TR',
      symbol: refunded ? '+₺' : '-₺',
      decimalDigits: 0,
    ).format(transaction.amount);

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      leading: DecoratedBox(
        decoration: BoxDecoration(
          color: successful
              ? AppColors.accentLight
              : refunded
              ? AppColors.infoLight
              : AppColors.errorLight,
          shape: BoxShape.circle,
        ),
        child: SizedBox.square(
          dimension: 42,
          child: Icon(
            refunded ? Icons.replay_rounded : Icons.directions_car_rounded,
            size: 20,
            color: successful
                ? AppColors.accentPressed
                : refunded
                ? AppColors.info
                : AppColors.error,
          ),
        ),
      ),
      title: Text(successful ? 'Araç rezervasyonu' : 'Ödeme işlemi'),
      subtitle: Text(
        DateFormat('dd.MM.yyyy • HH:mm').format(transaction.createdAt),
      ),
      trailing: Text(
        amount,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
          color: refunded ? AppColors.accentPressed : AppColors.textPrimary,
        ),
      ),
    );
  }
}

class _InlineState extends StatelessWidget {
  const _InlineState({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      showShadow: false,
      child: Row(
        children: <Widget>[
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: SizedBox.square(
              dimension: 46,
              child: Icon(icon, size: 21, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  message,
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

class _PromoSheet extends ConsumerStatefulWidget {
  const _PromoSheet();

  @override
  ConsumerState<_PromoSheet> createState() => _PromoSheetState();
}

class _PromoSheetState extends ConsumerState<_PromoSheet> {
  final TextEditingController _controller = TextEditingController();
  bool _isApplied = false;
  bool _isLoading = false;
  String? _errorText;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppBottomSheet(
      title: 'Promosyon Kodu',
      subtitle: 'Kodunuz demo cüzdanınıza güvenle eklenir.',
      showCloseButton: true,
      footer: AppButton.primary(
        label: _isApplied ? 'Cüzdana Eklendi' : 'Kodu Uygula',
        onPressed: _isApplied ? null : _apply,
        isLoading: _isLoading,
        leadingIcon: _isApplied ? Icons.check_rounded : Icons.add_rounded,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Promosyon kodu',
                hintText: 'Örn. VAN20',
                prefixIcon: Icon(Icons.local_offer_outlined),
              ).copyWith(errorText: _errorText),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Demo modunda kod doğrulaması gerçek bir kampanya servisine gönderilmez.',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _apply() async {
    if (_controller.text.trim().isEmpty) {
      setState(() => _errorText = 'Lütfen bir promosyon kodu girin.');
      return;
    }
    setState(() {
      _isLoading = true;
      _errorText = null;
    });
    try {
      await ref
          .read(walletRepositoryProvider)
          .applyPromotionCode(_controller.text);
      ref.invalidate(walletSummaryProvider);
      if (!mounted) return;
      setState(() => _isApplied = true);
    } on DataException catch (error) {
      if (!mounted) return;
      setState(() => _errorText = error.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }
}

Future<void> _showPromoSheet(BuildContext context) => showAppBottomSheet<void>(
  context: context,
  builder: (context) => const _PromoSheet(),
);

Future<void> _showWalletInfo(BuildContext context) => showAppBottomSheet<void>(
  context: context,
  builder: (context) => const AppBottomSheet(
    title: 'CarGo Cüzdan',
    subtitle: 'Ödeme bilgileriniz tek yerde, kontrolünüz altında.',
    showCloseButton: true,
    child: Text(
      'Demo kartları ve CarGo kredisi yalnızca prototip akışında kullanılır. '
      'Gerçek bir ödeme veya para transferi yapılmaz.',
    ),
  ),
);

Future<void> _showAddPaymentMethod(
  BuildContext context,
) => showAppBottomSheet<void>(
  context: context,
  builder: (context) => const AppBottomSheet(
    title: 'Ödeme Yöntemi Ekle',
    subtitle: 'Güvenli kart ekleme akışı yakında burada olacak.',
    showCloseButton: true,
    child: _InlineState(
      icon: Icons.verified_user_outlined,
      title: 'Kart bilgileriniz korunur',
      message:
          'Bu prototipte yalnızca sonu 4242 ile biten demo kart kullanılabilir.',
    ),
  ),
);

Future<void> _showPaymentMethodDetail(
  BuildContext context,
  PaymentMethod method,
) => showAppBottomSheet<void>(
  context: context,
  builder: (context) => AppBottomSheet(
    title: method.type == PaymentMethodType.card
        ? '${method.brand ?? 'Kart'} •••• ${method.lastFour ?? ''}'
        : method.displayName,
    subtitle: method.isMock
        ? 'Demo ödeme yöntemi — gerçek tahsilat yapılmaz.'
        : 'Kayıtlı ödeme yöntemi',
    showCloseButton: true,
    child: const _InlineState(
      icon: Icons.lock_outline_rounded,
      title: 'Güvenli ödeme',
      message: 'Hassas kart verileri CarGo uygulamasında saklanmaz.',
    ),
  ),
);
