import 'dart:async';

import 'package:cargo_mobile/core/constants/app_colors.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class TrustCenterScreen extends ConsumerStatefulWidget {
  const TrustCenterScreen({super.key});

  @override
  ConsumerState<TrustCenterScreen> createState() => _TrustCenterScreenState();
}

class _TrustCenterScreenState extends ConsumerState<TrustCenterScreen> {
  bool _completing = false;
  bool _complete = false;

  Future<void> _completeVerification() async {
    HapticFeedback.mediumImpact();
    setState(() => _completing = true);
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;
    ref.read(demoModeProvider.notifier).setUserVerified(true);
    setState(() {
      _completing = false;
      _complete = true;
    });
    HapticFeedback.heavyImpact();
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 850), () {
        if (mounted && context.canPop()) context.pop();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final verified = ref.watch(demoModeProvider).userIsVerified || _complete;
    return Scaffold(
      appBar: AppBar(title: const Text('CarGo Güven Merkezi')),
      body: SafeArea(
        top: false,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          child: _complete
              ? const _VerificationSuccess(key: ValueKey('success'))
              : ListView(
                  key: const ValueKey('content'),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withValues(
                                    alpha: 0.16,
                                  ),
                                  borderRadius: BorderRadius.circular(15),
                                ),
                                child: const Icon(
                                  Icons.verified_user_outlined,
                                  color: AppColors.accent,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                verified ? '100%' : '72%',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Sürücü Doğrulaması',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            verified
                                ? 'Sürücü hesabınız araç kiralamaya hazır.'
                                : 'Son adımı tamamlayın ve CarGo araçlarını kiralamaya başlayın.',
                            style: const TextStyle(
                              color: Colors.white70,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 18),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              value: verified ? 1 : 0.72,
                              minHeight: 7,
                              color: AppColors.accent,
                              backgroundColor: Colors.white12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 26),
                    Text(
                      'Kontrol listesi',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    _VerificationItem(
                      icon: Icons.badge_outlined,
                      title: 'Kimlik',
                      status: 'Doğrulandı',
                      complete: true,
                    ),
                    _VerificationItem(
                      icon: Icons.credit_card_rounded,
                      title: 'Ehliyet',
                      status: 'Doğrulandı',
                      complete: true,
                    ),
                    _VerificationItem(
                      icon: Icons.phone_iphone_rounded,
                      title: 'Telefon',
                      status: 'Doğrulandı',
                      complete: true,
                    ),
                    _VerificationItem(
                      icon: Icons.account_balance_wallet_outlined,
                      title: 'Ödeme Yöntemi',
                      status: 'Doğrulandı',
                      complete: true,
                    ),
                    _VerificationItem(
                      icon: Icons.home_work_outlined,
                      title: 'Adres',
                      status: verified ? 'Doğrulandı' : 'Bekliyor',
                      complete: verified,
                    ),
                    _VerificationItem(
                      icon: Icons.shield_outlined,
                      title: 'Ek Doğrulama',
                      status: 'Gerekli değil',
                      complete: true,
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF0F4F6),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.lock_outline_rounded, size: 20),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Bilgileriniz yalnızca sürücü uygunluğunu doğrulamak için güvenli biçimde işlenir.',
                              style: TextStyle(fontSize: 12.5, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 56,
                      child: FilledButton(
                        onPressed: verified || _completing
                            ? null
                            : _completeVerification,
                        child: _completing
                            ? const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(width: 12),
                                  Text('Doğrulanıyor'),
                                ],
                              )
                            : Text(
                                verified
                                    ? 'Sürücü Hesabı Onaylı'
                                    : 'Mock Doğrulamayı Tamamla',
                              ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _VerificationItem extends StatelessWidget {
  const _VerificationItem({
    required this.icon,
    required this.title,
    required this.status,
    required this.complete,
  });

  final IconData icon;
  final String title;
  final String status;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    const successForeground = Color(0xFF08714E);
    const warningForeground = Color(0xFF82550B);
    final statusForeground = complete ? successForeground : warningForeground;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE7ECEF)),
      ),
      child: Row(
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: complete ? AppColors.accentLight : const Color(0xFFFFF5E4),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: statusForeground),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Text(
            status,
            style: TextStyle(
              color: statusForeground,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 5),
          Icon(
            complete ? Icons.check_circle_rounded : Icons.schedule_rounded,
            size: 18,
            color: statusForeground,
          ),
        ],
      ),
    );
  }
}

class _VerificationSuccess extends StatefulWidget {
  const _VerificationSuccess({super.key});

  @override
  State<_VerificationSuccess> createState() => _VerificationSuccessState();
}

class _VerificationSuccessState extends State<_VerificationSuccess> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: _visible ? 1 : 0.6,
              duration: const Duration(milliseconds: 420),
              curve: Curves.easeOutBack,
              child: Container(
                width: 92,
                height: 92,
                decoration: const BoxDecoration(
                  color: AppColors.accentLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  color: AppColors.accent,
                  size: 48,
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              'Onaylı Sürücü',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 9),
            const Text(
              'Sürücü doğrulamanız tamamlandı. Artık araç rezervasyonu yapabilirsiniz.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
